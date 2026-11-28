//
//  UserProfile.swift
//  AuctionApp
//

import Foundation

struct UserProfile: Identifiable, Equatable {
    var id: String
    var fullName: String
    var email: String
    var profileImageURL: String?
    var createdAt: Date?
    var updatedAt: Date?
    var bidAuctionIds: [String]

    var firstName: String {
        fullName.split(separator: " ").first.map(String.init) ?? fullName
    }
}
