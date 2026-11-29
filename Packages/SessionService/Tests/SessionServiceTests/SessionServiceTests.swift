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

import Archiver
import Foundation
import SessionServiceInterface
import Testing
@testable import SessionService

struct SessionServiceTests {

    // MARK: - Properties

    private let fileManager = InMemoryFileManager()

    private let account = CurrentAccount(
        name: "Alice",
        email: "alice@example.com",
        creation: Date(timeIntervalSince1970: 0),
        addresses: [
            .init(address: "alice", creation: Date(timeIntervalSince1970: 0), expire: nil),
            .init(address: "wonderland", creation: Date(timeIntervalSince1970: 0), expire: nil)
        ]
    )

    // MARK: - Tests

    @Test
    func `It should start without a session when nothing is archived`() throws {
        // When
        let service = try makeService()

        // Then
        #expect(
            service.accountSnapshot == .notSynchronized,
            "It should not have an account"
        )
        #expect(
            service.addressSnapshot == .notSet,
            "It should not have an address"
        )
    }

    @Test
    func `It should have the archived session as soon as it is created`() async throws {
        // Given
        let previousService = try makeService()
        await previousService.setCurrentAccount(account)
        await previousService.setSelectedAddress("wonderland")

        // When
        let service = try makeService()

        // Then
        #expect(
            service.sessionSnapshot == .session(account: account, selectedAddress: "wonderland"),
            "It should not wait for the archive to load"
        )
    }

    @Test
    func `It should select and archive the first address of a new account`() async throws {
        // Given
        let service = try makeService()

        // When
        await service.setCurrentAccount(account)

        // Then
        #expect(
            service.accountSnapshot == .account(current: account),
            "It should store the account"
        )
        #expect(
            service.addressSnapshot == .address(current: "alice"),
            "It should select the first address"
        )
        #expect(
            try makeService().addressSnapshot == .address(current: "alice"),
            "It should keep the selected address across launches"
        )
    }

    @Test
    func `It should have no session after it is cleared`() async throws {
        // Given
        let service = try makeService()
        await service.setCurrentAccount(account)

        // When
        await service.clearSession()

        // Then
        #expect(
            service.sessionSnapshot == .notAvailable,
            "It should clear the account and the address"
        )
        #expect(
            try makeService().sessionSnapshot == .notAvailable,
            "It should clear the archive"
        )
    }

    // MARK: - Private

    private func makeService() throws -> SessionService {
        try SessionService(
            accountArchiver: Archiver(fileManager: fileManager),
            addressArchiver: Archiver(fileManager: fileManager)
        )
    }
}
