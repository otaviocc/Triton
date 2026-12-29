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

    @Test(
        arguments: [
            (now.addingTimeInterval(-1), true),
            (now, true),
            (now.addingTimeInterval(1), false),
            (nil, false)
        ] as [(Date?, Bool)]
    )
    func `It should have expired only when the expiration date is now or in the past`(
        expire: Date?,
        expected: Bool
    ) {
        // Given
        let address = Self.makeAddress(expire: expire)

        // When
        let hasExpired = address.hasExpired(at: Self.now)

        // Then
        #expect(
            hasExpired == expected,
            "It should expire at the expiration date, and never without one"
        )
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
