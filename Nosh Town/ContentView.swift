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
    @State private var profiles: [ProfileCardModel] = DemoProfileFactory.makeProfiles()
    @State private var selectedProfile: ProfileCardModel?
    @State private var popTrigger: CardSwipeDirection?
    @State private var swipeHistory: [SwipeHistoryEntry] = []
    @State private var activeSwipeDirections: [ProfileCardModel.ID: CardSwipeDirection] = [:]
    @State private var thresholdLoggedProfiles: Set<ProfileCardModel.ID> = []

    private let swipeProgressThreshold: CGFloat = 0.55

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    cardDeckSection()
                    actionButtons()

                    if !swipeHistory.isEmpty {
                        historySection()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 24)
            }
            .navigationTitle("Nosh Town Profiles")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Reload") {
                        logger.info("Reload toolbar action triggered.")
                        reloadProfiles()
                    }
                }
            }
            .onAppear {
                logger.info("ContentView appeared with profile count \(profiles.count, privacy: .public).")
            }
        }
    }

    @ViewBuilder
    private func cardDeckSection() -> some View {
        if profiles.isEmpty {
            noProfilesPlaceholder()
        } else {
            CardSwipeView(
                items: $profiles,
                selectedItem: $selectedProfile,
                popTrigger: $popTrigger
            ) { profile, progress, direction in
                cardView(for: profile, progress: progress, direction: direction)
            }
            .onNoMoreCardsLeft {
                logger.notice("No more cards left in deck after swipe interaction.")
            }
            .frame(height: 504)
        }
    }

    private func cardView(for profile: ProfileCardModel, progress: CGFloat, direction: CardSwipeDirection) -> some View {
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
            handleSwipeCompletion(for: profile, direction: finalDirection)
        }
    }

    private func actionButtons() -> some View {
        HStack(spacing: 16) {
            Button {
                logger.info("Dislike button tapped with remaining profile count \(profiles.count, privacy: .public).")
                triggerSwipe(.left)
            } label: {
                Label("Dislike", systemImage: "xmark")
            }
            .buttonStyle(.bordered)
            .disabled(profiles.isEmpty)

            Button {
                logger.info("Like button tapped with remaining profile count \(profiles.count, privacy: .public).")
                triggerSwipe(.right)
            } label: {
                Label("Like", systemImage: "heart.fill")
            }
            .buttonStyle(.borderedProminent)
            .disabled(profiles.isEmpty)
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private func historySection() -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Swipe History")
                .font(.headline)

            VStack(spacing: 8) {
                ForEach(swipeHistory, id: \.self) { entry in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.profileDescription)
                            .font(.subheadline)
                        Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
                    .padding(.horizontal, 8)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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

    private func handleSwipeCompletion(for profile: ProfileCardModel, direction: CardSwipeDirection) {
        defer {
            popTrigger = nil
        }

        guard direction != .idle else {
            logger.debug("Swipe completed without action for profile \(profile.name, privacy: .public).")
            return
        }

        let didLike = direction == .right
        handleSwipeResult(profile, didLike: didLike)
    }

    private func handleSwipeResult(_ profile: ProfileCardModel, didLike: Bool) {
        let entry = SwipeHistoryEntry(profileName: profile.name, didLike: didLike, timestamp: Date())
        swipeHistory.append(entry)

        let outcome = didLike ? "liked" : "disliked"
        logger.info("Recorded swipe for profile \(profile.name, privacy: .public) with outcome \(outcome, privacy: .public).")
    }

    private func triggerSwipe(_ direction: CardSwipeDirection) {
        guard profiles.isNotEmpty else {
            logger.debug("Swipe trigger ignored because deck is empty.")
            return
        }

        logger.debug("Triggering programmatic swipe with direction \(direction.logDescription, privacy: .public).")
        popTrigger = direction
    }

    private func reloadProfiles() {
        profiles = DemoProfileFactory.makeProfiles()
        swipeHistory.removeAll()
        selectedProfile = nil
        popTrigger = nil
        logger.info("Reloaded profile list with \(profiles.count, privacy: .public) entries.")
    }
}

#Preview {
    ContentView()
}

extension Collection {
    fileprivate var isNotEmpty: Bool { !isEmpty }
}

struct ProfileCardModel: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let accentColor: Color
    let accentUIColor: UIColor
    let badgeImages: [UIImage]
    let restaurantName: String
    let rating: Double
    let operatingStatus: RestaurantOperatingStatus
    let distanceMiles: Double

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: ProfileCardModel, rhs: ProfileCardModel) -> Bool {
        lhs.id == rhs.id
    }
}

enum DemoProfileFactory {
    private static let logger = Logger(subsystem: "com.noshtown.app", category: "DemoProfileFactory")

    static func makeProfiles() -> [ProfileCardModel] {
        logger.info("Generating demo profile data.")

        let samples: [(name: String, color: UIColor, restaurantName: String, rating: Double, status: RestaurantOperatingStatus, distance: Double)] = [
            (name: "Morgan", color: UIColor.systemTeal, restaurantName: "Morgan's Bistro", rating: 4.5, status: .openUntil("9:30 PM"), distance: 1.2),
            (name: "Harper", color: UIColor.systemPink, restaurantName: "Harper's Hearth", rating: 4.8, status: .openUntil("10:00 PM"), distance: 2.4),
            (name: "Dakota", color: UIColor.systemIndigo, restaurantName: "Dakota's Deli", rating: 3.9, status: .closed, distance: 0.6)
        ]

        let symbols = [
            "person.crop.circle.fill",
            "flame.fill",
            "heart.circle.fill"
        ]

        let configuration = UIImage.SymbolConfiguration(pointSize: 48, weight: .medium)

        let profiles = samples.map { sample -> ProfileCardModel in
            logger.debug("Preparing profile assets for \(sample.name, privacy: .public) and restaurant \(sample.restaurantName, privacy: .public).")

            let badgeImages = symbols.map { symbolName in
                makeSymbolImage(
                    named: symbolName,
                    configuration: configuration,
                    tintColor: sample.color
                )
            }

            return ProfileCardModel(
                name: sample.name,
                accentColor: Color(sample.color),
                accentUIColor: sample.color,
                badgeImages: badgeImages,
                restaurantName: sample.restaurantName,
                rating: sample.rating,
                operatingStatus: sample.status,
                distanceMiles: sample.distance
            )
        }

        logger.debug("Prepared demo profile count: \(profiles.count, privacy: .public).")
        logger.info("Finished generating demo profile data.")
        return profiles
    }

    private static func makeSymbolImage(
        named symbolName: String,
        configuration: UIImage.SymbolConfiguration,
        tintColor: UIColor
    ) -> UIImage {
        if let image = UIImage(systemName: symbolName, withConfiguration: configuration) {
            logger.debug("Applying tint to symbol asset for \(symbolName, privacy: .public).")
            return image.withTintColor(tintColor, renderingMode: .alwaysOriginal)
        }

        logger.error("Falling back to solid color badge rendering for \(symbolName, privacy: .public).")
        let badgeSize = CGSize(width: 48, height: 48)
        let renderer = UIGraphicsImageRenderer(size: badgeSize)
        return renderer.image { context in
            tintColor.setFill()
            context.fill(CGRect(origin: .zero, size: badgeSize))
        }
    }
}

struct SwipeHistoryEntry: Hashable {
    let profileName: String
    let didLike: Bool
    let timestamp: Date

    var profileDescription: String {
        let outcomeText = didLike ? "Liked" : "Disliked"
        return "\(outcomeText): \(profileName)"
    }
}

private struct ProfileCardView: View {
    let profile: ProfileCardModel
    let swipeProgress: CGFloat
    let swipeDirection: CardSwipeDirection

    private static let logger = Logger(subsystem: "com.noshtown.app", category: "ProfileCardView")

    init(profile: ProfileCardModel, swipeProgress: CGFloat, swipeDirection: CardSwipeDirection) {
        self.profile = profile
        self.swipeProgress = swipeProgress
        self.swipeDirection = swipeDirection
        Self.logger.debug(
            "Rendering card for \(profile.name, privacy: .public) representing restaurant \(profile.restaurantName, privacy: .public) with rating \(profile.rating, privacy: .public), status \(profile.operatingStatus.logDescription, privacy: .public), distance \(profile.distanceMiles, privacy: .public), progress \(swipeProgress, privacy: .public) and direction \(swipeDirection.logDescription, privacy: .public)."
        )
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LinearGradient(colors: gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing))

            VStack(alignment: .leading, spacing: 16) {
                badgesView
                Spacer()
                directionIndicator
            }
            .padding(24)

            headerView
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .shadow(radius: 8, x: 0, y: 6)
    }

    private var gradientColors: [Color] {
        let primary = profile.accentUIColor.withAlphaComponent(1)
        let secondary = ProfileCardView.makeSecondaryAccentColor(from: profile.accentUIColor)
        return [Color(uiColor: primary), Color(uiColor: secondary)]
    }

    private static func makeSecondaryAccentColor(from baseColor: UIColor) -> UIColor {
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0

        if baseColor.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha) {
            let adjustedSaturation = max(0, saturation * 0.85)
            let adjustedBrightness = min(1, brightness * 1.1)
            return UIColor(hue: hue, saturation: adjustedSaturation, brightness: adjustedBrightness, alpha: 1)
        }

        return baseColor.withAlphaComponent(1)
    }

    private var headerView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(profile.restaurantName)
                .font(.title)
                .fontWeight(.semibold)
                .foregroundStyle(.white)
            ratingView
            Text(profile.operatingStatus.statusText)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
            Text(profile.distanceText)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
        }
        .accessibilityElement(children: .combine)
    }

    private var badgesView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                ForEach(Array(profile.badgeImages.enumerated()), id: \.offset) { _, image in
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 56, height: 56)
                        .padding(8)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .accessibilityLabel(Text("Badge icon"))
                }
            }
        }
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
            .frame(maxWidth: .infinity, alignment: .trailing)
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

            Text(String(format: "%.1f", profile.rating))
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

private extension CardSwipeDirection {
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

enum RestaurantOperatingStatus: Hashable {
    case openUntil(String)
    case closed

    var statusText: String {
        switch self {
        case let .openUntil(time):
            return "Open until \(time)"
        case .closed:
            return "Closed"
        }
    }

    var logDescription: String {
        switch self {
        case let .openUntil(time):
            return "open until \(time)"
        case .closed:
            return "closed"
        }
    }
}

private extension ProfileCardModel {
    var distanceText: String {
        String(format: "%.1f miles away", distanceMiles)
    }
}
