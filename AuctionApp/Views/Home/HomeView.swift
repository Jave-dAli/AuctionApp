//
//  HomeView.swift
//  AuctionApp
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var environment: AppEnvironment
    @StateObject private var viewModel: HomeViewModel

    init(service: FirestoreAuctionService) {
        _viewModel = StateObject(wrappedValue: HomeViewModel(service: service))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(greeting)
                            .font(.system(.title2, design: .serif))
                            .foregroundColor(AppTheme.ink)
                        Text("Live listings from Firestore. Catalog products stay in Explore.")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.muted)
                    }
                    SearchBarView(text: $viewModel.query, prompt: "Search live auctions")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            CategoryChipView(title: "All", isSelected: viewModel.category == nil) {
                                viewModel.category = nil
                            }
                            ForEach(AuctionCategory.allCases) { category in
                                CategoryChipView(title: category.title, isSelected: viewModel.category == category.title) {
                                    viewModel.category = category.title
                                }
                            }
                        }
                    }
                    if let error = viewModel.errorMessage, viewModel.auctions.isEmpty {
                        ErrorStateView(message: error) {
                            Task { await viewModel.refresh() }
                        }
                    } else if viewModel.isLoading && viewModel.auctions.isEmpty {
                        LoadingView(message: "Loading live auctions…")
                    } else if viewModel.filtered.isEmpty {
                        EmptyStateView(
                            title: "No live auctions",
                            message: viewModel.query.isEmpty ? "Be the first to list something in Sell." : "Nothing matches that search.",
                            symbol: "hammer"
                        )
                    } else {
                        if let error = viewModel.errorMessage {
                            NoticeBanner(text: error, isError: true)
                        }
                        section("Featured", auctions: viewModel.featured, axis: .horizontal)
                        section("Ending soon", auctions: viewModel.endingSoon, axis: .horizontal)
                        section("Recently added", auctions: viewModel.recent, axis: .vertical)
                    }
                }
                .padding(20)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Home")
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { await viewModel.refresh() }
            .navigationDestination(for: AuctionRoute.self) { route in
                AuctionDetailView(auctionId: route.id, service: environment.auctionService)
            }
            .onAppear { viewModel.start() }
        }
    }

    private var greeting: String {
        let name = environment.profile?.firstName ?? "there"
        return "Hello, \(name)"
    }

    private func section(_ title: String, auctions: [Auction], axis: Axis) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundColor(AppTheme.ink)
            if axis == .horizontal {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 14) {
                        ForEach(auctions) { auction in
                            NavigationLink(value: AuctionRoute(id: auction.id)) {
                                AuctionCardView(auction: auction)
                                    .frame(width: 260)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            } else {
                LazyVStack(spacing: 14) {
                    ForEach(auctions) { auction in
                        NavigationLink(value: AuctionRoute(id: auction.id)) {
                            AuctionCardView(auction: auction)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
