//
//  CloudinaryImageStorageService.swift
//  AuctionApp
//

import Foundation

final class CloudinaryImageStorageService: ImageStorageService {
    let cloudName: String
    let uploadPreset: String

    init(cloudName: String, uploadPreset: String) {
        self.cloudName = cloudName
        self.uploadPreset = uploadPreset
    }

    var providerName: String { "Cloudinary" }
    var isConfigured: Bool { !cloudName.isEmpty && !uploadPreset.isEmpty }
    var statusMessage: String { "Images upload with the Cloudinary unsigned preset \(uploadPreset)." }

    func upload(data: Data, path: String, onProgress: @escaping (Double) -> Void) async throws -> URL {
        guard isConfigured else { throw AppError.storageNotConfigured }
        guard data.count <= AppConstants.maxImageBytes else { throw AppError.invalidImage }
        guard let url = URL(string: "https://api.cloudinary.com/v1_1/\(cloudName)/image/upload") else {
            throw AppError.message("The Cloudinary upload address is invalid.")
        }
        let boundary = "Boundary-\(UUID().uuidString)"
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        let body = multipart(boundary: boundary, fileName: fileName(from: path), data: data)
        let delegate = UploadProgressDelegate { fraction in
            DispatchQueue.main.async { onProgress(fraction) }
        }
        let session = URLSession(configuration: .default, delegate: delegate, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        do {
            let (responseData, response) = try await session.upload(for: request, from: body)
            guard let http = response as? HTTPURLResponse else {
                throw AppError.message("Cloudinary returned an unexpected response.")
            }
            let decoded = try? JSONDecoder().decode(CloudinaryUploadResponse.self, from: responseData)
            guard (200...299).contains(http.statusCode) else {
                let detail = decoded?.error?.message ?? "Cloudinary upload failed (HTTP \(http.statusCode))."
                throw AppError.message(detail)
            }
            let link = decoded?.secureURL ?? decoded?.url
            guard let link, let remote = URL(string: link), remote.scheme == "https" else {
                throw AppError.message("Cloudinary did not return a secure image URL.")
            }
            onProgress(1)
            return remote
        } catch let error as AppError {
            throw error
        } catch let error as URLError {
            throw AppError.network(error.localizedDescription)
        } catch {
            throw AppError.message(error.localizedDescription)
        }
    }

    func delete(remoteURL: URL) async throws {
        throw AppError.message("Cloudinary unsigned uploads cannot be deleted from the app. Deleting them requires an API secret, and this app does not store one.")
    }

    private func fileName(from path: String) -> String {
        let last = path.split(separator: "/").last.map(String.init) ?? "image.jpg"
        return last.hasSuffix(".jpg") ? last : "\(last).jpg"
    }

    private func multipart(boundary: String, fileName: String, data: Data) -> Data {
        var body = Data()
        func append(_ string: String) {
            if let data = string.data(using: .utf8) {
                body.append(data)
            }
        }
        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"upload_preset\"\r\n\r\n")
        append("\(uploadPreset)\r\n")
        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n")
        append("Content-Type: image/jpeg\r\n\r\n")
        body.append(data)
        append("\r\n--\(boundary)--\r\n")
        return body
    }
}

private struct CloudinaryUploadResponse: Decodable {
    let secureURL: String?
    let url: String?
    let error: CloudinaryErrorBody?

    enum CodingKeys: String, CodingKey {
        case secureURL = "secure_url"
        case url
        case error
    }
}

private struct CloudinaryErrorBody: Decodable {
    let message: String?
}

private final class UploadProgressDelegate: NSObject, URLSessionTaskDelegate {
    private let onProgress: (Double) -> Void

    init(onProgress: @escaping (Double) -> Void) {
        self.onProgress = onProgress
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didSendBodyData bytesSent: Int64,
        totalBytesSent: Int64,
        totalBytesExpectedToSend: Int64
    ) {
        guard totalBytesExpectedToSend > 0 else { return }
        onProgress(Double(totalBytesSent) / Double(totalBytesExpectedToSend))
    }
}
