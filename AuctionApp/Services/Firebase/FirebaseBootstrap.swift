//
//  FirebaseBootstrap.swift
//  AuctionApp
//

import Foundation
import FirebaseCore

enum FirebaseBootstrap {
    private(set) static var isConfigured = false

    static func configureIfPossible() {
        if isConfigured || FirebaseApp.app() != nil {
            isConfigured = FirebaseApp.app() != nil
            return
        }
        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else {
            return
        }
        FirebaseApp.configure()
        isConfigured = true
    }
}
