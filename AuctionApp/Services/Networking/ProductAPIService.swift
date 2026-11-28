//
//  ProductAPIService.swift
//  AuctionApp
//

import Foundation

final class ProductAPIService {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func downloadCatalog() async throws -> Data {
        guard let url = AppConstants.productsURL else {
            throw AppError.network("The product catalog address is invalid.")
        }
        return try await client.get(url: url)
    }

    func fetchProducts() async throws -> [Product] {
        let data = try await downloadCatalog()
        return try await Self.parse(data)
    }

    static func parse(_ data: Data) async throws -> [Product] {
        try await Task.detached(priority: .userInitiated) {
            try ProductDecoder.decodePage(from: data).products
        }.value
    }
}
