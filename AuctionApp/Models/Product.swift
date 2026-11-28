//
//  Product.swift
//  AuctionApp
//

import Foundation

struct Product: Identifiable, Codable, Equatable {
    let id: Int
    let title: String
    let description: String
    let category: String
    let price: Double
    let discountPercentage: Double?
    let rating: Double?
    let stock: Int?
    let brand: String?
    let thumbnail: String?
    let images: [String]?

    var displayImages: [String] {
        if let images, !images.isEmpty {
            return images
        }
        if let thumbnail, !thumbnail.isEmpty {
            return [thumbnail]
        }
        return []
    }
}

struct ProductPage: Codable, Equatable {
    let products: [Product]
    let total: Int
    let skip: Int
    let limit: Int
}

enum ProductDecoder {
    static func decodePage(from data: Data) throws -> ProductPage {
        if data.isEmpty {
            throw AppError.decoding("The product catalog response was empty.")
        }
        do {
            let decoder = JSONDecoder()
            return try decoder.decode(ProductPage.self, from: data)
        } catch {
            throw AppError.decoding("The product catalog could not be read.")
        }
    }
}
