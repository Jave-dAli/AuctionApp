//
//  ImageStorageService.swift
//  AuctionApp
//

import Foundation

protocol ImageStorageService: AnyObject {
    var providerName: String { get }
    var isConfigured: Bool { get }
    var statusMessage: String { get }
    func upload(data: Data, path: String, onProgress: @escaping (Double) -> Void) async throws -> URL
    func delete(remoteURL: URL) async throws
}

enum ImageStorageFactory {
    static func make() -> ImageStorageService {
        switch StorageConfiguration.providerPreference {
        case "firebase":
            return FirebaseImageStorageService()
        case "cloudinary":
            if StorageConfiguration.cloudinaryIsConfigured {
                return CloudinaryImageStorageService(
                    cloudName: StorageConfiguration.cloudinaryCloudName,
                    uploadPreset: StorageConfiguration.cloudinaryUploadPreset
                )
            }
            return UnconfiguredImageStorageService(
                reason: "Cloudinary is selected, but CloudinaryCloudName or CloudinaryUploadPreset is empty."
            )
        case "none":
            return UnconfiguredImageStorageService(reason: "Image storage is turned off in the app configuration.")
        default:
            if StorageConfiguration.cloudinaryIsConfigured {
                return CloudinaryImageStorageService(
                    cloudName: StorageConfiguration.cloudinaryCloudName,
                    uploadPreset: StorageConfiguration.cloudinaryUploadPreset
                )
            }
            return UnconfiguredImageStorageService(
                reason: "Cloud image upload is not configured. Add a Cloudinary unsigned upload preset, or switch ImageStorageProvider to firebase after Storage is enabled."
            )
        }
    }
}

final class UnconfiguredImageStorageService: ImageStorageService {
    let reason: String

    init(reason: String) {
        self.reason = reason
    }

    var providerName: String { "Not configured" }
    var isConfigured: Bool { false }
    var statusMessage: String { reason }

    func upload(data: Data, path: String, onProgress: @escaping (Double) -> Void) async throws -> URL {
        onProgress(0)
        throw AppError.storageNotConfigured
    }

    func delete(remoteURL: URL) async throws {
        throw AppError.storageNotConfigured
    }
}
