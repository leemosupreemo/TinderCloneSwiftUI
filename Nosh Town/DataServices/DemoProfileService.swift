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

        let samples: [(name: String, color: AccentColorToken, restaurantName: String, rating: Double, status: RestaurantOperatingStatus, distance: Double, categories: Set<DishCategory>)] = [
            (
                name: "Morgan",
                color: .systemTeal,
                restaurantName: "Morgan's Bistro",
                rating: 4.5,
                status: .openUntil("9:30 PM"),
                distance: 1.2,
                categories: [.pasta, .salads]
            ),
            (
                name: "Harper",
                color: .systemPink,
                restaurantName: "Harper's Hearth",
                rating: 4.8,
                status: .openUntil("10:00 PM"),
                distance: 2.4,
                categories: [.hamburgers, .desserts]
            ),
            (
                name: "Dakota",
                color: .systemIndigo,
                restaurantName: "Dakota's Deli",
                rating: 3.9,
                status: .closed,
                distance: 0.6,
                categories: [.sandwiches, .salads]
            ),
            (
                name: "Reese",
                color: .systemTeal,
                restaurantName: "Reese's Ramen",
                rating: 4.2,
                status: .openUntil("11:00 PM"),
                distance: 6.8,
                categories: [.pasta, .sushi]
            ),
            (
                name: "Jordan",
                color: .systemPink,
                restaurantName: "Jordan's Joint",
                rating: 4.9,
                status: .openUntil("1:00 AM"),
                distance: 12.5,
                categories: [.tacos, .hamburgers]
            ),
            (
                name: "Skyler",
                color: .systemIndigo,
                restaurantName: "Skyler's Slice",
                rating: 4.1,
                status: .closed,
                distance: 18.3,
                categories: [.pizza, .desserts]
            )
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
                distanceMiles: sample.distance,
                dishCategories: sample.categories
            )
        }

        logger.debug("Prepared demo profile count: \(profiles.count, privacy: .public).")
        logger.info("Finished generating demo profile data for presentation layer.")
        return profiles
    }
}
