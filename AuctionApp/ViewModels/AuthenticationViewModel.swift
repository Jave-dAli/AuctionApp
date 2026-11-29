//
//  AuthenticationViewModel.swift
//  AuctionApp
//

import Combine
import Foundation

@MainActor
final class AuthenticationViewModel: ObservableObject {
    @Published var fullName = ""
    @Published var email = ""
    @Published var password = ""
    @Published var confirmPassword = ""
    @Published var isBusy = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let authService: AuthenticationService
    private let userService: FirestoreUserService
    private weak var environment: AppEnvironment?

    init(authService: AuthenticationService, userService: FirestoreUserService, environment: AppEnvironment? = nil) {
        self.authService = authService
        self.userService = userService
        self.environment = environment
    }

    func login() async {
        errorMessage = nil
        successMessage = nil
        if let emailError = Validators.emailError(email) {
            errorMessage = emailError
            return
        }
        if let passwordError = Validators.passwordError(password) {
            errorMessage = passwordError
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            _ = try await authService.login(email: email.trimmingCharacters(in: .whitespacesAndNewlines), password: password)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func register() async {
        errorMessage = nil
        successMessage = nil
        let input = RegistrationInput(fullName: fullName, email: email, password: password, confirmPassword: confirmPassword)
        let errors = Validators.registrationErrors(input)
        if !errors.isEmpty {
            errorMessage = errors.joined(separator: "\n")
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
            let trimmedName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
            // Publish the typed name before Auth signs the user in so the
            // profile listener cannot invent "Auction member" first.
            environment?.pendingRegistrationName = trimmedName
            let user = try await authService.register(fullName: trimmedName, email: trimmedEmail, password: password)
            let profile = UserProfile(
                id: user.id,
                fullName: trimmedName,
                email: trimmedEmail,
                profileImageURL: nil,
                createdAt: nil,
                updatedAt: nil,
                bidAuctionIds: []
            )
            try await userService.createProfile(profile)
            environment?.pendingRegistrationName = nil
            if var live = environment?.profile, live.id == user.id {
                live.fullName = trimmedName
                environment?.profile = live
            }
            successMessage = "Account created."
        } catch {
            environment?.pendingRegistrationName = nil
            errorMessage = error.localizedDescription
        }
    }

    func sendReset() async {
        errorMessage = nil
        successMessage = nil
        if let emailError = Validators.emailError(email) {
            errorMessage = emailError
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            try await authService.sendPasswordReset(email: email.trimmingCharacters(in: .whitespacesAndNewlines))
            successMessage = "Password reset email sent. Check your inbox."
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
