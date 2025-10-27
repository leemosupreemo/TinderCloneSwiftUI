//
//  ContentViewModel.swift
//  Nosh Town
//

import Foundation
import SwiftUI
import Combine
import UIKit
import os
import SwipeCardsKit

final class ContentViewModel: ObservableObject {
    @Published var profiles: [ProfileCardViewData]
    @Published var selectedProfile: ProfileCardViewData?
    @Published var popTrigger: CardSwipeDirection?
    @Published var swipeHistory: [SwipeHistoryEntry]
    @Published var filters: ContentFilters {
        didSet {
            logger.info("Filters updated to \(self.filters.logDescription, privacy: .public).")
            applyFilters()
        }
    }

    var likedSwipeHistory: [SwipeHistoryEntry] {
        swipeHistory.filter(\.didLike)
    }

    private let logger = Logger(subsystem: "com.noshtown.app", category: "ContentView")
    private var allProfiles: [Profile]

    init(
        selectedProfile: ProfileCardViewData? = nil,
        popTrigger: CardSwipeDirection? = nil,
        swipeHistory: [SwipeHistoryEntry] = [],
        filters: ContentFilters = ContentFilters()
    ) {
        self.profiles = []
        self.selectedProfile = selectedProfile
        self.popTrigger = popTrigger
        self.swipeHistory = swipeHistory
        self.filters = filters
        self.allProfiles = []

        self.allProfiles = ContentViewModel.loadInitialProfiles(logger: logger)
        applyFilters()
    }

    func handleSwipeCompletion(for profile: ProfileCardViewData, direction: CardSwipeDirection) {
        defer {
            self.popTrigger = nil
        }

        guard direction != .idle else {
            logger.debug("Swipe completed without action for profile \(profile.name, privacy: .public).")
            return
        }

        let didLike = direction == .right
        handleSwipeResult(profile, didLike: didLike)
    }

    func handleSwipeResult(_ profile: ProfileCardViewData, didLike: Bool) {
        let entry = SwipeHistoryEntry(profileName: profile.name, didLike: didLike, timestamp: Date())
        self.swipeHistory.append(entry)

        let originalCount = self.allProfiles.count
        self.allProfiles.removeAll { $0.id == profile.id }
        let removedCount = originalCount - self.allProfiles.count

        if removedCount > 0 {
            logger.debug("Removed \(removedCount, privacy: .public) profile(s) with id \(profile.id.uuidString, privacy: .public) from master collection after swipe.")
        } else {
            logger.debug("No matching profile found in master collection for id \(profile.id.uuidString, privacy: .public) during swipe result handling.")
        }

        let outcome = didLike ? "liked" : "disliked"
        logger.info("Recorded swipe for profile \(profile.name, privacy: .public) with outcome \(outcome, privacy: .public).")
    }

    func triggerSwipe(_ direction: CardSwipeDirection) {
        guard !self.profiles.isEmpty else {
            logger.debug("Swipe trigger ignored because deck is empty.")
            return
        }

        logger.debug("Triggering programmatic swipe with direction \(direction.logDescription, privacy: .public).")
        self.popTrigger = direction
    }

    func reloadProfiles() {
        logger.info("Reload requested by user interface. Re-fetching demo profiles and reapplying filters.")
        self.allProfiles = ContentViewModel.loadInitialProfiles(logger: logger)
        applyFilters()
        self.swipeHistory.removeAll()
        self.selectedProfile = nil
        self.popTrigger = nil
        logger.info("Completed reload. Current visible profile count after filtering: \(self.profiles.count, privacy: .public).")
    }

    private func applyFilters() {
        logger.info("Applying filter set to full profile collection of size \(self.allProfiles.count, privacy: .public).")

        let filteredProfiles = self.allProfiles.filter { profile in
            var matches = profile.distanceMiles <= filters.maxDistance

            if matches, filters.onlyShowOpen {
                if case .closed = profile.operatingStatus {
                    matches = false
                }
            }

            if matches, filters.minimumRating > 0 {
                matches = profile.rating >= Double(filters.minimumRating)
            }

            if matches, !filters.selectedCategories.isEmpty {
                matches = !profile.dishCategories.isDisjoint(with: filters.selectedCategories)
            }

            return matches
        }

        let mappedProfiles = ContentViewModel.mapProfilesToViewData(filteredProfiles, logger: logger)
        self.profiles = mappedProfiles

        if let currentSelection = selectedProfile, !mappedProfiles.contains(currentSelection) {
            logger.notice("Selected profile \(currentSelection.name, privacy: .public) no longer available after filtering. Clearing selection.")
            self.selectedProfile = nil
        }

        if self.popTrigger != nil {
            logger.debug("Clearing pending swipe trigger following filter application.")
            self.popTrigger = nil
        }

        logger.info("Filter application finished with \(mappedProfiles.count, privacy: .public) visible profiles.")
    }

    private static func loadInitialProfiles(logger: Logger) -> [Profile] {
        logger.info("Loading initial profile set for view model consumption.")
        let profiles = DemoProfileService.makeProfiles()
        logger.debug("Loaded demo profile payload count: \(profiles.count, privacy: .public).")
        return profiles
    }

    private static func mapProfilesToViewData(_ profiles: [Profile], logger: Logger) -> [ProfileCardViewData] {
        logger.info("Mapping domain profiles to view data payloads with count \(profiles.count, privacy: .public).")

        let viewData = profiles.map { profile -> ProfileCardViewData in
            let accentUIColor = makeUIColor(from: profile.accentColorToken)
            let gradientColors = makeGradientColors(from: accentUIColor)
            let accentColor = Color(uiColor: accentUIColor)
            let distanceText = String(format: "%.1f miles away", profile.distanceMiles)
            let statusText = makeStatusText(from: profile.operatingStatus)
            let statusLogDescription = makeStatusLogDescription(from: profile.operatingStatus)
            let ratingText = String(format: "%.1f", profile.rating)
            let accentSwatchImage = makeAccentImage(from: accentUIColor)

            logger.debug(
                "Mapped profile \(profile.name, privacy: .public) with restaurant \(profile.restaurantName, privacy: .public) into view data."
            )

            return ProfileCardViewData(
                id: profile.id,
                name: profile.name,
                restaurantName: profile.restaurantName,
                rating: profile.rating,
                ratingText: ratingText,
                distanceText: distanceText,
                operatingStatusText: statusText,
                operatingStatusLogDescription: statusLogDescription,
                accentColor: accentColor,
                accentUIColor: accentUIColor,
                gradientColors: gradientColors,
                accentSwatchImage: accentSwatchImage
            )
        }

        logger.info("Completed mapping domain profiles to view data payloads.")
        return viewData
    }

    private static func makeUIColor(from token: AccentColorToken) -> UIColor {
        switch token {
        case .systemTeal:
            return .systemTeal
        case .systemPink:
            return .systemPink
        case .systemIndigo:
            return .systemIndigo
        }
    }

    private static func makeGradientColors(from baseColor: UIColor) -> [Color] {
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0

        if baseColor.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha) {
            let adjustedSaturation = max(0, saturation * 0.85)
            let adjustedBrightness = min(1, brightness * 1.1)
            let secondary = UIColor(hue: hue, saturation: adjustedSaturation, brightness: adjustedBrightness, alpha: 1)
            return [Color(uiColor: baseColor), Color(uiColor: secondary)]
        }

        return [Color(uiColor: baseColor), Color(uiColor: baseColor.withAlphaComponent(0.9))]
    }

    private static func makeStatusText(from status: RestaurantOperatingStatus) -> String {
        switch status {
        case let .openUntil(time):
            return "Open until \(time)"
        case .closed:
            return "Closed"
        }
    }

    private static func makeStatusLogDescription(from status: RestaurantOperatingStatus) -> String {
        switch status {
        case let .openUntil(time):
            return "open until \(time)"
        case .closed:
            return "closed"
        }
    }

    private static func makeAccentImage(from color: UIColor) -> UIImage {
        let configuration = UIImage.SymbolConfiguration(pointSize: 24, weight: .medium)
        let symbol = UIImage(systemName: "circle.fill", withConfiguration: configuration) ?? UIImage()
        return symbol.withTintColor(color, renderingMode: .alwaysOriginal)
    }
}

struct ProfileCardViewData: Identifiable, Hashable {
    let id: UUID
    let name: String
    let restaurantName: String
    let rating: Double
    let ratingText: String
    let distanceText: String
    let operatingStatusText: String
    let operatingStatusLogDescription: String
    let accentColor: Color
    let accentUIColor: UIColor
    let gradientColors: [Color]
    let accentSwatchImage: UIImage
}

struct ContentFilters: Equatable {
    static let distanceRange: ClosedRange<Double> = 1...50
    static let maximumRating: Int = 5

    var maxDistance: Double
    var selectedCategories: Set<DishCategory>
    var onlyShowOpen: Bool
    var minimumRating: Int

    init(
        maxDistance: Double = ContentFilters.distanceRange.upperBound,
        selectedCategories: Set<DishCategory> = [],
        onlyShowOpen: Bool = false,
        minimumRating: Int = 0
    ) {
        self.maxDistance = max(ContentFilters.distanceRange.lowerBound, min(maxDistance, ContentFilters.distanceRange.upperBound))
        self.selectedCategories = selectedCategories
        self.onlyShowOpen = onlyShowOpen
        self.minimumRating = max(0, min(minimumRating, ContentFilters.maximumRating))
    }

    var logDescription: String {
        let categoriesDescription: String

        if selectedCategories.isEmpty {
            categoriesDescription = "any"
        } else {
            let sortedCategories = selectedCategories
                .map(\.displayName)
                .sorted()
                .joined(separator: ", ")
            categoriesDescription = sortedCategories
        }

        return "distance ≤ \(String(format: "%.1f", maxDistance)) miles, categories: \(categoriesDescription), openOnly: \(onlyShowOpen), minimumRating: \(minimumRating)"
    }
}
