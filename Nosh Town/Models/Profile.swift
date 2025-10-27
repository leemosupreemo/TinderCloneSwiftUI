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
    let dishCategories: Set<DishCategory>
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

enum DishCategory: String, CaseIterable, Hashable, Identifiable {
    case pasta
    case hamburgers
    case sushi
    case tacos
    case desserts
    case salads
    case pizza
    case sandwiches

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .pasta:
            return "Pasta"
        case .hamburgers:
            return "Hamburgers"
        case .sushi:
            return "Sushi"
        case .tacos:
            return "Tacos"
        case .desserts:
            return "Desserts"
        case .salads:
            return "Salads"
        case .pizza:
            return "Pizza"
        case .sandwiches:
            return "Sandwiches"
        }
    }
}
