//
//  AppError.swift
//  AuctionApp
//

import Foundation

enum AppError: LocalizedError, Equatable {
    case message(String)
    case validation(String)
    case network(String)
    case decoding(String)
    case notAuthenticated
    case firebaseNotConfigured
    case storageNotConfigured
    case permissionDenied(String)
    case cameraUnavailable
    case invalidImage
    case bidRejected(String)

    var errorDescription: String? {
        switch self {
        case .message(let text), .validation(let text), .network(let text), .decoding(let text), .permissionDenied(let text), .bidRejected(let text):
            return text
        case .notAuthenticated:
            return "Sign in before doing that."
        case .firebaseNotConfigured:
            return "Firebase is not configured. Add GoogleService-Info.plist and restart the app."
        case .storageNotConfigured:
            return "The photo was saved on this device."
        case .cameraUnavailable:
            return "This device does not have a camera. Choose a photo from the library or use a sample photo."
        case .invalidImage:
            return "That image could not be prepared for saving."
        }
    }
}
