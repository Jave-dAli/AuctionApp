//
//  BiddingLogicTests.swift
//  AuctionAppTests
//

import XCTest
@testable import AuctionApp

final class BiddingLogicTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    private func auction(
        sellerId: String = "seller",
        starting: Double = 20,
        current: Double = 20,
        increment: Double = 5,
        bidder: String? = nil,
        endOffset: TimeInterval = 3600,
        status: AuctionStatus = .active
    ) -> Auction {
        Auction(
            id: "lot-1",
            title: "Lamp",
            details: "Brass desk lamp",
            category: "Home",
            startingPrice: starting,
            currentPrice: current,
            minimumIncrement: increment,
            currency: "USD",
            imageURLs: [],
            sellerId: sellerId,
            sellerName: "Seller",
            currentBidderId: bidder,
            createdAt: now,
            updatedAt: now,
            endAt: now.addingTimeInterval(endOffset),
            status: status,
            bidCount: bidder == nil ? 0 : 1
        )
    }

    func testFirstBidAtStartingPriceIsValid() {
        let decision = BiddingRules.evaluate(amount: 20, bidderId: "bidder", auction: auction(), now: now)
        XCTAssertTrue(decision.isAllowed)
        XCTAssertNil(decision.rejection)
    }

    func testFirstBidBelowStartingPriceIsRejected() {
        let decision = BiddingRules.evaluate(amount: 19, bidderId: "bidder", auction: auction(), now: now)
        XCTAssertEqual(decision.rejection, .belowStartingPrice(minimum: 20))
    }

    func testSubsequentBidAtIncrementIsValid() {
        let decision = BiddingRules.evaluate(
            amount: 25,
            bidderId: "bidder-2",
            auction: auction(current: 20, bidder: "bidder-1"),
            now: now
        )
        XCTAssertTrue(decision.isAllowed)
    }

    func testBidEqualToCurrentPriceIsRejected() {
        let decision = BiddingRules.evaluate(
            amount: 20,
            bidderId: "bidder-2",
            auction: auction(current: 20, bidder: "bidder-1"),
            now: now
        )
        XCTAssertEqual(decision.rejection, .notAboveCurrentPrice(current: 20))
    }

    func testBidBelowMinimumIncrementIsRejected() {
        let decision = BiddingRules.evaluate(
            amount: 22,
            bidderId: "bidder-2",
            auction: auction(current: 20, increment: 5, bidder: "bidder-1"),
            now: now
        )
        XCTAssertEqual(decision.rejection, .belowMinimumIncrement(minimum: 25))
    }

    func testSellerCannotBid() {
        let decision = BiddingRules.evaluate(amount: 30, bidderId: "seller", auction: auction(), now: now)
        XCTAssertEqual(decision.rejection, .sellerCannotBid)
    }

    func testExpiredAuctionRejectsBid() {
        let decision = BiddingRules.evaluate(amount: 30, bidderId: "bidder", auction: auction(endOffset: -10), now: now)
        XCTAssertEqual(decision.rejection, .auctionExpired)
    }

    func testCancelledAuctionRejectsBid() {
        let decision = BiddingRules.evaluate(amount: 30, bidderId: "bidder", auction: auction(status: .cancelled), now: now)
        XCTAssertEqual(decision.rejection, .auctionClosed)
    }

    func testMissingBidderIsRejected() {
        let decision = BiddingRules.evaluate(amount: 30, bidderId: nil, auction: auction(), now: now)
        XCTAssertEqual(decision.rejection, .notSignedIn)
    }

    func testEffectiveStatusTreatsPastEndAsEnded() {
        let lot = auction(endOffset: -1)
        XCTAssertEqual(lot.effectiveStatus(at: now), .ended)
    }
}
