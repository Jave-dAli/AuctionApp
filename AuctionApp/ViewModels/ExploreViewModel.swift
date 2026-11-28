//
//  ExploreViewModel.swift
//  AuctionApp
//

import Combine
import Foundation

@MainActor
final class ExploreViewModel: ObservableObject {
    @Published var products: [Product] = []
    @Published var query = ""
    @Published var category = "All"
    @Published var isDownloading = false
    @Published var isParsing = false
    @Published var errorMessage: String?

    private let service: ProductAPIService

    init(service: ProductAPIService) {
        self.service = service
    }

    var categories: [String] {
        let names = Set(products.map(\.category)).sorted()
        return ["All"] + names
    }

    var filtered: [Product] {
        products.filter { product in
            let categoryMatches = category == "All" || product.category == category
            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            let textMatches = trimmed.isEmpty
                || product.title.localizedCaseInsensitiveContains(trimmed)
                || product.description.localizedCaseInsensitiveContains(trimmed)
                || product.category.localizedCaseInsensitiveContains(trimmed)
                || (product.brand ?? "").localizedCaseInsensitiveContains(trimmed)
            return categoryMatches && textMatches
        }
    }

    var statusText: String? {
        if isDownloading { return "Downloading products…" }
        if isParsing { return "Reading product data…" }
        return nil
    }

    func load() async {
        errorMessage = nil
        isDownloading = true
        isParsing = false
        do {
            let data = try await service.downloadCatalog()
            isDownloading = false
            isParsing = true
            products = try await ProductAPIService.parse(data)
            isParsing = false
        } catch {
            isDownloading = false
            isParsing = false
            errorMessage = error.localizedDescription
        }
    }
}
