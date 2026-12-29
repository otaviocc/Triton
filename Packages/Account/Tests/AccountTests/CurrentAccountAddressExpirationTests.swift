// MIT License
//
// Copyright (c) 2026 Otávio Cordeiro
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

// swiftlint:disable identifier_name

import Foundation
import SessionServiceInterface
import Testing
@testable import Account

struct CurrentAccountAddressExpirationTests {

    // MARK: - Properties

    private static let now = Date(timeIntervalSince1970: 1_796_212_800)

    // MARK: - Tests

    @Test
    func `It should have expired when the expiration date is in the past`() {
        // Given
        let address = Self.makeAddress(expire: Self.now.addingTimeInterval(-1))

        // When
        let hasExpired = address.hasExpired(at: Self.now)

        // Then
        #expect(hasExpired, "It should count a past date as expired")
    }

    @Test
    func `It should have expired when the expiration date is exactly now`() {
        // Given
        let address = Self.makeAddress(expire: Self.now)

        // When
        let hasExpired = address.hasExpired(at: Self.now)

        // Then
        #expect(hasExpired, "It should count the exact moment as expired")
    }

    @Test
    func `It should not have expired when the expiration date is in the future`() {
        // Given
        let address = Self.makeAddress(expire: Self.now.addingTimeInterval(1))

        // When
        let hasExpired = address.hasExpired(at: Self.now)

        // Then
        #expect(!hasExpired, "It should not count a future date as expired")
    }

    @Test
    func `It should not have expired when there is no expiration date`() {
        // Given
        let address = Self.makeAddress(expire: nil)

        // When
        let hasExpired = address.hasExpired(at: Self.now)

        // Then
        #expect(!hasExpired, "It should never expire a lifetime address")
    }

    // MARK: - Private

    private static func makeAddress(expire: Date?) -> CurrentAccount.Address {
        .init(
            address: "otaviocc",
            creation: .distantPast,
            expire: expire
        )
    }
}

// swiftlint:enable identifier_name
