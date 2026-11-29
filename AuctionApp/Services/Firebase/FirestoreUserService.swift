//
//  FirestoreUserService.swift
//  AuctionApp
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

final class FirestoreUserService {
    private let database: Firestore

    init(database: Firestore? = nil) {
        if let database {
            self.database = database
        } else {
            self.database = Firestore.firestore()
        }
    }

    func createProfile(_ profile: UserProfile) async throws {
        try requireConfigured()
        // Never write the placeholder name into Firestore.
        guard !UserProfile.isGeneratedName(profile.fullName) else { return }

        let reference = database.collection("users").document(profile.id)
        let snapshot = try await reference.getDocument()
        if snapshot.exists {
            try await keepRegistrationName(profile, existing: snapshot)
            return
        }
        do {
            try await reference.setData(Self.creationData(profile))
        } catch {
            let latest = try await reference.getDocument()
            if latest.exists {
                try await keepRegistrationName(profile, existing: latest)
                return
            }
            throw error
        }
    }

    private func keepRegistrationName(_ profile: UserProfile, existing: DocumentSnapshot) async throws {
        let current = existing.data()?["fullName"] as? String ?? ""
        guard current != profile.fullName else { return }
        // Only replace an empty or placeholder name with the registration name.
        guard UserProfile.isGeneratedName(current) else { return }
        try await updateProfile(userId: profile.id, fullName: profile.fullName, uploadedImageURL: nil)
    }

    func fetchProfile(userId: String) async throws -> UserProfile? {
        try requireConfigured()
        let snapshot = try await database.collection("users").document(userId).getDocument()
        guard snapshot.exists else { return nil }
        return Self.profile(from: snapshot)
    }

    func updateProfile(userId: String, fullName: String, uploadedImageURL: String?) async throws {
        try requireConfigured()
        guard AuthMatches.currentUserId == userId else {
            throw AppError.notAuthenticated
        }
        var data: [String: Any] = [
            "fullName": fullName,
            "updatedAt": FieldValue.serverTimestamp()
        ]
        if let uploadedImageURL, uploadedImageURL.hasPrefix("https://") {
            data["profileImageURL"] = uploadedImageURL
        }
        try await database.collection("users").document(userId).updateData(data)
    }

    func listen(userId: String, onChange: @escaping (Result<UserProfile?, Error>) -> Void) -> CancelToken {
        guard FirebaseBootstrap.isConfigured else {
            onChange(.failure(AppError.firebaseNotConfigured))
            return ClosureToken {}
        }
        let registration = database.collection("users").document(userId).addSnapshotListener { snapshot, error in
            if let error {
                DispatchQueue.main.async { onChange(.failure(error)) }
                return
            }
            guard let snapshot else {
                DispatchQueue.main.async { onChange(.success(nil)) }
                return
            }
            if !snapshot.exists {
                DispatchQueue.main.async { onChange(.success(nil)) }
                return
            }
            DispatchQueue.main.async { onChange(.success(Self.profile(from: snapshot))) }
        }
        return ClosureToken { registration.remove() }
    }

    private func requireConfigured() throws {
        if !FirebaseBootstrap.isConfigured {
            throw AppError.firebaseNotConfigured
        }
    }

    private static func creationData(_ profile: UserProfile) -> [String: Any] {
        var data: [String: Any] = [
            "uid": profile.id,
            "fullName": profile.fullName,
            "email": profile.email,
            "createdAt": FieldValue.serverTimestamp(),
            "updatedAt": FieldValue.serverTimestamp(),
            "bidAuctionIds": profile.bidAuctionIds
        ]
        if let profileImageURL = profile.profileImageURL, !profileImageURL.isEmpty {
            data["profileImageURL"] = profileImageURL
        } else {
            data["profileImageURL"] = NSNull()
        }
        return data
    }

    static func profile(from snapshot: DocumentSnapshot) -> UserProfile? {
        guard let data = snapshot.data() else { return nil }
        let id = (data["uid"] as? String) ?? snapshot.documentID
        let fullName = data["fullName"] as? String ?? ""
        let email = data["email"] as? String ?? ""
        let image = data["profileImageURL"] as? String
        let bids = data["bidAuctionIds"] as? [String] ?? []
        return UserProfile(
            id: id,
            fullName: fullName,
            email: email,
            profileImageURL: image?.isEmpty == true ? nil : image,
            createdAt: FirestoreValues.date(data["createdAt"]),
            updatedAt: FirestoreValues.date(data["updatedAt"]),
            bidAuctionIds: bids
        )
    }
}

enum AuthMatches {
    static var currentUserId: String? {
        FirebaseBootstrap.isConfigured ? Auth.auth().currentUser?.uid : nil
    }
}

enum FirestoreValues {
    static func date(_ value: Any?) -> Date? {
        if let timestamp = value as? Timestamp {
            return timestamp.dateValue()
        }
        if let date = value as? Date {
            return date
        }
        return nil
    }

    static func double(_ value: Any?) -> Double? {
        if let number = value as? Double {
            return number
        }
        if let number = value as? Int {
            return Double(number)
        }
        if let number = value as? NSNumber {
            return number.doubleValue
        }
        return nil
    }

    static func int(_ value: Any?) -> Int {
        if let number = value as? Int {
            return number
        }
        if let number = value as? NSNumber {
            return number.intValue
        }
        return 0
    }
}
