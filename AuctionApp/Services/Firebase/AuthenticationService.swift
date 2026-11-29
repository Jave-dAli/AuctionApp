//
//  AuthenticationService.swift
//  AuctionApp
//

import Foundation
import FirebaseAuth

protocol CancelToken: AnyObject {
    func cancel()
}

final class ClosureToken: CancelToken {
    private var onCancel: (() -> Void)?
    private(set) var isCancelled = false

    init(_ onCancel: @escaping () -> Void = {}) {
        self.onCancel = onCancel
    }

    func cancel() {
        isCancelled = true
        onCancel?()
        onCancel = nil
    }

    func bind(_ onCancel: @escaping () -> Void) {
        if isCancelled {
            onCancel()
        } else {
            self.onCancel = onCancel
        }
    }
}

struct AuthenticatedUser: Equatable {
    var id: String
    var email: String
    var displayName: String?
}

final class AuthenticationService {
    func currentUser() -> AuthenticatedUser? {
        guard FirebaseBootstrap.isConfigured, let user = Auth.auth().currentUser else {
            return nil
        }
        return AuthenticatedUser(id: user.uid, email: user.email ?? "", displayName: user.displayName)
    }

    func observe(_ handler: @escaping (AuthenticatedUser?) -> Void) -> CancelToken {
        guard FirebaseBootstrap.isConfigured else {
            handler(nil)
            return ClosureToken {}
        }
        let handle = Auth.auth().addStateDidChangeListener { _, user in
            guard let user else {
                handler(nil)
                return
            }
            handler(AuthenticatedUser(id: user.uid, email: user.email ?? "", displayName: user.displayName))
        }
        return ClosureToken {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }

    func register(fullName: String, email: String, password: String) async throws -> AuthenticatedUser {
        try requireConfigured()
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            let change = result.user.createProfileChangeRequest()
            change.displayName = fullName
            try await change.commitChanges()
            try await result.user.reload()
            return AuthenticatedUser(
                id: result.user.uid,
                email: result.user.email ?? email,
                displayName: result.user.displayName ?? fullName
            )
        } catch {
            throw map(error)
        }
    }

    func login(email: String, password: String) async throws -> AuthenticatedUser {
        try requireConfigured()
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            return AuthenticatedUser(
                id: result.user.uid,
                email: result.user.email ?? email,
                displayName: result.user.displayName
            )
        } catch {
            throw map(error)
        }
    }

    func sendPasswordReset(email: String) async throws {
        try requireConfigured()
        do {
            try await Auth.auth().sendPasswordReset(withEmail: email)
        } catch {
            throw map(error)
        }
    }

    func prepareFirestoreAccess() async throws {
        try requireConfigured()
        guard let user = Auth.auth().currentUser else {
            throw AppError.notAuthenticated
        }
        _ = try await user.getIDToken()
    }

    func logout() throws {
        try requireConfigured()
        do {
            try Auth.auth().signOut()
        } catch {
            throw map(error)
        }
    }

    private func requireConfigured() throws {
        if !FirebaseBootstrap.isConfigured {
            throw AppError.firebaseNotConfigured
        }
    }

    private func map(_ error: Error) -> AppError {
        let nsError = error as NSError
        guard nsError.domain == AuthErrorDomain, let code = AuthErrorCode.Code(rawValue: nsError.code) else {
            return .message(error.localizedDescription)
        }
        switch code {
        case .emailAlreadyInUse:
            return .message("An account with that email already exists. Sign in instead.")
        case .invalidEmail:
            return .message("That email address is not valid.")
        case .weakPassword:
            return .message("Choose a stronger password. Firebase requires at least 6 characters.")
        case .wrongPassword, .invalidCredential:
            return .message("The email or password is incorrect.")
        case .userNotFound:
            return .message("No account was found for that email.")
        case .networkError:
            return .network("The network request to Firebase failed. Try again.")
        case .tooManyRequests:
            return .message("Too many attempts. Wait a moment and try again.")
        case .userDisabled:
            return .message("This account has been disabled.")
        default:
            return .message(error.localizedDescription)
        }
    }
}
