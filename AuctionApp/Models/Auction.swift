//
//  Auction.swift
//  AuctionApp
//

import Foundation

enum AuctionStatus: String, Codable, Equatable {
    case active
    case ended
    case cancelled

    var title: String {
        switch self {
        case .active: return "Live"
        case .ended: return "Ended"
        case .cancelled: return "Cancelled"
        }
    }
}

struct Auction: Identifiable, Equatable {
    var id: String
    var title: String
    var details: String
    var category: String
    var startingPrice: Double
    var currentPrice: Double
    var minimumIncrement: Double
    var currency: String
    var imageURLs: [String]
    var sellerId: String
    var sellerName: String
    var currentBidderId: String?
    var createdAt: Date?
    var updatedAt: Date?
    var endAt: Date
    var status: AuctionStatus
    var bidCount: Int

    func effectiveStatus(at now: Date) -> AuctionStatus {
        if status == .active && endAt <= now {
            return .ended
        }
        return status
    }

    var hasBids: Bool {
        currentBidderId != nil || bidCount > 0
    }

    func minimumNextBid() -> Double {
        if currentBidderId == nil {
            return startingPrice
        }
        return Money.rounded(currentPrice + minimumIncrement)
    }

    func matches(query: String, category: String?) -> Bool {
        if let category, !category.isEmpty, category != self.category {
            return false
        }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return true
        }
        let haystack = "\(title) \(details) \(self.category) \(sellerName)"
        return haystack.localizedCaseInsensitiveContains(trimmed)
    }
}

struct AuctionRoute: Hashable, Identifiable {
    var id: String
}
