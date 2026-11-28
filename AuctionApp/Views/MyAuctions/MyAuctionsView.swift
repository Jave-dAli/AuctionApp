//
//  MyAuctionsView.swift
//  AuctionApp
//

import SwiftUI

struct MyAuctionsView: View {
    @EnvironmentObject private var environment: AppEnvironment
    @StateObject private var viewModel: MyAuctionsViewModel
    @State private var pendingDelete: Auction?

    init(auctionService: FirestoreAuctionService) {
        _viewModel = StateObject(wrappedValue: MyAuctionsViewModel(auctionService: auctionService))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Auctions", selection: $viewModel.segment) {
                    ForEach(MyAuctionSegment.allCases) { segment in
                        Text(segment.rawValue).tag(segment)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .accessibilityLabel("Auction list")

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        if let error = viewModel.errorMessage {
                            NoticeBanner(text: error, isError: true)
                        }
                        if let success = viewModel.successMessage {
                            NoticeBanner(text: success)
                        }
                        if viewModel.isLoading && viewModel.visible.isEmpty {
                            LoadingView(message: "Loading your auctions…")
                        } else if viewModel.visible.isEmpty {
                            EmptyStateView(
                                title: viewModel.segment == .selling ? "You have no listings" : "You have not bid yet",
                                message: viewModel.segment == .selling ? "Create one from the Sell tab." : "Open a live auction and place a bid.",
                                symbol: "tag"
                            )
                        } else {
                            LazyVStack(spacing: 14) {
                                ForEach(viewModel.visible) { auction in
                                    VStack(alignment: .leading, spacing: 8) {
                                        NavigationLink(value: AuctionRoute(id: auction.id)) {
                                            AuctionCardView(auction: auction)
                                        }
                                        .buttonStyle(.plain)
                                        HStack {
                                            Text("High bid \(Money.string(auction.currentPrice, currencyCode: auction.currency))")
                                                .font(.caption)
                                                .foregroundColor(AppTheme.muted)
                                            Spacer()
                                            if viewModel.segment == .selling && auction.sellerId == environment.userID {
                                                NavigationLink("Edit") {
                                                    EditAuctionView(auction: auction, service: environment.auctionService)
                                                }
                                                .font(.subheadline.weight(.semibold))
                                                .frame(minHeight: 44)
                                                Button("Delete") { pendingDelete = auction }
                                                    .font(.subheadline.weight(.semibold))
                                                    .foregroundColor(AppTheme.danger)
                                                    .frame(minHeight: 44)
                                                    .disabled(viewModel.isDeleting)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("My Auctions")
            .navigationDestination(for: AuctionRoute.self) { route in
                AuctionDetailView(auctionId: route.id, service: environment.auctionService)
            }
            .refreshable {
                if let ids = environment.profile?.bidAuctionIds {
                    await viewModel.loadBids(ids: ids)
                }
            }
            .onAppear { start() }
            .onChange(of: environment.profile?.bidAuctionIds) { _ in start() }
            .confirmationDialog("Delete this auction?", isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }), titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    if let auction = pendingDelete {
                        Task { await viewModel.delete(auction) }
                    }
                    pendingDelete = nil
                }
                Button("Cancel", role: .cancel) { pendingDelete = nil }
            } message: {
                Text("The listing and its bid records will be removed.")
            }
        }
    }

    private func start() {
        guard let userId = environment.userID else { return }
        viewModel.start(userId: userId, bidAuctionIds: environment.profile?.bidAuctionIds ?? [])
    }
}

struct EditAuctionView: View {
    @Environment(\.dismiss) private var dismiss
    @State var auction: Auction
    let service: FirestoreAuctionService
    @State private var isSaving = false
    @State private var message: String?
    @State private var isError = false

    var body: some View {
        Form {
            Section("Listing") {
                TextField("Title", text: $auction.title)
                TextField("Description", text: $auction.details, axis: .vertical)
                Picker("Category", selection: categoryBinding) {
                    ForEach(AuctionCategory.allCases) { category in
                        Text(category.title).tag(category.title)
                    }
                }
            }
            Section("Schedule") {
                TextField("Minimum increment", value: $auction.minimumIncrement, format: .number)
                    .keyboardType(.decimalPad)
                DatePicker("Ends", selection: $auction.endAt, displayedComponents: [.date, .hourAndMinute])
                Picker("Status", selection: $auction.status) {
                    Text("Live").tag(AuctionStatus.active)
                    Text("Cancelled").tag(AuctionStatus.cancelled)
                }
            }
            if let message {
                Section {
                    Text(message)
                        .foregroundColor(isError ? AppTheme.danger : AppTheme.success)
                }
            }
            Section {
                Button(isSaving ? "Saving…" : "Save changes") {
                    Task { await save() }
                }
                .disabled(isSaving)
            }
        }
        .navigationTitle("Edit auction")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var categoryBinding: Binding<String> {
        Binding(get: { auction.category }, set: { auction.category = $0 })
    }

    private func save() async {
        message = nil
        let input = AuctionFormInput(
            title: auction.title,
            details: auction.details,
            category: auction.category,
            startingPrice: String(auction.startingPrice),
            minimumIncrement: String(auction.minimumIncrement),
            endAt: auction.endAt,
            now: Date().addingTimeInterval(-AppConstants.minimumAuctionLeadTime)
        )
        switch Validators.validatedAuction(input) {
        case .failure(let error):
            message = error.localizedDescription
            isError = true
            return
        case .success(let values):
            auction.title = values.title
            auction.details = values.details
            auction.category = values.category
            auction.minimumIncrement = values.minimumIncrement
            auction.endAt = values.endAt
        }
        isSaving = true
        defer { isSaving = false }
        do {
            try await service.updateAuction(auction, editorId: auction.sellerId)
            message = "Changes saved."
            isError = false
        } catch {
            message = error.localizedDescription
            isError = true
        }
    }
}
