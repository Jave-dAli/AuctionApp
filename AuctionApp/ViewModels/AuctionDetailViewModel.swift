//
//  AuctionDetailViewModel.swift
//  AuctionApp
//

import Combine
import Foundation

@MainActor
final class AuctionDetailViewModel: ObservableObject {
    @Published var auction: Auction?
    @Published var bids: [Bid] = []
    @Published var bidAmount = ""
    @Published var isLoading = true
    @Published var isPlacingBid = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    @Published var validationMessage: String?

    let auctionId: String
    private let service: FirestoreAuctionService
    private var auctionToken: CancelToken?
    private var bidToken: CancelToken?

    init(auctionId: String, service: FirestoreAuctionService) {
        self.auctionId = auctionId
        self.service = service
    }

    func stop() {
        auctionToken?.cancel()
        bidToken?.cancel()
        auctionToken = nil
        bidToken = nil
    }

    func start() {
        guard auctionToken == nil else { return }
        auctionToken = service.listenAuction(id: auctionId) { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                self.isLoading = false
                switch result {
                case .success(let auction):
                    self.auction = auction
                    self.errorMessage = auction == nil ? "This auction is no longer available." : nil
                    if let auction {
                        await self.service.markEndedIfNeeded(auction)
                    }
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
        bidToken = service.listenBids(auctionId: auctionId) { [weak self] result in
            Task { @MainActor in
                if case .success(let bids) = result {
                    self?.bids = bids
                }
            }
        }
    }

    func placeBid(bidderId: String, bidderName: String) async {
        guard let auction else { return }
        successMessage = nil
        validationMessage = nil
        guard let amount = Validators.parsePrice(bidAmount) else {
            validationMessage = "Enter a valid bid amount."
            return
        }
        let decision = BiddingRules.evaluate(amount: amount, bidderId: bidderId, auction: auction, now: Date())
        guard decision.isAllowed else {
            validationMessage = decision.message
            return
        }
        isPlacingBid = true
        defer { isPlacingBid = false }
        do {
            try await service.placeBid(auctionId: auction.id, amount: amount, bidderId: bidderId, bidderName: bidderName)
            successMessage = "Your bid of \(Money.string(Money.rounded(amount), currencyCode: auction.currency)) was placed."
            bidAmount = ""
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
