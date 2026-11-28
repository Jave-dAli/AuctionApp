//
//  LoadingView.swift
//  AuctionApp
//

import SwiftUI

struct LoadingView: View {
    var message: String

    var body: some View {
        VStack(spacing: 14) {
            ProgressView()
                .progressViewStyle(.circular)
                .scaleEffect(1.1)
            Text(message)
                .font(.subheadline)
                .foregroundColor(AppTheme.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 180)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(message)
    }
}

struct EmptyStateView: View {
    let title: String
    let message: String
    var symbol = "tray"

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 32))
                .foregroundColor(AppTheme.accent)
            Text(title)
                .font(.headline)
                .foregroundColor(AppTheme.ink)
            Text(message)
                .font(.subheadline)
                .foregroundColor(AppTheme.muted)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct ErrorStateView: View {
    let message: String
    var retryTitle = "Try again"
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 28))
                .foregroundColor(AppTheme.danger)
            Text(message)
                .font(.subheadline)
                .foregroundColor(AppTheme.ink)
                .multilineTextAlignment(.center)
            Button(retryTitle, action: retry)
                .font(.headline)
                .frame(minHeight: 44)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
    }
}

struct NoticeBanner: View {
    let text: String
    var isError = false

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundColor(AppTheme.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background((isError ? AppTheme.danger : AppTheme.accent).opacity(0.16))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .accessibilityLabel(text)
    }
}
