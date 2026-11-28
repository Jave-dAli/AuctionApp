//
//  ProfileViewModel.swift
//  AuctionApp
//

import Combine
import Foundation
import UIKit

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published var fullName = ""
    @Published var image: UIImage?
    @Published var isSaving = false
    @Published var uploadProgress: Double = 0
    @Published var errorMessage: String?
    @Published var successMessage: String?
    @Published var storageNotice: String?

    private let userService: FirestoreUserService
    private let imageStorage: ImageStorageService
    private var userId = ""
    private var email = ""

    init(userService: FirestoreUserService, imageStorage: ImageStorageService) {
        self.userService = userService
        self.imageStorage = imageStorage
        storageNotice = imageStorage.isConfigured ? imageStorage.statusMessage : imageStorage.statusMessage
    }

    func load(profile: UserProfile) {
        userId = profile.id
        email = profile.email
        if fullName.isEmpty {
            fullName = profile.fullName
        }
        if image == nil, let local = LocalImageStore.profileImageURL(userId: profile.id),
           let data = try? Data(contentsOf: local),
           let localImage = UIImage(data: data) {
            image = localImage
        }
    }

    func setImage(_ newImage: UIImage) {
        image = newImage
        do {
            _ = try LocalImageStore.saveProfileImage(newImage, userId: userId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func useSampleImage() {
        setImage(LocalImageStore.sampleImage(title: fullName.isEmpty ? "Profile" : fullName, hue: 0.12))
    }

    func save() async {
        errorMessage = nil
        successMessage = nil
        let name = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard name.count >= 2 else {
            errorMessage = "Enter your full name."
            return
        }
        guard !userId.isEmpty else {
            errorMessage = AppError.notAuthenticated.localizedDescription
            return
        }
        isSaving = true
        uploadProgress = 0
        defer { isSaving = false }
        var remoteURL: String?
        if let image {
            if imageStorage.isConfigured, let data = LocalImageStore.jpegData(from: image) {
                do {
                    let url = try await imageStorage.upload(
                        data: data,
                        path: "users/\(userId)/profile/\(UUID().uuidString).jpg"
                    ) { [weak self] fraction in
                        self?.uploadProgress = fraction
                    }
                    guard url.scheme == "https" else {
                        errorMessage = "The upload did not return a secure URL, so the profile photo link was not saved."
                        return
                    }
                    remoteURL = url.absoluteString
                } catch let error as AppError where error == .storageNotConfigured {
                    remoteURL = nil
                } catch {
                    errorMessage = error.localizedDescription
                    return
                }
            }
            do {
                _ = try LocalImageStore.saveProfileImage(image, userId: userId)
            } catch {
                errorMessage = error.localizedDescription
                return
            }
        }
        do {
            try await userService.updateProfile(userId: userId, fullName: name, uploadedImageURL: remoteURL)
            if image != nil && remoteURL == nil {
                successMessage = "Profile name saved. The photo is on this device only because cloud upload is not configured."
            } else {
                successMessage = "Profile updated."
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    var emailAddress: String { email }
}
