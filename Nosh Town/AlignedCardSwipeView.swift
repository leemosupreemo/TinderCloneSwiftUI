//
//  AlignedCardSwipeView.swift
//  Nosh Town
//
//  Created by OpenAI Assistant on 2024-05-07.
//

import SwiftUI
import UIKit
import os
import SwipeCardsKit

private let deckLogger = Logger(subsystem: "com.noshtown.app", category: "AlignedCardSwipeView")

@MainActor
private final class AlignedCardConfiguration<Item: Identifiable> {
    var triggerThreshold: CGFloat = 150
    var minimumDistance: CGFloat = 20
    var animateOnYAxes: Bool = false
    var onSwipeEnd: ((Item, CardSwipeDirection) -> Void)?
    var onThresholdPassed: (() -> Void)?
    var onNoMoreCardsLeft: (() -> Void)?
    let visibleCount = 4
}

struct AlignedCardSwipeView<Item: Identifiable & Hashable, Content: View>: View {
    @State private var configuration = AlignedCardConfiguration<Item>()
    @State private var poppedItem: Item?
    @State private var poppedOffset: CGPoint = .zero
    @State private var poppedDirection: CardSwipeDirection = .idle
    @State private var lastDirection: CardSwipeDirection = .idle
    @State private var offset: CGPoint = .zero
    @State private var thresholdPassed = false

    @Binding private var items: [Item]
    @Binding private var selectedItem: Item?
    @Binding private var popTrigger: CardSwipeDirection?
    private let content: (Item, _ progress: CGFloat, _ direction: CardSwipeDirection) -> Content

    init(
        items: Binding<[Item]>,
        selectedItem: Binding<Item?> = .constant(nil),
        popTrigger: Binding<CardSwipeDirection?> = .constant(nil),
        @ViewBuilder content: @escaping (Item, _ progress: CGFloat, _ direction: CardSwipeDirection) -> Content
    ) {
        self._items = items
        self._selectedItem = selectedItem
        self._popTrigger = popTrigger
        self.content = content
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: configuration.minimumDistance)
            .onChanged { value in
                deckLogger.debug("Drag changed with translation \(Double(value.translation.width), privacy: .public) on deck.")
                onDragChanged(value)
            }
            .onEnded { value in
                deckLogger.debug("Drag ended with translation \(Double(value.translation.width), privacy: .public) on deck.")
                if abs(value.translation.width) < configuration.triggerThreshold {
                    withAnimation(.bouncy) {
                        offset = .zero
                    }
                    deckLogger.debug("Swipe cancelled due to insufficient translation.")
                } else if !items.isEmpty {
                    deckLogger.debug("Swipe confirmed, popping item from deck.")
                    popItem()
                }
            }
    }

    var body: some View {
        deckContent
            .task(id: popTrigger) {
                let trigger = await MainActor.run { popTrigger }
                await handlePopTriggerChange(trigger)
            }
    }

    private var deckContent: some View {
        ZStack {
            ForEach(Array(items.prefix(configuration.visibleCount).enumerated()), id: \.element.id) { index, item in
                let progress = index == 0 ? min(abs(offset.x) / configuration.triggerThreshold, 1) : 0

                content(item, progress, lastDirection)
                    .modifier(
                        AlignedCardSwipeEffect(
                            index: index,
                            offset: offset,
                            visibleCount: configuration.visibleCount
                        )
                    )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay { poppedCard }
        .gesture(swipeGesture)
        .onAppear {
            selectedItem = items.first
            deckLogger.info("AlignedCardSwipeView appeared with \(items.count, privacy: .public) items.")
        }
    }

    @ViewBuilder
    private var poppedCard: some View {
        if let poppedItem {
            content(poppedItem, min(abs(poppedOffset.x) / configuration.triggerThreshold, 1), poppedDirection)
                .modifier(
                    AlignedCardSwipeEffect(
                        index: 0,
                        offset: poppedOffset,
                        visibleCount: configuration.visibleCount
                    )
                )
                .id(poppedItem.id)
                .onAppear {
                    deckLogger.debug("Animating popped card with direction \(poppedDirection.logDescription, privacy: .public).")
                    animatePoppedItem()
                }
        }
    }

    private func onDragChanged(_ value: DragGesture.Value) {
        let translation = value.translation.width
        let correction = correction(for: translation)
        let offsetX = translation + correction
        let offsetY = configuration.animateOnYAxes ? value.translation.height : 0
        offset = CGPoint(x: offsetX, y: offsetY)

        let newDirection = CardSwipeDirection.resolve(fromHorizontalOffset: offsetX)
        if lastDirection != newDirection {
            deckLogger.debug("Swipe direction changed to \(newDirection.logDescription, privacy: .public).")
            lastDirection = newDirection
        }

        let thresholdReached = abs(offsetX) >= configuration.triggerThreshold
        if thresholdReached != thresholdPassed {
            thresholdPassed = thresholdReached
            if thresholdReached {
                deckLogger.debug("Swipe threshold passed while dragging.")
                configuration.onThresholdPassed?()
            }
        }
    }

    private func correction(for translation: CGFloat) -> CGFloat {
        if translation >= configuration.minimumDistance {
            return -configuration.minimumDistance
        } else if translation <= -configuration.minimumDistance {
            return configuration.minimumDistance
        } else {
            return -translation
        }
    }

    @MainActor
    private func resolveActiveScreenWidth() -> CGFloat {
        if let screen = UIApplication.shared.connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.screen })
            .first {
            let width = screen.bounds.width
            deckLogger.debug("Resolved active screen width as \(Double(width), privacy: .public).")
            return width
        }

        deckLogger.error("Unable to resolve an active screen. Defaulting translation width to zero.")
        return 0
    }

    @MainActor
    private func animatePoppedItem() {
        let multiplier: CGFloat = poppedDirection == .left ? -1 : 1
        let translationWidth = resolveActiveScreenWidth() * multiplier
        deckLogger.debug("Animating popped card with computed translation \(Double(translationWidth), privacy: .public).")

        if #available(iOS 17.0, *) {
            withAnimation(.spring(duration: 0.5)) {
                poppedOffset.x += translationWidth
            } completion: {
                deckLogger.debug("Popped card animation completed. Clearing state.")
                self.poppedItem = nil
                self.poppedOffset = .zero

                if items.isEmpty {
                    deckLogger.notice("No more items left after swipe animation.")
                    configuration.onNoMoreCardsLeft?()
                }
            }
        } else {
            withAnimation(.spring(duration: 0.5)) {
                poppedOffset.x += translationWidth
            }

            Task {
                try? await Task.sleep(nanoseconds: (1 * NSEC_PER_SEC) / 2)

                await MainActor.run {
                    deckLogger.debug("Popped card animation completed (legacy path). Clearing state.")
                    self.poppedItem = nil
                    self.poppedOffset = .zero

                    if items.isEmpty {
                        deckLogger.notice("No more items left after swipe animation (legacy path).")
                        configuration.onNoMoreCardsLeft?()
                    }
                }
            }
        }
    }

    @MainActor
    private func handlePopTriggerChange(_ newValue: CardSwipeDirection?) {
        guard let newValue, newValue != .idle else { return }
        deckLogger.debug("Received programmatic swipe trigger with direction \(newValue.logDescription, privacy: .public).")
        lastDirection = newValue
        popItem(notifyCaller: false)
        popTrigger = nil
    }

    private func popItem(notifyCaller: Bool = true) {
        guard !items.isEmpty else {
            deckLogger.debug("Pop requested but no items were available.")
            return
        }

        poppedOffset = offset
        poppedDirection = lastDirection
        poppedItem = items.removeFirst()
        selectedItem = items.first
        deckLogger.info("Popped item from deck. Remaining count \(items.count, privacy: .public).")

        if let poppedItem, notifyCaller {
            configuration.onSwipeEnd?(poppedItem, lastDirection)
        }

        offset = .zero
    }
}

extension AlignedCardSwipeView {
    func configure(
        threshold: CGFloat,
        minimumDistance: CGFloat,
        animateOnYAxes: Bool
    ) -> AlignedCardSwipeView {
        configuration.triggerThreshold = threshold
        configuration.minimumDistance = minimumDistance
        configuration.animateOnYAxes = animateOnYAxes
        deckLogger.debug("Configuration updated with threshold \(Double(threshold), privacy: .public), minimum distance \(Double(minimumDistance), privacy: .public).")
        return self
    }

    func onSwipeEnd(_ newValue: @escaping (Item, CardSwipeDirection) -> Void) -> AlignedCardSwipeView {
        configuration.onSwipeEnd = newValue
        deckLogger.debug("Registered onSwipeEnd callback.")
        return self
    }

    func onNoMoreCardsLeft(_ newValue: @escaping () -> Void) -> AlignedCardSwipeView {
        configuration.onNoMoreCardsLeft = newValue
        deckLogger.debug("Registered onNoMoreCardsLeft callback.")
        return self
    }

    func onThresholdPassed(_ newValue: @escaping () -> Void) -> AlignedCardSwipeView {
        configuration.onThresholdPassed = newValue
        deckLogger.debug("Registered onThresholdPassed callback.")
        return self
    }
}

private struct AlignedCardSwipeEffect: ViewModifier {
    let index: Int
    let offset: CGPoint
    let visibleCount: Int

    func body(content: Content) -> some View {
        if index == 0 {
            let angle = Angle(degrees: Double(offset.x) / 20)
            content
                .offset(x: offset.x, y: offset.y)
                .rotationEffect(angle, anchor: .bottom)
                .zIndex(Double(visibleCount))
        } else {
            let zPosition = Double(visibleCount - index)
            content
                .zIndex(zPosition)
        }
    }
}

private extension CardSwipeDirection {
    static func resolve(fromHorizontalOffset offset: CGFloat, deadzone: CGFloat = 0) -> CardSwipeDirection {
        if offset < -deadzone {
            return .left
        }

        if offset > deadzone {
            return .right
        }

        return .idle
    }
}
