//
//  AuctionCategory.swift
//  AuctionApp
//

import Foundation

enum AuctionCategory: String, CaseIterable, Identifiable, Codable {
    case electronics
    case fashion
    case home
    case sports
    case collectibles
    case vehicles
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .electronics: return "Electronics"
        case .fashion: return "Fashion"
        case .home: return "Home"
        case .sports: return "Sports"
        case .collectibles: return "Collectibles"
        case .vehicles: return "Vehicles"
        case .other: return "Other"
        }
    }

    var symbolName: String {
        switch self {
        case .electronics: return "desktopcomputer"
        case .fashion: return "tshirt"
        case .home: return "house"
        case .sports: return "sportscourt"
        case .collectibles: return "seal"
        case .vehicles: return "car"
        case .other: return "square.grid.2x2"
        }
    }

    static func fromCatalogCategory(_ raw: String) -> AuctionCategory {
        let value = raw.lowercased()
        if value.contains("phone") || value.contains("laptop") || value.contains("watch") {
            return .electronics
        }
        if value.contains("shirt") || value.contains("dress") || value.contains("shoe")
            || value.contains("bag") || value.contains("jewel") || value.contains("sunglass")
            || value.contains("fragrance") || value.contains("skincare") || value.contains("top") {
            return .fashion
        }
        if value.contains("furniture") || value.contains("home") || value.contains("light") || value.contains("grocery") {
            return .home
        }
        if value.contains("auto") || value.contains("motor") || value.contains("vehicle") {
            return .vehicles
        }
        return .other
    }
}
