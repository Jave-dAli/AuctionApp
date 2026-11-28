//
//  AuctionFormTests.swift
//  AuctionAppTests
//

import XCTest
@testable import AuctionApp

final class AuctionFormTests: XCTestCase {
    private func input(
        title: String = "Vintage camera",
        details: String = "A working film camera with a leather case.",
        category: String = "Collectibles",
        price: String = "25",
        increment: String = "5",
        endAt: Date? = nil,
        now: Date = Date(timeIntervalSince1970: 1_700_000_000)
    ) -> AuctionFormInput {
        AuctionFormInput(
            title: title,
            details: details,
            category: category,
            startingPrice: price,
            minimumIncrement: increment,
            endAt: endAt ?? now.addingTimeInterval(86_400),
            now: now
        )
    }

    func testValidAuctionForm() throws {
        let result = try Validators.validatedAuction(input()).get()
        XCTAssertEqual(result.title, "Vintage camera")
        XCTAssertEqual(result.startingPrice, 25)
        XCTAssertEqual(result.minimumIncrement, 5)
    }

    func testEmptyTitleIsRejected() {
        guard case .failure(let error) = Validators.validatedAuction(input(title: " ")) else {
            return XCTFail("Expected validation failure")
        }
        XCTAssertTrue(error.localizedDescription.contains("title"))
    }

    func testZeroPriceIsRejected() {
        guard case .failure(let error) = Validators.validatedAuction(input(price: "0")) else {
            return XCTFail("Expected validation failure")
        }
        XCTAssertTrue(error.localizedDescription.contains("starting price"))
    }

    func testZeroIncrementIsRejected() {
        guard case .failure(let error) = Validators.validatedAuction(input(increment: "0")) else {
            return XCTFail("Expected validation failure")
        }
        XCTAssertTrue(error.localizedDescription.contains("increment"))
    }

    func testPastEndDateIsRejected() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        guard case .failure(let error) = Validators.validatedAuction(input(endAt: now, now: now)) else {
            return XCTFail("Expected validation failure")
        }
        XCTAssertTrue(error.localizedDescription.contains("1 hour"))
    }
}
