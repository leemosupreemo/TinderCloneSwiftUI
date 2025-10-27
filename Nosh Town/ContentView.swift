//
//  ContentView.swift
//  Nosh Town
//
//  Created by Neemaa Meskin on 10/26/25.
//

import SwiftUI
import UIKit
import SwipeCardsKit
import os

private let logger = Logger(subsystem: "com.noshtown.app", category: "ContentView")

struct ContentView: View {
    @StateObject private var viewModel = ContentViewModel()
    @State private var activeSwipeDirections: [ProfileCardViewData.ID: CardSwipeDirection] = [:]
    @State private var thresholdLoggedProfiles: Set<ProfileCardViewData.ID> = []
    @State private var isShowingBookmarks = false
    @State private var isShowingSettings = false

    private let swipeProgressThreshold: CGFloat = 0.55

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    bookmarkButtonRow()
                    cardDeckSection()
                    actionButtons()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 24)
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Reload") {
                        logger.info("Reload toolbar action triggered.")
                        viewModel.reloadProfiles()
                    }
                }
            }
            .onAppear {
                logger.info("ContentView appeared with profile count \(viewModel.profiles.count, privacy: .public).")
            }
        }
    }

    private func bookmarkButtonRow() -> some View {
        HStack(spacing: 16) {
            Spacer()
            Button {
                logger.info("Settings button tapped with current filters \(viewModel.filters.logDescription, privacy: .public).")
                isShowingSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .imageScale(.large)
                    .accessibilityLabel(Text("Adjust discovery filters"))
            }
            .buttonStyle(.plain)
            Button {
                logger.info("Bookmark button tapped with liked history count \(viewModel.likedSwipeHistory.count, privacy: .public).")
                isShowingBookmarks = true
            } label: {
                Image(systemName: "bookmark.fill")
                    .imageScale(.large)
                    .accessibilityLabel(Text("View bookmarked history"))
            }
            .buttonStyle(.plain)
        }
        .background(
            ZStack {
                NavigationLink(isActive: $isShowingBookmarks) {
                    SwipeHistoryView(entries: viewModel.likedSwipeHistory)
                } label: {
                    EmptyView()
                }

                NavigationLink(isActive: $isShowingSettings) {
                    FilterSettingsView(filters: $viewModel.filters)
                } label: {
                    EmptyView()
                }
            }
            .hidden()
        )
    }

    @ViewBuilder
    private func cardDeckSection() -> some View {
        if viewModel.profiles.isEmpty {
            noProfilesPlaceholder()
        } else {
            AlignedCardSwipeView(
                items: $viewModel.profiles,
                selectedItem: $viewModel.selectedProfile,
                popTrigger: $viewModel.popTrigger
            ) { profile, progress, direction in
                cardView(for: profile, progress: progress, direction: direction)
            }
            .onNoMoreCardsLeft {
                logger.notice("No more cards left in deck after swipe interaction.")
            }
            .frame(height: 504)
        }
    }

    private func cardView(for profile: ProfileCardViewData, progress: CGFloat, direction: CardSwipeDirection) -> some View {
        ProfileCardView(
            profile: profile,
            swipeProgress: progress,
            swipeDirection: direction
        )
        .accessibilityLabel(Text("Profile card for \(profile.name)"))
        .onChange(of: direction) { previousDirection, newDirection in
            logger.debug("Swipe direction changed for profile \(profile.name, privacy: .public) from \(previousDirection.logDescription, privacy: .public) to \(newDirection.logDescription, privacy: .public).")
            activeSwipeDirections[profile.id] = newDirection

            if newDirection == .idle {
                thresholdLoggedProfiles.remove(profile.id)
            }
        }
        .onChange(of: progress) { previousProgress, newProgress in
            guard let trackedDirection = activeSwipeDirections[profile.id], trackedDirection != .idle else {
                return
            }

            let magnitude = abs(newProgress)

            if previousProgress != newProgress {
                logger.debug("Swipe progress updated for profile \(profile.name, privacy: .public) while heading \(trackedDirection.logDescription, privacy: .public) from \(Double(previousProgress), privacy: .public) to \(Double(newProgress), privacy: .public).")
            }

            if magnitude >= swipeProgressThreshold {
                if thresholdLoggedProfiles.insert(profile.id).inserted {
                    logger.debug("Swipe progress threshold met for profile \(profile.name, privacy: .public) heading \(trackedDirection.logDescription, privacy: .public) with magnitude \(Double(magnitude), privacy: .public).")
                }
            } else if thresholdLoggedProfiles.contains(profile.id) {
                thresholdLoggedProfiles.remove(profile.id)
                logger.debug("Swipe progress receded below threshold for profile \(profile.name, privacy: .public).")
            }
        }
        .onDisappear {
            let finalDirection = activeSwipeDirections.removeValue(forKey: profile.id) ?? .idle

            thresholdLoggedProfiles.remove(profile.id)

            guard finalDirection != .idle else {
                logger.debug("Swipe ended without actionable direction for profile \(profile.name, privacy: .public).")
                return
            }

            logger.notice("Completed swipe for profile \(profile.name, privacy: .public) with direction \(finalDirection.logDescription, privacy: .public).")
            viewModel.handleSwipeCompletion(for: profile, direction: finalDirection)
        }
    }

    private func actionButtons() -> some View {
        HStack(spacing: 16) {
            Button {
                logger.info("Dislike button tapped with remaining profile count \(viewModel.profiles.count, privacy: .public).")
                viewModel.triggerSwipe(.left)
            } label: {
                Label("Dislike", systemImage: "xmark")
            }
            .buttonStyle(.bordered)
            .disabled(viewModel.profiles.isEmpty)

            Button {
                logger.info("Like button tapped with remaining profile count \(viewModel.profiles.count, privacy: .public).")
                viewModel.triggerSwipe(.right)
            } label: {
                Label("Like", systemImage: "heart.fill")
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.profiles.isEmpty)
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private func noProfilesPlaceholder() -> some View {
        VStack(spacing: 12) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("No more profiles available")
                .font(.headline)
            Text("Tap Reload to fetch a fresh batch of local foodies.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

}

#Preview {
    ContentView()
}

extension Collection {
    fileprivate var isNotEmpty: Bool { !isEmpty }
}

struct SwipeHistoryEntry: Identifiable, Hashable {
    let id: UUID
    let profileName: String
    let didLike: Bool
    let timestamp: Date

    init(id: UUID = UUID(), profileName: String, didLike: Bool, timestamp: Date) {
        self.id = id
        self.profileName = profileName
        self.didLike = didLike
        self.timestamp = timestamp
    }

    var profileDescription: String {
        let outcomeText = didLike ? "Liked" : "Disliked"
        return "\(outcomeText): \(profileName)"
    }
}

private struct ProfileCardView: View {
    let profile: ProfileCardViewData
    let swipeProgress: CGFloat
    let swipeDirection: CardSwipeDirection

    private static let logger = Logger(subsystem: "com.noshtown.app", category: "ProfileCardView")

    init(profile: ProfileCardViewData, swipeProgress: CGFloat, swipeDirection: CardSwipeDirection) {
        self.profile = profile
        self.swipeProgress = swipeProgress
        self.swipeDirection = swipeDirection
        Self.logger.debug(
            "Rendering card for \(profile.name, privacy: .public) representing restaurant \(profile.restaurantName, privacy: .public) with rating \(profile.rating, privacy: .public), status \(profile.operatingStatusLogDescription, privacy: .public), distance \(profile.distanceText, privacy: .public), progress \(swipeProgress, privacy: .public) and direction \(swipeDirection.logDescription, privacy: .public)."
        )
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LinearGradient(colors: profile.gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing))

            headerView
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)

            directionIndicator
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .shadow(radius: 8, x: 0, y: 6)
    }

    private var headerView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(uiImage: profile.accentSwatchImage)
                    .resizable()
                    .frame(width: 28, height: 28)
                    .clipShape(Circle())
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 6) {
                    Text(profile.restaurantName)
                        .font(.title)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                    Text(profile.operatingStatusText)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                }
            }

            ratingView
            Text(profile.distanceText)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
        }
        .accessibilityElement(children: .combine)
    }

    private var directionIndicator: some View {
        let indicatorText = swipeDirection == .left ? "NOPE" : "LIKE"
        let indicatorColor: Color = swipeDirection == .left ? .red : .green
        let opacity = swipeDirection == .idle ? 0 : Double(min(1, max(0, swipeProgress)))

        return Text(indicatorText)
            .font(.headline)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(indicatorColor.opacity(0.85), in: Capsule())
            .foregroundStyle(.white)
            .opacity(opacity)
            .accessibilityHidden(true)
    }

    private var ratingView: some View {
        HStack(spacing: 6) {
            HStack(spacing: 4) {
                ForEach(0..<5, id: \.self) { index in
                    Image(systemName: starImageName(for: index))
                        .foregroundStyle(.yellow)
                        .accessibilityHidden(true)
                }
            }

            Text(profile.ratingText)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.white)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Rated \(profile.rating, specifier: "%.1f") out of five stars"))
    }

    private func starImageName(for index: Int) -> String {
        let threshold = Double(index) + 1

        if profile.rating >= threshold {
            return "star.fill"
        }

        if profile.rating >= threshold - 0.5 {
            return "star.leadinghalf.filled"
        }

        return "star"
    }
}

extension CardSwipeDirection {
    var logDescription: String {
        switch self {
        case .left:
            return "left"
        case .right:
            return "right"
        case .idle:
            return "idle"
        }
    }
}
