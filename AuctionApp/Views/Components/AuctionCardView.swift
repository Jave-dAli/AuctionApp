//
//  RemoteImageView.swift
//  AuctionApp
//

import SwiftUI

struct RemoteImageView: View {
    let urlString: String?
    var height: CGFloat = 180

    var body: some View {
        Group {
            if let urlString, let url = URL(string: urlString), url.isFileURL,
               let data = try? Data(contentsOf: url), let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else if let urlString, let url = URL(string: urlString), url.scheme == "https" || url.scheme == "http" {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        ZStack {
                            AppTheme.line.opacity(0.4)
                            ProgressView()
                        }
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        placeholder
                    @unknown default:
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipped()
        .accessibilityHidden(true)
    }

    private var placeholder: some View {
        ZStack {
            AppTheme.ink.opacity(0.08)
            Image(systemName: "photo")
                .font(.title2)
                .foregroundColor(AppTheme.muted)
        }
    }
}

struct AuctionCardView: View {
    let auction: Auction

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RemoteImageView(urlString: displayImage, height: 150)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(auction.category)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(AppTheme.muted)
                    Spacer()
                    StatusBadge(status: auction.effectiveStatus(at: Date()))
                }
                Text(auction.title)
                    .font(.headline)
                    .foregroundColor(AppTheme.ink)
                    .lineLimit(2)
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(auction.hasBids ? "Current bid" : "Starting bid")
                            .font(.caption)
                            .foregroundColor(AppTheme.muted)
                        Text(Money.string(auction.currentPrice, currencyCode: auction.currency))
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(AppTheme.ink)
                    }
                    Spacer()
                    TimelineView(.periodic(from: Date(), by: 1)) { context in
                        Label(DateFormatterUtility.remaining(until: auction.endAt, now: context.date), systemImage: "clock")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(AppTheme.accent)
                    }
                }
            }
            .padding(12)
        }
        .auctionCard()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(auction.title), \(Money.string(auction.currentPrice, currencyCode: auction.currency))")
    }

    private var displayImage: String? {
        if let remote = auction.imageURLs.first {
            return remote
        }
        return LocalImageStore.auctionImageURLs(auctionId: auction.id).first?.absoluteString
    }
}

struct ProductCardView: View {
    let product: Product

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RemoteImageView(urlString: product.thumbnail ?? product.displayImages.first, height: 120)
            VStack(alignment: .leading, spacing: 6) {
                Text(product.category)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(AppTheme.muted)
                    .lineLimit(1)
                Text(product.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppTheme.ink)
                    .lineLimit(2)
                    .frame(minHeight: 40, alignment: .topLeading)
                Text(Money.string(product.price))
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(AppTheme.ink)
            }
            .padding(10)
        }
        .auctionCard()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(product.title), catalog price \(Money.string(product.price))")
    }
}

struct BidHistoryRow: View {
    let bid: Bid
    let currency: String
    var isHighest: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: isHighest ? "crown.fill" : "person.circle")
                .foregroundColor(isHighest ? AppTheme.accent : AppTheme.muted)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(bid.bidderName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppTheme.ink)
                Text(bid.createdAt.map { DateFormatterUtility.relative($0) } ?? "Just now")
                    .font(.caption)
                    .foregroundColor(AppTheme.muted)
            }
            Spacer()
            Text(Money.string(bid.amount, currencyCode: currency))
                .font(.subheadline.weight(.bold))
                .foregroundColor(AppTheme.ink)
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }
}
