//
//  MainTabView.swift
//  AuctionApp
//

import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var environment: AppEnvironment

    var body: some View {
        TabView(selection: $environment.selectedTab) {
            HomeView(service: environment.auctionService)
                .tabItem { Label("Home", systemImage: "house.fill") }
                .tag(AppTab.home)
                .accessibilityIdentifier("tab.home")
            ExploreView(service: environment.productService)
                .tabItem { Label("Explore", systemImage: "square.grid.2x2") }
                .tag(AppTab.explore)
                .accessibilityIdentifier("tab.explore")
            CreateAuctionView(auctionService: environment.auctionService, imageStorage: environment.imageStorage)
                .tabItem { Label("Sell", systemImage: "plus.circle.fill") }
                .tag(AppTab.sell)
                .accessibilityIdentifier("tab.sell")
            MyAuctionsView(auctionService: environment.auctionService)
                .tabItem { Label("My Auctions", systemImage: "list.bullet.rectangle") }
                .tag(AppTab.myAuctions)
                .accessibilityIdentifier("tab.myAuctions")
            ProfileView(userService: environment.userService, imageStorage: environment.imageStorage)
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
                .tag(AppTab.profile)
                .accessibilityIdentifier("tab.profile")
        }
        .tint(AppTheme.accent)
    }
}

struct RootView: View {
    @EnvironmentObject private var environment: AppEnvironment

    var body: some View {
        Group {
            if !environment.isAuthResolved {
                LoadingView(message: "Checking your session…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AppTheme.background.ignoresSafeArea())
            } else if !environment.firebaseConfigured {
                DemoModeView()
            } else if environment.userID == nil {
                AuthenticationFlowView(authService: environment.authService, userService: environment.userService)
            } else {
                MainTabView()
            }
        }
        .task { environment.start() }
    }
}

struct DemoModeView: View {
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("AuctionApp")
                    .font(.system(.largeTitle, design: .serif))
                    .foregroundColor(AppTheme.ink)
                NoticeBanner(text: "Firebase is not configured, so sign-in, auctions, and bids are unavailable. Catalog browsing still works and does not pretend to be a live auction.")
                    .accessibilityIdentifier("demo.banner")
                NavigationLink("Browse the product catalog") {
                    ExploreView(service: ProductAPIService())
                }
                .font(.headline)
                .frame(minHeight: 48)
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(AppTheme.background.ignoresSafeArea())
        }
    }
}
