//
//  Bid.swift
//  AuctionApp
//

import Foundation

struct Bid: Identifiable, Equatable {
    var id: String
    var auctionId: String
    var bidderId: String
    var bidderName: String
    var amount: Double
    var createdAt: Date?
}

enum BidRejection: Equatable {
    case notSignedIn
    case sellerCannotBid
    case auctionClosed
    case auctionExpired
    case amountNotPositive
    case belowStartingPrice(minimum: Double)
    case notAboveCurrentPrice(current: Double)
    case belowMinimumIncrement(minimum: Double)
}

struct BidDecision: Equatable {
    var isAllowed: Bool
    var rejection: BidRejection?
    var message: String

    static func allow() -> BidDecision {
        BidDecision(isAllowed: true, rejection: nil, message: "Bid accepted.")
    }

    static func deny(_ rejection: BidRejection, _ message: String) -> BidDecision {
        BidDecision(isAllowed: false, rejection: rejection, message: message)
    }
}

enum BiddingRules {
    static func evaluate(amount: Double, bidderId: String?, auction: Auction, now: Date) -> BidDecision {
        guard let bidderId, !bidderId.isEmpty else {
            return .deny(.notSignedIn, "Sign in before placing a bid.")
        }
        if bidderId == auction.sellerId {
            return .deny(.sellerCannotBid, "You cannot bid on your own auction.")
        }
        let status = auction.effectiveStatus(at: now)
        if status == .cancelled {
            return .deny(.auctionClosed, "This auction was cancelled.")
        }
        if status == .ended || auction.status == .ended {
            return .deny(.auctionExpired, "This auction has ended.")
        }
        if now >= auction.endAt {
            return .deny(.auctionExpired, "This auction has ended.")
        }
        guard amount.isFinite, Money.cents(amount) > 0 else {
            return .deny(.amountNotPositive, "Enter a bid greater than zero.")
        }

        let amountCents = Money.cents(amount)
        if auction.currentBidderId == nil {
            let minimum = auction.startingPrice
            if amountCents < Money.cents(minimum) {
                return .deny(
                    .belowStartingPrice(minimum: minimum),
                    "The first bid must be at least \(Money.string(minimum, currencyCode: auction.currency))."
                )
            }
            return .allow()
        }

        if amountCents <= Money.cents(auction.currentPrice) {
            return .deny(
                .notAboveCurrentPrice(current: auction.currentPrice),
                "Your bid must be higher than the current bid of \(Money.string(auction.currentPrice, currencyCode: auction.currency))."
            )
        }

        let required = auction.minimumNextBid()
        if amountCents < Money.cents(required) {
            return .deny(
                .belowMinimumIncrement(minimum: required),
                "The next bid must be at least \(Money.string(required, currencyCode: auction.currency))."
            )
        }
        return .allow()
    }
}
