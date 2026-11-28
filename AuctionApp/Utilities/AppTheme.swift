//
//  AppTheme.swift
//  AuctionApp
//

import SwiftUI

enum AppTheme {
    static let ink = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.95, green: 0.93, blue: 0.88, alpha: 1)
            : UIColor(red: 0.09, green: 0.13, blue: 0.18, alpha: 1)
    })
    static let accent = Color(red: 0.72, green: 0.54, blue: 0.24)
    static let accentInk = Color(red: 0.16, green: 0.11, blue: 0.04)
    static let background = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.07, green: 0.08, blue: 0.09, alpha: 1)
            : UIColor(red: 0.96, green: 0.95, blue: 0.92, alpha: 1)
    })
    static let card = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.14, green: 0.15, blue: 0.17, alpha: 1)
            : UIColor.white
    })
    static let line = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.12)
            : UIColor(red: 0.09, green: 0.13, blue: 0.18, alpha: 0.08)
    })
    static let danger = Color(red: 0.66, green: 0.22, blue: 0.18)
    static let success = Color(red: 0.16, green: 0.45, blue: 0.32)
    static let muted = Color.secondary
}

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(AppTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(AppTheme.line, lineWidth: 1)
            )
    }
}

extension View {
    func auctionCard() -> some View {
        modifier(CardStyle())
    }
}
