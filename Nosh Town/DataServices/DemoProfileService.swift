//
//  DemoProfileService.swift
//  Nosh Town
//

import Foundation
import os

enum DemoProfileService {
    private static let logger = Logger(subsystem: "com.noshtown.app", category: "DemoProfileService")

    static func makeProfiles() -> [Profile] {
        logger.info("Generating demo profile data for presentation layer.")

        let samples: [(name: String, color: AccentColorToken, restaurantName: String, rating: Double, status: RestaurantOperatingStatus, distance: Double)] = [
            (name: "Morgan", color: .systemTeal, restaurantName: "Morgan's Bistro", rating: 4.5, status: .openUntil("9:30 PM"), distance: 1.2),
            (name: "Harper", color: .systemPink, restaurantName: "Harper's Hearth", rating: 4.8, status: .openUntil("10:00 PM"), distance: 2.4),
            (name: "Dakota", color: .systemIndigo, restaurantName: "Dakota's Deli", rating: 3.9, status: .closed, distance: 0.6)
        ]

        let profiles = samples.map { sample -> Profile in
            logger.debug("Preparing profile entity for \(sample.name, privacy: .public) and restaurant \(sample.restaurantName, privacy: .public).")

            return Profile(
                id: UUID(),
                name: sample.name,
                accentColorToken: sample.color,
                restaurantName: sample.restaurantName,
                rating: sample.rating,
                operatingStatus: sample.status,
                distanceMiles: sample.distance
            )
        }

        logger.debug("Prepared demo profile count: \(profiles.count, privacy: .public).")
        logger.info("Finished generating demo profile data for presentation layer.")
        return profiles
    }
}
