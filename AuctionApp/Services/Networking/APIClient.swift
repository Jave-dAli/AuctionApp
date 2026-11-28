//
//  APIClient.swift
//  AuctionApp
//

import Foundation

struct APIClient {
    var session: URLSession
    var timeout: TimeInterval

    init(session: URLSession = .shared, timeout: TimeInterval = 20) {
        self.session = session
        self.timeout = timeout
    }

    func get(url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = timeout
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw AppError.network("The server returned an unexpected response.")
            }
            guard (200...299).contains(http.statusCode) else {
                throw AppError.network("The product catalog request failed (HTTP \(http.statusCode)).")
            }
            return data
        } catch let error as AppError {
            throw error
        } catch let error as URLError {
            throw Self.map(error)
        } catch {
            throw AppError.network(error.localizedDescription)
        }
    }

    private static func map(_ error: URLError) -> AppError {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
            return .network("No internet connection. Check your network and try again.")
        case .timedOut:
            return .network("The product request timed out. Try again.")
        case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
            return .network("The product catalog could not be reached.")
        default:
            return .network(error.localizedDescription)
        }
    }
}
