//
//  ExploreView.swift
//  AuctionApp
//

import SwiftUI

struct ExploreView: View {
    @EnvironmentObject private var environment: AppEnvironment
    @StateObject private var viewModel: ExploreViewModel

    init(service: ProductAPIService) {
        _viewModel = StateObject(wrappedValue: ExploreViewModel(service: service))
    }

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    NoticeBanner(text: "These products come from the DummyJSON catalog. They are not live auctions.")
                    SearchBarView(text: $viewModel.query, prompt: "Search catalog products")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(viewModel.categories, id: \.self) { category in
                                CategoryChipView(title: category, isSelected: viewModel.category == category) {
                                    viewModel.category = category
                                }
                            }
                        }
                    }
                    if let status = viewModel.statusText, viewModel.products.isEmpty {
                        LoadingView(message: status)
                    } else if let error = viewModel.errorMessage, viewModel.products.isEmpty {
                        ErrorStateView(message: error) {
                            Task { await viewModel.load() }
                        }
                    } else if viewModel.filtered.isEmpty {
                        EmptyStateView(title: "No products", message: "Try another search or category.", symbol: "magnifyingglass")
                    } else {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(viewModel.filtered) { product in
                                NavigationLink(value: product.id) {
                                    ProductCardView(product: product)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Explore")
            .navigationDestination(for: Int.self) { id in
                if let product = viewModel.products.first(where: { $0.id == id }) {
                    ProductDetailView(product: product)
                } else {
                    EmptyStateView(title: "Product unavailable", message: "It is no longer in the loaded catalog.", symbol: "questionmark")
                }
            }
            .task {
                if viewModel.products.isEmpty && viewModel.errorMessage == nil {
                    await viewModel.load()
                }
            }
        }
    }
}

struct ProductDetailView: View {
    @EnvironmentObject private var environment: AppEnvironment
    let product: Product

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                TabView {
                    ForEach(product.displayImages, id: \.self) { link in
                        RemoteImageView(urlString: link, height: 280)
                    }
                }
                .frame(height: 280)
                .tabViewStyle(.page)
                .auctionCard()

                Text(product.category)
                    .font(.caption.weight(.bold))
                    .foregroundColor(AppTheme.muted)
                Text(product.title)
                    .font(.system(.title2, design: .serif))
                    .foregroundColor(AppTheme.ink)
                Text("Catalog price \(Money.string(product.price))")
                    .font(.headline)
                if let brand = product.brand, !brand.isEmpty {
                    Text(brand)
                        .font(.subheadline)
                        .foregroundColor(AppTheme.muted)
                }
                Text(product.description)
                    .font(.body)
                    .foregroundColor(AppTheme.ink)
                NoticeBanner(text: "This is inspiration from an external catalog, not a listing you can bid on.")
                if environment.firebaseConfigured && environment.userID != nil {
                    PrimaryButton(title: "Use as auction inspiration") {
                        environment.sellPrefill = SellPrefill(
                            title: product.title,
                            details: product.description,
                            category: AuctionCategory.fromCatalogCategory(product.category),
                            suggestedPrice: product.price,
                            note: "Text was copied from the DummyJSON catalog. Add your own photos. This did not create a live auction."
                        )
                        environment.selectedTab = .sell
                    }
                }
            }
            .padding(20)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Product")
        .navigationBarTitleDisplayMode(.inline)
    }
}
