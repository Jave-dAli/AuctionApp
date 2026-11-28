//
//  FirebaseImageStorageService.swift
//  AuctionApp
//

import Foundation
import FirebaseStorage

final class FirebaseImageStorageService: ImageStorageService {
    var providerName: String { "Firebase Storage" }
    var isConfigured: Bool { FirebaseBootstrap.isConfigured }
    var statusMessage: String {
        "Firebase Storage is selected. Uploads require a live bucket and the Blaze plan."
    }

    func upload(data: Data, path: String, onProgress: @escaping (Double) -> Void) async throws -> URL {
        guard FirebaseBootstrap.isConfigured else {
            throw AppError.firebaseNotConfigured
        }
        guard data.count <= AppConstants.maxImageBytes else {
            throw AppError.invalidImage
        }
        let reference = Storage.storage().reference().child(path)
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        return try await withCheckedThrowingContinuation { continuation in
            var resumed = false
            let task = reference.putData(data, metadata: metadata)
            task.observe(.progress) { snapshot in
                let fraction = snapshot.progress?.fractionCompleted ?? 0
                DispatchQueue.main.async { onProgress(fraction) }
            }
            task.observe(.success) { _ in
                reference.downloadURL { url, error in
                    guard !resumed else { return }
                    resumed = true
                    if let url {
                        continuation.resume(returning: url)
                    } else {
                        continuation.resume(throwing: AppError.message(error?.localizedDescription ?? "Firebase Storage did not return a download URL."))
                    }
                }
            }
            task.observe(.failure) { snapshot in
                guard !resumed else { return }
                resumed = true
                let message = snapshot.error?.localizedDescription ?? "Firebase Storage upload failed."
                continuation.resume(throwing: AppError.message(message))
            }
        }
    }

    func delete(remoteURL: URL) async throws {
        guard FirebaseBootstrap.isConfigured else {
            throw AppError.firebaseNotConfigured
        }
        do {
            try await Storage.storage().reference(forURL: remoteURL.absoluteString).delete()
        } catch {
            throw AppError.message(error.localizedDescription)
        }
    }
}
