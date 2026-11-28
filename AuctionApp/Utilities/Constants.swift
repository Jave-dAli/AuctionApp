//
//  Constants.swift
//  AuctionApp
//

import CoreGraphics
import Foundation

enum AppConstants {
    static let currencyCode = "USD"
    static let minimumPasswordLength = 6
    static let minimumAuctionLeadTime: TimeInterval = 60 * 60
    static let productCatalogLimit = 100
    static let maxImageDimension: CGFloat = 1600
    static let imageJPEGQuality: CGFloat = 0.82
    static let maxImageBytes = 5 * 1024 * 1024

    static var productsURL: URL? {
        URL(string: "https://dummyjson.com/products?limit=\(productCatalogLimit)")
    }
}

enum StorageConfiguration {
    /// auto, firebase, cloudinary, or none.
    /// auto uses Cloudinary only when both values below are non-empty.
    /// Firebase Storage is not selected automatically because this project has no active Storage bucket.
    static var providerPreference: String {
        let raw = Bundle.main.object(forInfoDictionaryKey: "ImageStorageProvider") as? String
        let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "auto" : trimmed.lowercased()
    }

    static var cloudinaryCloudName: String {
        (Bundle.main.object(forInfoDictionaryKey: "CloudinaryCloudName") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    static var cloudinaryUploadPreset: String {
        (Bundle.main.object(forInfoDictionaryKey: "CloudinaryUploadPreset") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    static var cloudinaryIsConfigured: Bool {
        !cloudinaryCloudName.isEmpty && !cloudinaryUploadPreset.isEmpty
    }

    static var activeProviderDescription: String {
        switch providerPreference {
        case "firebase":
            return "Firebase Storage (explicit). Uploads fail until Blaze billing and a bucket are enabled."
        case "cloudinary":
            return cloudinaryIsConfigured
                ? "Cloudinary unsigned upload preset."
                : "Cloudinary was selected, but the cloud name or unsigned upload preset is empty."
        case "none":
            return "Cloud upload is turned off. Photos stay on this device."
        default:
            return cloudinaryIsConfigured
                ? "Cloudinary unsigned upload preset."
                : "No cloud image provider is configured. Photos can be previewed on this device only."
        }
    }
}
