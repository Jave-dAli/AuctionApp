//
//  CreateAuctionView.swift
//  AuctionApp
//

import SwiftUI
import UIKit

struct CreateAuctionView: View {
    @EnvironmentObject private var environment: AppEnvironment
    @StateObject private var viewModel: CreateAuctionViewModel
    @FocusState private var focused: Bool

    init(auctionService: FirestoreAuctionService, imageStorage: ImageStorageService) {
        _viewModel = StateObject(wrappedValue: CreateAuctionViewModel(auctionService: auctionService, imageStorage: imageStorage))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("List a timed auction. It is stored in Firestore and appears on Home for other signed-in members.")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.muted)
                    if let note = viewModel.inspirationNote {
                        NoticeBanner(text: note)
                    }
                    if let notice = viewModel.storageNotice {
                        NoticeBanner(text: notice)
                    }
                    labeledField("Title", text: $viewModel.title)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Description")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(AppTheme.muted)
                        TextEditor(text: $viewModel.details)
                            .frame(minHeight: 120)
                            .padding(8)
                            .background(AppTheme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.line, lineWidth: 1))
                            .accessibilityLabel("Description")
                    }
                    Text("Category")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(AppTheme.muted)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(AuctionCategory.allCases) { category in
                                CategoryChipView(title: category.title, isSelected: viewModel.category == category) {
                                    viewModel.category = category
                                }
                            }
                        }
                    }
                    labeledField("Starting price", text: $viewModel.startingPrice)
                        .keyboardType(.decimalPad)
                    labeledField("Minimum bid increment", text: $viewModel.minimumIncrement)
                        .keyboardType(.decimalPad)
                    Text("Duration")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(AppTheme.muted)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            durationChip("1 hour", hours: 1)
                            durationChip("1 day", hours: 24)
                            durationChip("3 days", hours: 72)
                            durationChip("7 days", hours: 168)
                        }
                    }
                    DatePicker(
                        "Ends",
                        selection: $viewModel.endAt,
                        in: Date().addingTimeInterval(AppConstants.minimumAuctionLeadTime)...,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .accessibilityLabel("Auction end date")
                    photoRow
                    if viewModel.isSaving && viewModel.uploadProgress > 0 {
                        ProgressView(value: viewModel.uploadProgress) {
                            Text("Uploading photos…")
                                .font(.caption)
                        }
                        .accessibilityLabel("Upload progress")
                    }
                    if let error = viewModel.errorMessage {
                        NoticeBanner(text: error, isError: true)
                    }
                    if let success = viewModel.successMessage {
                        NoticeBanner(text: success)
                    }
                    PrimaryButton(title: "List auction", isLoading: viewModel.isSaving, isEnabled: environment.userID != nil) {
                        guard let userId = environment.userID else { return }
                        let name = environment.profile?.fullName ?? "Seller"
                        Task { _ = await viewModel.save(sellerId: userId, sellerName: name) }
                    }
                }
                .padding(20)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Sell")
            .focused($focused)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focused = false
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                }
            }
            .onAppear {
                viewModel.apply(environment.sellPrefill)
                environment.sellPrefill = nil
            }
            .onChange(of: environment.sellPrefill) { prefill in
                viewModel.apply(prefill)
                environment.sellPrefill = nil
            }
        }
    }

    private var photoRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Photos")
                .font(.caption.weight(.semibold))
                .foregroundColor(AppTheme.muted)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(viewModel.images.enumerated()), id: \.offset) { index, image in
                        ZStack(alignment: .topTrailing) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 96, height: 96)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            Button {
                                viewModel.removeImage(at: index)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.white)
                                    .background(Circle().fill(Color.black.opacity(0.45)))
                            }
                            .accessibilityLabel("Remove photo \(index + 1)")
                        }
                    }
                }
            }
            PhotoCaptureMenu(onImage: { viewModel.addImage($0) }, onSample: { viewModel.useSampleImage() })
            Text("Preview the photo before listing. Retake it by removing the thumbnail and adding another.")
                .font(.caption)
                .foregroundColor(AppTheme.muted)
        }
    }

    private func durationChip(_ title: String, hours: Double) -> some View {
        CategoryChipView(title: title, isSelected: false) {
            viewModel.endAt = Date().addingTimeInterval(hours * 3600)
        }
    }

    private func labeledField(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(AppTheme.muted)
            TextField(title, text: text)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(AppTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.line, lineWidth: 1))
                .accessibilityLabel(title)
        }
    }
}
