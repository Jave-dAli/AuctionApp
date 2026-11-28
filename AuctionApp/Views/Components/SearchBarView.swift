//
//  SearchBarView.swift
//  AuctionApp
//

import SwiftUI

struct SearchBarView: View {
    @Binding var text: String
    var prompt: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(AppTheme.muted)
            TextField(prompt, text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .accessibilityLabel(prompt)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(AppTheme.muted)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 48)
        .background(AppTheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppTheme.line, lineWidth: 1)
        )
    }
}

struct CategoryChipView: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(isSelected ? AppTheme.accentInk : AppTheme.ink)
                .padding(.horizontal, 14)
                .frame(minHeight: 36)
                .background(isSelected ? AppTheme.accent : AppTheme.card)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(AppTheme.line, lineWidth: isSelected ? 0 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityLabel(title)
    }
}

struct StatusBadge: View {
    let status: AuctionStatus

    var body: some View {
        Text(status.title)
            .font(.caption.weight(.bold))
            .foregroundColor(status == .active ? AppTheme.success : AppTheme.ink)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background((status == .active ? AppTheme.success : AppTheme.accent).opacity(0.16))
            .clipShape(Capsule())
            .accessibilityLabel("Status \(status.title)")
    }
}
