//
//  AppEnvironment.swift
//  AuctionApp
//

import Combine
import Foundation

enum AppTab: Hashable {
    case home
    case explore
    case sell
    case myAuctions
    case profile
}

struct SellPrefill: Equatable {
    var title: String
    var details: String
    var category: AuctionCategory
    var suggestedPrice: Double?
    var note: String
}

@MainActor
final class AppEnvironment: ObservableObject {
    @Published var userID: String?
    @Published var profile: UserProfile?
    @Published var isAuthResolved = false
    @Published var selectedTab: AppTab = .home
    @Published var sellPrefill: SellPrefill?
    @Published var profileError: String?

    /// Set before Firebase Auth creates the account so the profile listener
    /// never writes the placeholder name during registration.
    var pendingRegistrationName: String?

    let firebaseConfigured: Bool
    let authService: AuthenticationService
    let userService: FirestoreUserService
    let auctionService: FirestoreAuctionService
    let productService: ProductAPIService
    let imageStorage: ImageStorageService

    private var authToken: CancelToken?
    private var profileToken: CancelToken?
    private var didStart = false

    init() {
        FirebaseBootstrap.configureIfPossible()
        firebaseConfigured = FirebaseBootstrap.isConfigured
        authService = AuthenticationService()
        userService = FirestoreUserService()
        auctionService = FirestoreAuctionService()
        productService = ProductAPIService()
        imageStorage = ImageStorageFactory.make()
    }

    func start() {
        guard !didStart else { return }
        didStart = true
        guard firebaseConfigured else {
            isAuthResolved = true
            return
        }
        authToken = authService.observe { [weak self] user in
            Task { @MainActor in
                self?.apply(user)
            }
        }
    }

    func apply(_ user: AuthenticatedUser?) {
        profileToken?.cancel()
        profileToken = nil
        guard let user else {
            userID = nil
            profile = nil
            isAuthResolved = true
            return
        }
        userID = user.id
        profileToken = userService.listen(userId: user.id) { [weak self] result in
            Task { @MainActor in
                switch result {
                case .success(let profile):
                    if let profile {
                        self?.profile = profile
                        self?.profileError = nil
                        await self?.replaceGeneratedNameIfNeeded(profile)
                    } else {
                        await self?.repairMissingProfile(for: user)
                    }
                case .failure(let error):
                    self?.profileError = error.localizedDescription
                }
                self?.isAuthResolved = true
            }
        }
    }

    func repairMissingProfile(for user: AuthenticatedUser) async {
        guard let name = resolvedRegistrationName() else { return }
        let profile = UserProfile(
            id: user.id,
            fullName: name,
            email: authService.currentUser()?.email ?? user.email,
            profileImageURL: nil,
            createdAt: nil,
            updatedAt: nil,
            bidAuctionIds: []
        )
        do {
            try await userService.createProfile(profile)
            if pendingRegistrationName != nil {
                pendingRegistrationName = nil
            }
        } catch {
            profileError = error.localizedDescription
        }
    }

    func replaceGeneratedNameIfNeeded(_ profile: UserProfile) async {
        guard UserProfile.isGeneratedName(profile.fullName) else { return }
        guard let name = resolvedRegistrationName() else { return }
        do {
            try await userService.updateProfile(userId: profile.id, fullName: name, uploadedImageURL: nil)
            pendingRegistrationName = nil
        } catch {
            profileError = error.localizedDescription
        }
    }

    private func resolvedRegistrationName() -> String? {
        let pending = pendingRegistrationName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if pending.count > 1, !UserProfile.isGeneratedName(pending) {
            return pending
        }
        let authName = authService.currentUser()?.displayName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard authName.count > 1, !UserProfile.isGeneratedName(authName) else { return nil }
        return authName
    }

    func signOut() {
        do {
            try authService.logout()
        } catch {
            profileError = error.localizedDescription
        }
    }
}
