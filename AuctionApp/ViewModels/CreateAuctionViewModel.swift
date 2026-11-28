//
//  CreateAuctionViewModel.swift
//  AuctionApp
//

import Combine
import Foundation
import UIKit

@MainActor
final class CreateAuctionViewModel: ObservableObject {
    @Published var title = ""
    @Published var details = ""
    @Published var category: AuctionCategory = .electronics
    @Published var startingPrice = ""
    @Published var minimumIncrement = "1"
    @Published var endAt = Date().addingTimeInterval(86_400)
    @Published var images: [UIImage] = []
    @Published var isSaving = false
    @Published var uploadProgress: Double = 0
    @Published var errorMessage: String?
    @Published var successMessage: String?
    @Published var storageNotice: String?
    @Published var inspirationNote: String?

    private let auctionService: FirestoreAuctionService
    private let imageStorage: ImageStorageService

    init(auctionService: FirestoreAuctionService, imageStorage: ImageStorageService) {
        self.auctionService = auctionService
        self.imageStorage = imageStorage
        storageNotice = imageStorage.isConfigured ? nil : imageStorage.statusMessage
    }

    func apply(_ prefill: SellPrefill?) {
        guard let prefill else { return }
        title = prefill.title
        details = prefill.details
        category = prefill.category
        if let price = prefill.suggestedPrice {
            startingPrice = String(format: "%.2f", price)
        }
        inspirationNote = prefill.note
    }

    func addImage(_ image: UIImage) {
        guard images.count < 4 else {
            errorMessage = "You can add up to 4 photos."
            return
        }
        images.append(image)
    }

    func useSampleImage() {
        let hue = CGFloat(images.count) * 0.17
        addImage(LocalImageStore.sampleImage(title: title.isEmpty ? category.title : title, hue: hue))
    }

    func removeImage(at index: Int) {
        guard images.indices.contains(index) else { return }
        images.remove(at: index)
    }

    func save(sellerId: String, sellerName: String) async -> Bool {
        errorMessage = nil
        successMessage = nil
        let input = AuctionFormInput(
            title: title,
            details: details,
            category: category.title,
            startingPrice: startingPrice,
            minimumIncrement: minimumIncrement,
            endAt: endAt,
            now: Date()
        )
        let validated: AuctionFormValues
        switch Validators.validatedAuction(input) {
        case .failure(let error):
            errorMessage = error.localizedDescription
            return false
        case .success(let values):
            validated = values
        }

        isSaving = true
        uploadProgress = 0
        defer { isSaving = false }
        let auctionId = UUID().uuidString
        var remoteURLs: [String] = []
        var localOnly = false

        if !images.isEmpty {
            if imageStorage.isConfigured {
                for (index, image) in images.enumerated() {
                    guard let data = LocalImageStore.jpegData(from: image) else {
                        errorMessage = AppError.invalidImage.localizedDescription
                        return false
                    }
                    let path = "auctions/\(sellerId)/\(auctionId)/\(UUID().uuidString).jpg"
                    do {
                        let url = try await imageStorage.upload(data: data, path: path) { [weak self] fraction in
                            let overall = (Double(index) + fraction) / Double(self?.images.count ?? 1)
                            self?.uploadProgress = overall
                        }
                        guard url.scheme == "https" else {
                            errorMessage = "The storage provider did not return a secure image URL. Nothing was saved as a photo link."
                            return false
                        }
                        remoteURLs.append(url.absoluteString)
                    } catch let error as AppError where error == .storageNotConfigured {
                        localOnly = true
                        break
                    } catch {
                        errorMessage = error.localizedDescription
                        return false
                    }
                }
            } else {
                localOnly = true
            }
            if localOnly {
                do {
                    _ = try LocalImageStore.saveAuctionImages(images, auctionId: auctionId)
                } catch {
                    errorMessage = error.localizedDescription
                    return false
                }
            }
        }

        let auction = Auction(
            id: auctionId,
            title: validated.title,
            details: validated.details,
            category: validated.category,
            startingPrice: validated.startingPrice,
            currentPrice: validated.startingPrice,
            minimumIncrement: validated.minimumIncrement,
            currency: AppConstants.currencyCode,
            imageURLs: remoteURLs,
            sellerId: sellerId,
            sellerName: sellerName,
            currentBidderId: nil,
            createdAt: nil,
            updatedAt: nil,
            endAt: validated.endAt,
            status: .active,
            bidCount: 0
        )
        do {
            try await auctionService.createAuction(auction)
            if localOnly {
                successMessage = "Auction listed. Photos stay on this device because cloud upload is not configured. No image URL was stored."
            } else if remoteURLs.isEmpty {
                successMessage = "Auction listed."
            } else {
                successMessage = "Auction listed and \(remoteURLs.count) photo\(remoteURLs.count == 1 ? "" : "s") uploaded."
            }
            clearForm()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    private func clearForm() {
        title = ""
        details = ""
        startingPrice = ""
        minimumIncrement = "1"
        endAt = Date().addingTimeInterval(86_400)
        images = []
        inspirationNote = nil
        uploadProgress = 0
    }
}
