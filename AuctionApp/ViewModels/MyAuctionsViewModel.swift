//
//  MyAuctionsViewModel.swift
//  AuctionApp
//

import Combine
import Foundation

enum MyAuctionSegment: String, CaseIterable, Identifiable {
    case selling = "Selling"
    case bidding = "Bidding"

    var id: String { rawValue }
}

@MainActor
final class MyAuctionsViewModel: ObservableObject {
    @Published var selling: [Auction] = []
    @Published var bidding: [Auction] = []
    @Published var segment: MyAuctionSegment = .selling
    @Published var isLoading = false
    @Published var isDeleting = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let auctionService: FirestoreAuctionService
    private var sellerToken: CancelToken?
    private var userId = ""

    init(auctionService: FirestoreAuctionService) {
        self.auctionService = auctionService
    }

    func start(userId: String, bidAuctionIds: [String]) {
        self.userId = userId
        if sellerToken == nil {
            isLoading = true
            sellerToken = auctionService.listenSellerAuctions(sellerId: userId) { [weak self] result in
                Task { @MainActor in
                    guard let self else { return }
                    self.isLoading = false
                    switch result {
                    case .success(let auctions):
                        self.selling = auctions.sorted { ($0.createdAt ?? .distantPast) > ($1.createdAt ?? .distantPast) }
                        self.errorMessage = nil
                    case .failure(let error):
                        self.errorMessage = error.localizedDescription
                    }
                }
            }
        }
        Task { await loadBids(ids: bidAuctionIds) }
    }

    func loadBids(ids: [String]) async {
        do {
            let auctions = try await auctionService.fetchAuctions(ids: ids)
            bidding = auctions.sorted { $0.endAt < $1.endAt }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func delete(_ auction: Auction) async {
        guard auction.sellerId == userId else {
            errorMessage = "Only the seller can delete this auction."
            return
        }
        isDeleting = true
        defer { isDeleting = false }
        do {
            try await auctionService.deleteAuction(id: auction.id, sellerId: userId)
            successMessage = "Auction deleted."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    var visible: [Auction] {
        segment == .selling ? selling : bidding
    }
}
