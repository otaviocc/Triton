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

import AccountUpdatePersistenceService
import Foundation
import SessionServiceInterface
import Testing

struct AccountUpdatePersistenceServiceTests {

    @Test
    func `It should store the account in the session with every field`() async throws {
        // Given
        let sessionService = SessionServiceProtocolMock()
        let persistenceService = makePersistenceService(sessionService: sessionService)

        // When
        try await persistenceService.storeAccount(
            AccountUpdatePersistenceService.Account(
                name: "Alice Example",
                email: "alice@example.com",
                creation: Date(timeIntervalSince1970: 1_600_000_000),
                addresses: [
                    AccountUpdatePersistenceService.Account.Address(
                        address: "alice",
                        creation: Date(timeIntervalSince1970: 1_610_000_000),
                        expire: Date(timeIntervalSince1970: 1_710_000_000)
                    ),
                    AccountUpdatePersistenceService.Account.Address(
                        address: "alice-forever",
                        creation: Date(timeIntervalSince1970: 1_620_000_000),
                        expire: nil
                    )
                ]
            )
        )

        // Then
        let expectedAccount = CurrentAccount(
            name: "Alice Example",
            email: "alice@example.com",
            creation: Date(timeIntervalSince1970: 1_600_000_000),
            addresses: [
                CurrentAccount.Address(
                    address: "alice",
                    creation: Date(timeIntervalSince1970: 1_610_000_000),
                    expire: Date(timeIntervalSince1970: 1_710_000_000)
                ),
                CurrentAccount.Address(
                    address: "alice-forever",
                    creation: Date(timeIntervalSince1970: 1_620_000_000),
                    expire: nil
                )
            ]
        )

        #expect(
            sessionService.calls == [.setCurrentAccount(expectedAccount)],
            "It should set the current account once, keeping the name, email, creation and every address"
        )
        #expect(
            sessionService.accountSnapshot == .account(current: expectedAccount),
            "It should read back the stored account from the session"
        )
    }

    @Test
    func `It should replace the stored account with the next one`() async throws {
        // Given
        let sessionService = SessionServiceProtocolMock()
        let persistenceService = makePersistenceService(sessionService: sessionService)

        try await persistenceService.storeAccount(makeAccount(name: "Alice", email: "alice@example.com"))

        // When
        try await persistenceService.storeAccount(makeAccount(name: "Bob", email: "bob@example.com"))

        // Then
        #expect(
            sessionService.calls == [
                .setCurrentAccount(makeCurrentAccount(name: "Alice", email: "alice@example.com")),
                .setCurrentAccount(makeCurrentAccount(name: "Bob", email: "bob@example.com"))
            ],
            "It should set each stored account in order"
        )
        #expect(
            sessionService.accountSnapshot == .account(
                current: makeCurrentAccount(name: "Bob", email: "bob@example.com")
            ),
            "It should read back the latest stored account"
        )
    }

    @Test
    func `It should clear the session every time the user logs out`() async throws {
        // Given
        let sessionService = SessionServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock()
        let persistenceService = makePersistenceService(
            sessionService: sessionService,
            authSessionService: authSessionService
        )

        try await persistenceService.storeAccount(makeAccount(name: "Alice", email: "alice@example.com"))

        await wait { authSessionService.logoutObserverCount == 1 }

        // When
        authSessionService.logOut()

        await wait { sessionService.calls.count == 2 }

        try await persistenceService.storeAccount(makeAccount(name: "Bob", email: "bob@example.com"))
        authSessionService.logIn()
        authSessionService.logOut()

        await wait { sessionService.calls.count == 4 }

        // Then
        #expect(
            sessionService.calls == [
                .setCurrentAccount(makeCurrentAccount(name: "Alice", email: "alice@example.com")),
                .clearSession,
                .setCurrentAccount(makeCurrentAccount(name: "Bob", email: "bob@example.com")),
                .clearSession
            ],
            "It should clear the session after each logout"
        )
        #expect(
            sessionService.accountSnapshot == .notSynchronized,
            "It should leave no stored account after the last logout"
        )
    }

    @Test
    func `It should not clear the session when the user logs in`() async throws {
        // Given
        let sessionService = SessionServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: false)
        let persistenceService = makePersistenceService(
            sessionService: sessionService,
            authSessionService: authSessionService
        )

        await wait { authSessionService.logoutObserverCount == 1 }

        // When
        authSessionService.logIn()
        try await persistenceService.storeAccount(makeAccount(name: "Alice", email: "alice@example.com"))
        authSessionService.logOut()

        await wait { sessionService.calls.count == 2 }

        // Then
        #expect(
            sessionService.calls == [
                .setCurrentAccount(makeCurrentAccount(name: "Alice", email: "alice@example.com")),
                .clearSession
            ],
            "It should clear the session only for the logout, not for the login"
        )
    }

    // MARK: - Private

    private func makePersistenceService(
        sessionService: SessionServiceProtocolMock,
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock()
    ) -> any AccountUpdatePersistenceServiceProtocol {
        AccountUpdatePersistenceServiceFactory().makeAccountUpdatePersistenceService(
            sessionService: sessionService,
            authSessionService: authSessionService
        )
    }

    private func makeAccount(
        name: String,
        email: String
    ) -> AccountUpdatePersistenceService.Account {
        AccountUpdatePersistenceService.Account(
            name: name,
            email: email,
            creation: Date(timeIntervalSince1970: 1_600_000_000),
            addresses: []
        )
    }

    private func makeCurrentAccount(
        name: String,
        email: String
    ) -> CurrentAccount {
        CurrentAccount(
            name: name,
            email: email,
            creation: Date(timeIntervalSince1970: 1_600_000_000),
            addresses: []
        )
    }
}

// swiftlint:enable identifier_name
