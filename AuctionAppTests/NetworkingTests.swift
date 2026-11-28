//
//  NetworkingTests.swift
//  AuctionAppTests
//

import XCTest
@testable import AuctionApp

final class NetworkingTests: XCTestCase {
    private let sample = """
    {
      "products": [
        {
          "id": 1,
          "title": "iPhone 9",
          "description": "An apple mobile which is nothing like apple",
          "category": "smartphones",
          "price": 549,
          "discountPercentage": 12.96,
          "rating": 4.69,
          "stock": 94,
          "brand": "Apple",
          "thumbnail": "https://cdn.dummyjson.com/product-images/1/thumbnail.jpg",
          "images": ["https://cdn.dummyjson.com/product-images/1/1.jpg"]
        },
        {
          "id": 2,
          "title": "Plain item",
          "description": "No optional brand",
          "category": "groceries",
          "price": 3.5,
          "images": []
        }
      ],
      "total": 2,
      "skip": 0,
      "limit": 30
    }
    """.data(using: .utf8) ?? Data()

    func testDecodesProductPage() throws {
        let page = try ProductDecoder.decodePage(from: sample)
        XCTAssertEqual(page.products.count, 2)
        XCTAssertEqual(page.total, 2)
        XCTAssertEqual(page.products[0].title, "iPhone 9")
        XCTAssertEqual(page.products[0].price, 549)
        XCTAssertEqual(page.products[0].brand, "Apple")
        XCTAssertEqual(page.products[0].displayImages.count, 1)
        XCTAssertNil(page.products[1].brand)
        XCTAssertEqual(page.products[1].category, "groceries")
    }

    func testEmptyProductListDecodes() throws {
        let data = #"{"products":[],"total":0,"skip":0,"limit":30}"#.data(using: .utf8) ?? Data()
        let page = try ProductDecoder.decodePage(from: data)
        XCTAssertTrue(page.products.isEmpty)
        XCTAssertEqual(page.total, 0)
    }

    func testInvalidJSONThrowsDecodingError() {
        XCTAssertThrowsError(try ProductDecoder.decodePage(from: Data("not-json".utf8))) { error in
            guard case AppError.decoding = error else {
                return XCTFail("Expected a decoding error")
            }
        }
    }

    func testEmptyBodyThrowsDecodingError() {
        XCTAssertThrowsError(try ProductDecoder.decodePage(from: Data())) { error in
            guard case AppError.decoding = error else {
                return XCTFail("Expected a decoding error")
            }
        }
    }

    func testWrongPriceTypeThrows() {
        let data = #"{"products":[{"id":1,"title":"Bad","description":"Bad","category":"other","price":"free"}],"total":1,"skip":0,"limit":1}"#.data(using: .utf8) ?? Data()
        XCTAssertThrowsError(try ProductDecoder.decodePage(from: data))
    }

    func testHTTPErrorIsReported() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        StubURLProtocol.handler = { request in
            guard let response = HTTPURLResponse(url: request.url ?? URL(fileURLWithPath: "/"), statusCode: 500, httpVersion: nil, headerFields: nil) else {
                throw URLError(.badServerResponse)
            }
            return (response, Data())
        }
        let client = APIClient(session: URLSession(configuration: configuration))
        let url = try XCTUnwrap(URL(string: "https://dummyjson.com/products?limit=1"))
        do {
            _ = try await client.get(url: url)
            XCTFail("Expected an HTTP error")
        } catch let error as AppError {
            XCTAssertTrue(error.localizedDescription.contains("500"))
        }
    }

    func testTimeoutIsReported() async {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        StubURLProtocol.handler = { _ in
            throw URLError(.timedOut)
        }
        let client = APIClient(session: URLSession(configuration: configuration))
        guard let url = URL(string: "https://dummyjson.com/products") else {
            return XCTFail("Bad URL")
        }
        do {
            _ = try await client.get(url: url)
            XCTFail("Expected a timeout")
        } catch let error as AppError {
            XCTAssertTrue(error.localizedDescription.localizedCaseInsensitiveContains("timed out"))
        } catch {
            XCTFail("Unexpected error \(error)")
        }
    }
}

final class StubURLProtocol: URLProtocol {
    static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = StubURLProtocol.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
