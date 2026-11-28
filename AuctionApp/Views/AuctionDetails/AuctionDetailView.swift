//
//  AuctionDetailView.swift
//  AuctionApp
//

import SwiftUI

struct AuctionDetailView: View {
    @EnvironmentObject private var environment: AppEnvironment
    @StateObject private var viewModel: AuctionDetailViewModel
    @State private var showBidSheet = false

    init(auctionId: String, service: FirestoreAuctionService) {
        _viewModel = StateObject(wrappedValue: AuctionDetailViewModel(auctionId: auctionId, service: service))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if viewModel.isLoading && viewModel.auction == nil {
                    LoadingView(message: "Loading auction…")
                } else if let auction = viewModel.auction {
                    gallery(auction)
                    HStack {
                        Text(auction.category)
                            .font(.caption.weight(.bold))
                            .foregroundColor(AppTheme.muted)
                        Spacer()
                        StatusBadge(status: auction.effectiveStatus(at: Date()))
                    }
                    Text(auction.title)
                        .font(.system(.title, design: .serif))
                        .foregroundColor(AppTheme.ink)
                    HStack {
                        priceBlock(title: auction.hasBids ? "Current bid" : "Starting price", amount: auction.currentPrice, currency: auction.currency)
                        Spacer()
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("Time left")
                                .font(.caption)
                                .foregroundColor(AppTheme.muted)
                            TimelineView(.periodic(from: Date(), by: 1)) { context in
                                Text(DateFormatterUtility.remaining(until: auction.endAt, now: context.date))
                                    .font(.headline)
                                    .foregroundColor(AppTheme.ink)
                                    .accessibilityLabel("Time remaining")
                            }
                        }
                    }
                    Text("Seller \(auction.sellerName)")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.muted)
                    Text("Opens at \(Money.string(auction.startingPrice, currencyCode: auction.currency)). Minimum raise \(Money.string(auction.minimumIncrement, currencyCode: auction.currency)).")
                        .font(.footnote)
                        .foregroundColor(AppTheme.muted)
                    Text(auction.details)
                        .font(.body)
                        .foregroundColor(AppTheme.ink)
                    Text("Ends \(DateFormatterUtility.auctionDate(auction.endAt))")
                        .font(.footnote)
                        .foregroundColor(AppTheme.muted)
                    if let error = viewModel.errorMessage {
                        NoticeBanner(text: error, isError: true)
                    }
                    if let success = viewModel.successMessage {
                        NoticeBanner(text: success)
                    }
                    Text("Bid history")
                        .font(.title3.weight(.semibold))
                    if viewModel.bids.isEmpty {
                        EmptyStateView(title: "No bids yet", message: "The starting price is still the current price.", symbol: "banknote")
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(viewModel.bids.enumerated()), id: \.element.id) { index, bid in
                                BidHistoryRow(bid: bid, currency: auction.currency, isHighest: index == 0)
                                if index != viewModel.bids.count - 1 {
                                    Divider()
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .auctionCard()
                    }
                } else {
                    ErrorStateView(message: viewModel.errorMessage ?? "This auction could not be loaded.") {
                        viewModel.start()
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 80)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Auction")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            if let auction = viewModel.auction {
                bidBar(auction)
            }
        }
        .sheet(isPresented: $showBidSheet) {
            if let auction = viewModel.auction {
                PlaceBidSheet(auction: auction, viewModel: viewModel, bidderId: environment.userID ?? "", bidderName: environment.profile?.fullName ?? "Bidder")
            }
        }
        .onAppear { viewModel.start() }
        .onDisappear { viewModel.stop() }
    }

    private func gallery(_ auction: Auction) -> some View {
        let remote = auction.imageURLs
        let local = LocalImageStore.auctionImageURLs(auctionId: auction.id).map(\.absoluteString)
        let images = remote.isEmpty ? local : remote
        return VStack(alignment: .leading, spacing: 8) {
            if images.isEmpty {
                RemoteImageView(urlString: nil, height: 260)
                    .auctionCard()
            } else {
                TabView {
                    ForEach(images, id: \.self) { link in
                        RemoteImageView(urlString: link, height: 260)
                    }
                }
                .frame(height: 260)
                .tabViewStyle(.page)
                .auctionCard()
            }
            if remote.isEmpty && !local.isEmpty {
                Text("Showing a photo saved on this device. It was not uploaded.")
                    .font(.caption)
                    .foregroundColor(AppTheme.muted)
            }
        }
    }

    private func priceBlock(title: String, amount: Double, currency: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(AppTheme.muted)
            Text(Money.string(amount, currencyCode: currency))
                .font(.title2.weight(.bold))
                .foregroundColor(AppTheme.ink)
        }
    }

    @ViewBuilder
    private func bidBar(_ auction: Auction) -> some View {
        let status = auction.effectiveStatus(at: Date())
        VStack(spacing: 0) {
            Divider()
            Group {
                if environment.userID == auction.sellerId {
                    Text("This is your auction.")
                        .font(.subheadline.weight(.semibold))
                } else if status != .active {
                    Text(status == .cancelled ? "Bidding is closed because the auction was cancelled." : "Bidding is closed because the auction has ended.")
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                } else {
                    PrimaryButton(title: "Place bid", isLoading: false) {
                        showBidSheet = true
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .background(AppTheme.background)
    }
}

struct PlaceBidSheet: View {
    let auction: Auction
    @ObservedObject var viewModel: AuctionDetailViewModel
    let bidderId: String
    let bidderName: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Minimum bid \(Money.string(auction.minimumNextBid(), currencyCode: auction.currency))")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.muted)
                TextField("Your bid", text: $viewModel.bidAmount)
                    .keyboardType(.decimalPad)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 48)
                    .background(AppTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityLabel("Bid amount")
                if let message = viewModel.validationMessage {
                    NoticeBanner(text: message, isError: true)
                }
                if let message = viewModel.successMessage {
                    NoticeBanner(text: message)
                }
                if let message = viewModel.errorMessage {
                    NoticeBanner(text: message, isError: true)
                }
                PrimaryButton(title: "Submit bid", isLoading: viewModel.isPlacingBid, isEnabled: !bidderId.isEmpty) {
                    Task {
                        await viewModel.placeBid(bidderId: bidderId, bidderName: bidderName)
                    }
                }
                Spacer()
            }
            .padding(20)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Place a bid")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
