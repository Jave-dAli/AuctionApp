//
//  Validators.swift
//  AuctionApp
//

import Foundation

struct AuctionFormInput: Equatable {
    var title: String
    var details: String
    var category: String
    var startingPrice: String
    var minimumIncrement: String
    var endAt: Date
    var now: Date
}

struct AuctionFormValues: Equatable {
    var title: String
    var details: String
    var category: String
    var startingPrice: Double
    var minimumIncrement: Double
    var endAt: Date
}

struct RegistrationInput: Equatable {
    var fullName: String
    var email: String
    var password: String
    var confirmPassword: String
}

enum Validators {
    static func emailError(_ email: String) -> String? {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return "Enter an email address."
        }
        let pattern = #"^[A-Z0-9a-z._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$"#
        if trimmed.range(of: pattern, options: .regularExpression) == nil {
            return "Enter a valid email address."
        }
        return nil
    }

    static func passwordError(_ password: String) -> String? {
        if password.isEmpty {
            return "Enter a password."
        }
        if password.count < AppConstants.minimumPasswordLength {
            return "Use at least \(AppConstants.minimumPasswordLength) characters."
        }
        return nil
    }

    static func registrationErrors(_ input: RegistrationInput) -> [String] {
        var errors: [String] = []
        let name = input.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.count < 2 {
            errors.append("Enter your full name.")
        }
        if let emailError = emailError(input.email) {
            errors.append(emailError)
        }
        if let passwordError = passwordError(input.password) {
            errors.append(passwordError)
        }
        if input.confirmPassword != input.password {
            errors.append("Passwords do not match.")
        }
        return errors
    }

    static func parsePrice(_ text: String) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return nil
        }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        if let number = formatter.number(from: trimmed) {
            return number.doubleValue
        }
        let normalized = trimmed.replacingOccurrences(of: ",", with: ".")
        return Double(normalized)
    }

    static func validatedAuction(_ input: AuctionFormInput) -> Result<AuctionFormValues, AppError> {
        var errors: [String] = []
        let title = input.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let details = input.details.trimmingCharacters(in: .whitespacesAndNewlines)
        let category = input.category.trimmingCharacters(in: .whitespacesAndNewlines)

        if title.count < 3 {
            errors.append("Enter a title of at least 3 characters.")
        }
        if title.count > 80 {
            errors.append("Keep the title under 80 characters.")
        }
        if details.count < 10 {
            errors.append("Enter a description of at least 10 characters.")
        }
        if category.isEmpty {
            errors.append("Choose a category.")
        }

        let price = parsePrice(input.startingPrice)
        if price == nil || price?.isFinite != true || (price ?? 0) <= 0 {
            errors.append("Enter a starting price greater than zero.")
        }
        let increment = parsePrice(input.minimumIncrement)
        if increment == nil || increment?.isFinite != true || (increment ?? 0) <= 0 {
            errors.append("Enter a minimum bid increment greater than zero.")
        }
        if input.endAt < input.now.addingTimeInterval(AppConstants.minimumAuctionLeadTime) {
            errors.append("The auction must end at least 1 hour from now.")
        }

        if !errors.isEmpty {
            return .failure(.validation(errors.joined(separator: "\n")))
        }

        guard let startingPrice = price, let minimumIncrement = increment else {
            return .failure(.validation("Check the price and increment."))
        }

        return .success(
            AuctionFormValues(
                title: title,
                details: details,
                category: category,
                startingPrice: Money.rounded(startingPrice),
                minimumIncrement: Money.rounded(minimumIncrement),
                endAt: input.endAt
            )
        )
    }
}

enum Money {
    static func cents(_ value: Double) -> Int {
        Int((value * 100).rounded())
    }

    static func rounded(_ value: Double) -> Double {
        Double(cents(value)) / 100
    }

    static func string(_ amount: Double, currencyCode: String = AppConstants.currencyCode) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        if let text = formatter.string(from: NSNumber(value: amount)) {
            return text
        }
        return "\(currencyCode) \(String(format: "%.2f", amount))"
    }
}
