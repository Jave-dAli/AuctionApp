//
//  FirestoreAuctionService.swift
//  AuctionApp
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

final class FirestoreAuctionService {
    private let database: Firestore

    init(database: Firestore? = nil) {
        if let database {
            self.database = database
        } else {
            self.database = Firestore.firestore()
        }
    }

    func createAuction(_ auction: Auction) async throws {
        try requireUser(auction.sellerId)
        try await database.collection("auctions").document(auction.id).setData(Self.data(for: auction, isCreate: true))
    }

    func fetchAuction(id: String) async throws -> Auction? {
        try requireConfigured()
        let snapshot = try await database.collection("auctions").document(id).getDocument()
        guard snapshot.exists else { return nil }
        return Self.auction(from: snapshot)
    }

    func fetchActiveAuctions() async throws -> [Auction] {
        try requireConfigured()
        try await AuthenticationService().prepareFirestoreAccess()
        let snapshot = try await database.collection("auctions")
            .whereField("status", isEqualTo: AuctionStatus.active.rawValue)
            .getDocuments()
        return snapshot.documents.compactMap(Self.auction(from:))
    }

    func fetchAuctions(ids: [String]) async throws -> [Auction] {
        try requireConfigured()
        var auctions: [Auction] = []
        for id in ids {
            if let auction = try await fetchAuction(id: id) {
                auctions.append(auction)
            }
        }
        return auctions
    }

    func fetchSellerAuctions(sellerId: String) async throws -> [Auction] {
        try requireConfigured()
        let snapshot = try await database.collection("auctions")
            .whereField("sellerId", isEqualTo: sellerId)
            .getDocuments()
        return snapshot.documents.compactMap(Self.auction(from:))
    }

    func updateAuction(_ auction: Auction, editorId: String) async throws {
        try requireUser(editorId)
        guard auction.sellerId == editorId else {
            throw AppError.message("Only the seller can edit this auction.")
        }
        try await database.collection("auctions").document(auction.id).updateData([
            "title": auction.title,
            "description": auction.details,
            "category": auction.category,
            "minimumIncrement": auction.minimumIncrement,
            "endAt": Timestamp(date: auction.endAt),
            "imageURLs": auction.imageURLs,
            "status": auction.status.rawValue,
            "updatedAt": FieldValue.serverTimestamp()
        ])
    }

    func deleteAuction(id: String, sellerId: String) async throws {
        try requireUser(sellerId)
        let auctionRef = database.collection("auctions").document(id)
        let snapshot = try await auctionRef.getDocument()
        guard let auction = Self.auction(from: snapshot) else {
            throw AppError.message("That auction no longer exists.")
        }
        guard auction.sellerId == sellerId else {
            throw AppError.message("Only the seller can delete this auction.")
        }
        let bids = auctionRef.collection("bids")
        while true {
            let page = try await bids.limit(to: 400).getDocuments()
            if page.documents.isEmpty {
                break
            }
            let batch = database.batch()
            page.documents.forEach { batch.deleteDocument($0.reference) }
            try await batch.commit()
            if page.documents.count < 400 {
                break
            }
        }
        try await auctionRef.delete()
    }

    func markEndedIfNeeded(_ auction: Auction) async {
        guard FirebaseBootstrap.isConfigured else { return }
        guard auction.status == .active, auction.endAt <= Date() else { return }
        do {
            try await database.collection("auctions").document(auction.id).updateData([
                "status": AuctionStatus.ended.rawValue,
                "updatedAt": FieldValue.serverTimestamp()
            ])
        } catch {
            // The screen already shows the auction as ended from the local clock.
        }
    }

    func placeBid(auctionId: String, amount: Double, bidderId: String, bidderName: String) async throws {
        try requireUser(bidderId)
        let auctionRef = database.collection("auctions").document(auctionId)
        let bidRef = auctionRef.collection("bids").document()
        let userRef = database.collection("users").document(bidderId)

        do {
            _ = try await database.runTransaction { transaction, errorPointer -> Any? in
                let snapshot: DocumentSnapshot
                do {
                    snapshot = try transaction.getDocument(auctionRef)
                } catch let error as NSError {
                    errorPointer?.pointee = error
                    return nil
                }
                guard let auction = Self.auction(from: snapshot) else {
                    errorPointer?.pointee = Self.nsError("This auction could not be found.")
                    return nil
                }
                let decision = BiddingRules.evaluate(
                    amount: amount,
                    bidderId: bidderId,
                    auction: auction,
                    now: Date()
                )
                guard decision.isAllowed else {
                    errorPointer?.pointee = Self.nsError(decision.message)
                    return nil
                }
                let rounded = Money.rounded(amount)
                transaction.updateData([
                    "currentPrice": rounded,
                    "currentBidderId": bidderId,
                    "bidCount": FieldValue.increment(Int64(1)),
                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: auctionRef)
                transaction.setData([
                    "bidId": bidRef.documentID,
                    "auctionId": auctionId,
                    "bidderId": bidderId,
                    "bidderName": bidderName,
                    "amount": rounded,
                    "createdAt": FieldValue.serverTimestamp()
                ], forDocument: bidRef)
                transaction.setData([
                    "bidAuctionIds": FieldValue.arrayUnion([auctionId]),
                    "updatedAt": FieldValue.serverTimestamp()
                ], forDocument: userRef, merge: true)
                return nil
            }
        } catch let error as AppError {
            throw error
        } catch {
            let text = error.localizedDescription
            throw AppError.bidRejected(text.isEmpty ? "The bid was rejected." : text)
        }
    }

    func listenActiveAuctions(_ onChange: @escaping (Result<[Auction], Error>) -> Void) -> CancelToken {
        listen(
            query: database.collection("auctions").whereField("status", isEqualTo: AuctionStatus.active.rawValue),
            onChange: onChange
        )
    }

    func listenSellerAuctions(sellerId: String, onChange: @escaping (Result<[Auction], Error>) -> Void) -> CancelToken {
        listen(
            query: database.collection("auctions").whereField("sellerId", isEqualTo: sellerId),
            onChange: onChange
        )
    }

    func listenAuction(id: String, onChange: @escaping (Result<Auction?, Error>) -> Void) -> CancelToken {
        guard FirebaseBootstrap.isConfigured else {
            onChange(.failure(AppError.firebaseNotConfigured))
            return ClosureToken {}
        }
        let registration = database.collection("auctions").document(id).addSnapshotListener { snapshot, error in
            if let error {
                DispatchQueue.main.async { onChange(.failure(error)) }
                return
            }
            guard let snapshot, snapshot.exists else {
                DispatchQueue.main.async { onChange(.success(nil)) }
                return
            }
            DispatchQueue.main.async { onChange(.success(Self.auction(from: snapshot))) }
        }
        return ClosureToken { registration.remove() }
    }

    func listenBids(auctionId: String, onChange: @escaping (Result<[Bid], Error>) -> Void) -> CancelToken {
        guard FirebaseBootstrap.isConfigured else {
            onChange(.failure(AppError.firebaseNotConfigured))
            return ClosureToken {}
        }
        let registration = database.collection("auctions").document(auctionId)
            .collection("bids")
            .addSnapshotListener { snapshot, error in
                if let error {
                    DispatchQueue.main.async { onChange(.failure(error)) }
                    return
                }
                let bids = (snapshot?.documents ?? []).compactMap(Self.bid(from:)).sorted { lhs, rhs in
                    (lhs.createdAt ?? .distantPast) > (rhs.createdAt ?? .distantPast)
                }
                DispatchQueue.main.async { onChange(.success(bids)) }
            }
        return ClosureToken { registration.remove() }
    }

    private func listen(query: Query, onChange: @escaping (Result<[Auction], Error>) -> Void) -> CancelToken {
        guard FirebaseBootstrap.isConfigured else {
            onChange(.failure(AppError.firebaseNotConfigured))
            return ClosureToken {}
        }
        let token = ClosureToken()
        Task {
            do {
                try await AuthenticationService().prepareFirestoreAccess()
            } catch {
                DispatchQueue.main.async { onChange(.failure(Self.surface(error))) }
                return
            }
            guard !token.isCancelled else { return }
            let registration = query.addSnapshotListener { snapshot, error in
                if let error {
                    DispatchQueue.main.async { onChange(.failure(Self.surface(error))) }
                    return
                }
                let auctions = (snapshot?.documents ?? []).compactMap(Self.auction(from:))
                DispatchQueue.main.async { onChange(.success(auctions)) }
            }
            token.bind { registration.remove() }
        }
        return token
    }

    private static func surface(_ error: Error) -> Error {
        let nsError = error as NSError
        let permissionDenied = FirestoreErrorCode.permissionDenied.rawValue
        if nsError.domain == FirestoreErrorDomain && nsError.code == permissionDenied {
            return AppError.permissionDenied("Firestore refused this request. Publish Firebase/firestore.rules in the Firebase console for auction-app-93548, then pull to refresh.")
        }
        return error
    }

    private func requireConfigured() throws {
        if !FirebaseBootstrap.isConfigured {
            throw AppError.firebaseNotConfigured
        }
    }

    private func requireUser(_ userId: String) throws {
        try requireConfigured()
        guard Auth.auth().currentUser?.uid == userId else {
            throw AppError.notAuthenticated
        }
    }

    private static func nsError(_ message: String) -> NSError {
        NSError(domain: "AuctionApp.Bidding", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }

    private static func data(for auction: Auction, isCreate: Bool) -> [String: Any] {
        var data: [String: Any] = [
            "auctionId": auction.id,
            "title": auction.title,
            "description": auction.details,
            "category": auction.category,
            "startingPrice": auction.startingPrice,
            "currentPrice": auction.currentPrice,
            "minimumIncrement": auction.minimumIncrement,
            "currency": auction.currency,
            "imageURLs": auction.imageURLs,
            "sellerId": auction.sellerId,
            "sellerName": auction.sellerName,
            "currentBidderId": auction.currentBidderId ?? NSNull(),
            "endAt": Timestamp(date: auction.endAt),
            "status": auction.status.rawValue,
            "bidCount": auction.bidCount,
            "updatedAt": FieldValue.serverTimestamp()
        ]
        if isCreate {
            data["createdAt"] = FieldValue.serverTimestamp()
        }
        return data
    }

    static func auction(from snapshot: DocumentSnapshot) -> Auction? {
        guard let data = snapshot.data() else { return nil }
        guard let title = data["title"] as? String,
              let sellerId = data["sellerId"] as? String,
              let endAt = FirestoreValues.date(data["endAt"]),
              let startingPrice = FirestoreValues.double(data["startingPrice"]),
              let currentPrice = FirestoreValues.double(data["currentPrice"]) else {
            return nil
        }
        let bidder = data["currentBidderId"] as? String
        let status = AuctionStatus(rawValue: data["status"] as? String ?? "") ?? .active
        return Auction(
            id: (data["auctionId"] as? String) ?? snapshot.documentID,
            title: title,
            details: data["description"] as? String ?? "",
            category: data["category"] as? String ?? AuctionCategory.other.title,
            startingPrice: startingPrice,
            currentPrice: currentPrice,
            minimumIncrement: FirestoreValues.double(data["minimumIncrement"]) ?? 1,
            currency: data["currency"] as? String ?? AppConstants.currencyCode,
            imageURLs: data["imageURLs"] as? [String] ?? [],
            sellerId: sellerId,
            sellerName: data["sellerName"] as? String ?? "Seller",
            currentBidderId: bidder?.isEmpty == true ? nil : bidder,
            createdAt: FirestoreValues.date(data["createdAt"]),
            updatedAt: FirestoreValues.date(data["updatedAt"]),
            endAt: endAt,
            status: status,
            bidCount: FirestoreValues.int(data["bidCount"])
        )
    }

    static func bid(from snapshot: DocumentSnapshot) -> Bid? {
        guard let data = snapshot.data(),
              let bidderId = data["bidderId"] as? String,
              let amount = FirestoreValues.double(data["amount"]) else {
            return nil
        }
        return Bid(
            id: (data["bidId"] as? String) ?? snapshot.documentID,
            auctionId: data["auctionId"] as? String ?? "",
            bidderId: bidderId,
            bidderName: data["bidderName"] as? String ?? "Bidder",
            amount: amount,
            createdAt: FirestoreValues.date(data["createdAt"])
        )
    }
}
