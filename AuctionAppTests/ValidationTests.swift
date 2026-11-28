//
//  ValidationTests.swift
//  AuctionAppTests
//

import XCTest
@testable import AuctionApp

final class ValidationTests: XCTestCase {
    func testValidEmail() {
        XCTAssertNil(Validators.emailError("student@university.edu"))
    }

    func testEmptyEmail() {
        XCTAssertEqual(Validators.emailError("  "), "Enter an email address.")
    }

    func testMalformedEmail() {
        XCTAssertEqual(Validators.emailError("not-an-email"), "Enter a valid email address.")
    }

    func testShortPassword() {
        XCTAssertEqual(Validators.passwordError("12345"), "Use at least 6 characters.")
    }

    func testEmptyPassword() {
        XCTAssertEqual(Validators.passwordError(""), "Enter a password.")
    }

    func testValidPassword() {
        XCTAssertNil(Validators.passwordError("secret1"))
    }

    func testRegistrationRejectsEmptyForm() {
        let errors = Validators.registrationErrors(
            RegistrationInput(fullName: "", email: "", password: "", confirmPassword: "")
        )
        XCTAssertTrue(errors.contains("Enter your full name."))
        XCTAssertTrue(errors.contains("Enter an email address."))
        XCTAssertTrue(errors.contains("Enter a password."))
    }

    func testRegistrationRejectsMismatchedPasswords() {
        let errors = Validators.registrationErrors(
            RegistrationInput(fullName: "Ada Lovelace", email: "ada@example.com", password: "secret1", confirmPassword: "secret2")
        )
        XCTAssertEqual(errors, ["Passwords do not match."])
    }

    func testRegistrationAcceptsValidInput() {
        let errors = Validators.registrationErrors(
            RegistrationInput(fullName: "Ada Lovelace", email: "ada@example.com", password: "secret1", confirmPassword: "secret1")
        )
        XCTAssertTrue(errors.isEmpty)
    }
}
