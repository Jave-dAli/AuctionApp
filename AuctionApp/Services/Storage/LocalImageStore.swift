//
//  LocalImageStore.swift
//  AuctionApp
//

import UIKit

enum LocalImageStore {
    static func jpegData(from image: UIImage) -> Data? {
        let longest = max(image.size.width, image.size.height)
        let scale = longest > AppConstants.maxImageDimension && longest > 0
            ? AppConstants.maxImageDimension / longest
            : 1
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let rendered = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        var quality = AppConstants.imageJPEGQuality
        var data = rendered.jpegData(compressionQuality: quality)
        while let current = data, current.count > AppConstants.maxImageBytes, quality > 0.4 {
            quality -= 0.1
            data = rendered.jpegData(compressionQuality: quality)
        }
        return data
    }

    static func saveProfileImage(_ image: UIImage, userId: String) throws -> URL {
        guard let data = jpegData(from: image) else { throw AppError.invalidImage }
        let url = try directory(named: "ProfileImages").appendingPathComponent("\(userId).jpg")
        try data.write(to: url, options: .atomic)
        return url
    }

    static func profileImageURL(userId: String) -> URL? {
        let url = supportDirectory()?
            .appendingPathComponent("ProfileImages", isDirectory: true)
            .appendingPathComponent("\(userId).jpg")
        guard let url, FileManager.default.fileExists(atPath: url.path) else { return nil }
        return url
    }

    static func saveAuctionImages(_ images: [UIImage], auctionId: String) throws -> [URL] {
        let folder = try directory(named: "AuctionImages").appendingPathComponent(auctionId, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if let existing = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) {
            for file in existing where file.pathExtension == "jpg" {
                try? FileManager.default.removeItem(at: file)
            }
        }
        var urls: [URL] = []
        for (index, image) in images.enumerated() {
            guard let data = jpegData(from: image) else { throw AppError.invalidImage }
            let url = folder.appendingPathComponent("\(index).jpg")
            try data.write(to: url, options: .atomic)
            urls.append(url)
        }
        return urls
    }

    static func auctionImageURLs(auctionId: String) -> [URL] {
        guard let folder = supportDirectory()?.appendingPathComponent("AuctionImages/\(auctionId)", isDirectory: true),
              let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else {
            return []
        }
        return files.filter { $0.pathExtension == "jpg" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    static func sampleImage(title: String, hue: CGFloat) -> UIImage {
        let size = CGSize(width: 1200, height: 900)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            UIColor(hue: hue, saturation: 0.35, brightness: 0.35, alpha: 1).setFill()
            UIBezierPath(rect: CGRect(origin: .zero, size: size)).fill()
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            let text = "Sample photo\n\(title)" as NSString
            text.draw(
                in: CGRect(x: 60, y: 360, width: 1080, height: 220),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 58, weight: .semibold),
                    .foregroundColor: UIColor.white,
                    .paragraphStyle: paragraph
                ]
            )
        }
    }

    private static func directory(named name: String) throws -> URL {
        guard let base = supportDirectory() else { throw AppError.invalidImage }
        let url = base.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private static func supportDirectory() -> URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
    }
}
