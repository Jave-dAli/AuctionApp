//
//  AuthenticationFlowView.swift
//  AuctionApp
//

import SwiftUI

struct AuthenticationFlowView: View {
    @EnvironmentObject private var environment: AppEnvironment
    @StateObject private var viewModel: AuthenticationViewModel
    @State private var mode: AuthMode = .login

    init(environment: AppEnvironment) {
        _viewModel = StateObject(
            wrappedValue: AuthenticationViewModel(
                authService: environment.authService,
                userService: environment.userService,
                environment: environment
            )
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("AuctionApp")
                            .font(.system(.largeTitle, design: .serif).weight(.semibold))
                            .foregroundColor(AppTheme.ink)
                        Text("Buy and sell through timed auctions.")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.muted)
                    }
                    Picker("Account", selection: $mode) {
                        Text("Sign in").tag(AuthMode.login)
                        Text("Register").tag(AuthMode.register)
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel("Account action")

                    if mode == .register {
                        field("Full name", text: $viewModel.fullName, identifier: "register.name")
                    }
                    field(mode == .login ? "Email" : "Email", text: $viewModel.email, identifier: mode == .login ? "login.email" : "register.email")
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                    secureField("Password", text: $viewModel.password, identifier: mode == .login ? "login.password" : "register.password")
                    if mode == .register {
                        secureField("Confirm password", text: $viewModel.confirmPassword, identifier: "register.confirm")
                    }
                    if let error = viewModel.errorMessage {
                        NoticeBanner(text: error, isError: true)
                    }
                    if let success = viewModel.successMessage {
                        NoticeBanner(text: success)
                    }
                    PrimaryButton(
                        title: mode == .login ? "Sign in" : "Create account",
                        isLoading: viewModel.isBusy
                    ) {
                        Task {
                            if mode == .login {
                                await viewModel.login()
                            } else {
                                await viewModel.register()
                            }
                        }
                    }
                    .accessibilityIdentifier(mode == .login ? "login.submit" : "register.submit")

                    if mode == .login {
                        NavigationLink("Forgot password?") {
                            ForgotPasswordView(viewModel: viewModel)
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppTheme.ink)
                        .frame(minHeight: 44)
                    }
                }
                .padding(24)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationBarHidden(true)
        }
    }

    private func field(_ title: String, text: Binding<String>, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(AppTheme.muted)
            TextField(title, text: text)
                .textFieldStyle(.plain)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(AppTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.line, lineWidth: 1))
                .accessibilityIdentifier(identifier)
        }
    }

    private func secureField(_ title: String, text: Binding<String>, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(AppTheme.muted)
            SecureField(title, text: text)
                .textFieldStyle(.plain)
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(AppTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.line, lineWidth: 1))
                .accessibilityIdentifier(identifier)
        }
    }
}

enum AuthMode {
    case login
    case register
}

struct ForgotPasswordView: View {
    @ObservedObject var viewModel: AuthenticationViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("We will email a password reset link to the address below.")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.muted)
                TextField("Email", text: $viewModel.email)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 48)
                    .background(AppTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityIdentifier("reset.email")
                if let error = viewModel.errorMessage {
                    NoticeBanner(text: error, isError: true)
                }
                if let success = viewModel.successMessage {
                    NoticeBanner(text: success)
                }
                PrimaryButton(title: "Send reset email", isLoading: viewModel.isBusy) {
                    Task { await viewModel.sendReset() }
                }
            }
            .padding(24)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Reset password")
        .navigationBarTitleDisplayMode(.inline)
    }
}
