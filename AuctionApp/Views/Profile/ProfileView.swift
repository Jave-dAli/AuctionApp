//
//  ProfileView.swift
//  AuctionApp
//

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var environment: AppEnvironment
    @StateObject private var viewModel: ProfileViewModel
    @State private var showEditor = false
    @State private var confirmLogout = false

    init(userService: FirestoreUserService, imageStorage: ImageStorageService) {
        _viewModel = StateObject(wrappedValue: ProfileViewModel(userService: userService, imageStorage: imageStorage))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    if let error = environment.profileError {
                        NoticeBanner(text: error, isError: true)
                    }
                    activity
                    NoticeBanner(text: environment.imageStorage.statusMessage)
                    SecondaryButton(title: "Edit profile") { showEditor = true }
                    Button("Log out") { confirmLogout = true }
                        .font(.headline)
                        .foregroundColor(AppTheme.danger)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .accessibilityLabel("Log out")
                }
                .padding(20)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Profile")
            .sheet(isPresented: $showEditor) {
                if let profile = environment.profile {
                    EditProfileView(profile: profile, viewModel: viewModel)
                }
            }
            .confirmationDialog("Log out of AuctionApp?", isPresented: $confirmLogout, titleVisibility: .visible) {
                Button("Log out", role: .destructive) { environment.signOut() }
                Button("Cancel", role: .cancel) {}
            }
            .onAppear {
                if let profile = environment.profile {
                    viewModel.load(profile: profile)
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 16) {
            avatar
            VStack(alignment: .leading, spacing: 4) {
                Text(environment.profile?.fullName ?? "Member")
                    .font(.title3.weight(.semibold))
                    .foregroundColor(AppTheme.ink)
                Text(environment.profile?.email ?? "")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.muted)
            }
            Spacer()
        }
        .padding(16)
        .auctionCard()
    }

    @ViewBuilder
    private var avatar: some View {
        if let url = environment.profile?.profileImageURL, url.hasPrefix("https") {
            RemoteImageView(urlString: url, height: 72)
                .frame(width: 72, height: 72)
                .clipShape(Circle())
        } else if let image = viewModel.image {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 72, height: 72)
                .clipShape(Circle())
                .accessibilityLabel("Profile photo saved on this device")
        } else {
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 64))
                .foregroundColor(AppTheme.accent)
                .frame(width: 72, height: 72)
                .accessibilityLabel("No profile photo")
        }
    }

    private var activity: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("My activity")
                .font(.headline)
                .foregroundColor(AppTheme.ink)
            HStack {
                activityItem("Bids placed", value: "\(environment.profile?.bidAuctionIds.count ?? 0)")
                activityItem("Member since", value: environment.profile?.createdAt.map { DateFormatterUtility.auctionDate($0) } ?? "Today")
            }
        }
        .padding(16)
        .auctionCard()
    }

    private func activityItem(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(AppTheme.muted)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(AppTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct EditProfileView: View {
    let profile: UserProfile
    @ObservedObject var viewModel: ProfileViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let image = viewModel.image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 140, height: 140)
                            .clipShape(Circle())
                            .frame(maxWidth: .infinity)
                            .accessibilityLabel("Profile photo preview")
                    }
                    PhotoCaptureMenu(onImage: { viewModel.setImage($0) }, onSample: { viewModel.useSampleImage() })
                    Text("Email")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(AppTheme.muted)
                    Text(profile.email)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 48)
                        .background(AppTheme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    Text("Full name")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(AppTheme.muted)
                    TextField("Full name", text: $viewModel.fullName)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 48)
                        .background(AppTheme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    if viewModel.isSaving && viewModel.uploadProgress > 0 {
                        ProgressView(value: viewModel.uploadProgress)
                            .accessibilityLabel("Upload progress")
                    }
                    if let notice = viewModel.storageNotice {
                        NoticeBanner(text: notice)
                    }
                    if let error = viewModel.errorMessage {
                        NoticeBanner(text: error, isError: true)
                    }
                    if let success = viewModel.successMessage {
                        NoticeBanner(text: success)
                    }
                    PrimaryButton(title: "Save profile", isLoading: viewModel.isSaving) {
                        Task { await viewModel.save() }
                    }
                }
                .padding(20)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Edit profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .onAppear { viewModel.load(profile: profile) }
        }
    }
}
