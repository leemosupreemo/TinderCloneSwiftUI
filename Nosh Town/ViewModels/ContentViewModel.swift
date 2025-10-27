//
//  ContentViewModel.swift
//  Nosh Town
//

import Foundation
import os
import SwipeCardsKit

final class ContentViewModel: ObservableObject {
    @Published var profiles: [ProfileCardModel]
    @Published var selectedProfile: ProfileCardModel?
    @Published var popTrigger: CardSwipeDirection?
    @Published var swipeHistory: [SwipeHistoryEntry]

    private let logger = Logger(subsystem: "com.noshtown.app", category: "ContentView")

    init(
        profiles: [ProfileCardModel] = DemoProfileFactory.makeProfiles(),
        selectedProfile: ProfileCardModel? = nil,
        popTrigger: CardSwipeDirection? = nil,
        swipeHistory: [SwipeHistoryEntry] = []
    ) {
        self.profiles = profiles
        self.selectedProfile = selectedProfile
        self.popTrigger = popTrigger
        self.swipeHistory = swipeHistory
    }

    func handleSwipeCompletion(for profile: ProfileCardModel, direction: CardSwipeDirection) {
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

    func handleSwipeResult(_ profile: ProfileCardModel, didLike: Bool) {
        let entry = SwipeHistoryEntry(profileName: profile.name, didLike: didLike, timestamp: Date())
        self.swipeHistory.append(entry)

        let outcome = didLike ? "liked" : "disliked"
        logger.info("Recorded swipe for profile \(profile.name, privacy: .public) with outcome \(outcome, privacy: .public).")
    }

    func triggerSwipe(_ direction: CardSwipeDirection) {
        guard self.profiles.isNotEmpty else {
            logger.debug("Swipe trigger ignored because deck is empty.")
            return
        }

        logger.debug("Triggering programmatic swipe with direction \(direction.logDescription, privacy: .public).")
        self.popTrigger = direction
    }

    func reloadProfiles() {
        self.profiles = DemoProfileFactory.makeProfiles()
        self.swipeHistory.removeAll()
        self.selectedProfile = nil
        self.popTrigger = nil
        logger.info("Reloaded profile list with \(self.profiles.count, privacy: .public) entries.")
    }
}
