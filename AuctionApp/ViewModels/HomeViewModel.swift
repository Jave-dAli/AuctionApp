//
//  HomeViewModel.swift
//  AuctionApp
//

import Combine
import Foundation

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var auctions: [Auction] = []
    @Published var query = ""
    @Published var category: String?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let service: FirestoreAuctionService
    private var token: CancelToken?

    init(service: FirestoreAuctionService) {
        self.service = service
    }

    func stop() {
        token?.cancel()
        token = nil
    }

    func start() {
        guard token == nil else { return }
        isLoading = true
        token = service.listenActiveAuctions { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                self.isLoading = false
                switch result {
                case .success(let auctions):
                    self.auctions = auctions
                    self.errorMessage = nil
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func refresh() async {
        do {
            auctions = try await service.fetchActiveAuctions()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    var filtered: [Auction] {
        let now = Date()
        return auctions
            .filter { $0.effectiveStatus(at: now) == .active }
            .filter { $0.matches(query: query, category: category) }
            .sorted { $0.endAt < $1.endAt }
    }

    var featured: [Auction] {
        Array(filtered.sorted { $0.currentPrice > $1.currentPrice }.prefix(6))
    }

    var endingSoon: [Auction] {
        Array(filtered.prefix(8))
    }

    var recent: [Auction] {
        Array(filtered.sorted { ($0.createdAt ?? .distantPast) > ($1.createdAt ?? .distantPast) }.prefix(8))
    }
}
