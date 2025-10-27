//
//  Profile.swift
//  Nosh Town
//

import Foundation

struct Profile: Identifiable, Hashable {
    let id: UUID
    let name: String
    let accentColorToken: AccentColorToken
    let restaurantName: String
    let rating: Double
    let operatingStatus: RestaurantOperatingStatus
    let distanceMiles: Double
}

enum AccentColorToken: String, Hashable {
    case systemTeal
    case systemPink
    case systemIndigo
}

enum RestaurantOperatingStatus: Hashable {
    case openUntil(String)
    case closed
}
