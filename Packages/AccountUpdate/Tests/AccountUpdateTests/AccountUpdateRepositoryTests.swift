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
import AccountUpdateRepository
import AuthSessionServiceTestSupport
import Foundation
import Testing
@testable import AccountUpdateNetworkService

@MainActor
struct AccountUpdateRepositoryTests {

    @Test
    func `It should build the account from both responses and store it when created logged in`() async throws {
        // Given
        let networkService = makeNetworkService()
        let persistenceService = AccountUpdatePersistenceServiceProtocolMock()

        // When
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )

        await wait { !persistenceService.receivedAccounts.isEmpty }

        // Then
        let account = try #require(
            persistenceService.receivedAccounts.first,
            "It should store an account"
        )

        #expect(
            account.name == "Alice Example",
            "It should take the name from the account response"
        )
        #expect(
            account.email == "alice@example.com",
            "It should take the email from the account response"
        )
        #expect(
            account.creation == Date(timeIntervalSince1970: 1_600_000_000),
            "It should convert the account creation time to a date"
        )
        #expect(
            account.addresses.map(\.address) == ["alice", "alice-forever"],
            "It should keep every address of the addresses response in order"
        )
        #expect(
            account.addresses.map(\.creation) == [
                Date(timeIntervalSince1970: 1_610_000_000),
                Date(timeIntervalSince1970: 1_620_000_000)
            ],
            "It should convert the registration time of each address to a date"
        )
        #expect(
            account.addresses.map(\.expire) == [Date(timeIntervalSince1970: 1_710_000_000), nil],
            "It should convert the expiration time of each address to a date, or none for a lifetime address"
        )

        withExtendedLifetime(repository) {}
    }

    @Test
    func `It should fetch and store the account three times when created logged in`() async {
        // Given
        let networkService = makeNetworkService()
        let persistenceService = AccountUpdatePersistenceServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: true)

        // When
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            authSessionService: authSessionService
        )

        await wait {
            persistenceService.receivedAccounts.count == 3
                && authSessionService.loginStateObserverCount == 1
        }

        // Then
        #expect(
            networkService.count(of: .fetchAccount) == 3,
            "It should fetch the account for the first timer tick, the login check and the first login state"
        )
        #expect(
            networkService.count(of: .fetchAddresses) == 3,
            "It should fetch the addresses once for every account fetch"
        )
        #expect(
            authSessionService.isLoggedInReadCount == 4,
            "It should check the login state once before observing it and once per fetch"
        )

        withExtendedLifetime(repository) {}
    }

    @Test
    func `It should not fetch while logged out and fetch once the user logs in`() async {
        // Given
        let networkService = makeNetworkService()
        let persistenceService = AccountUpdatePersistenceServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: false)
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            authSessionService: authSessionService
        )

        await wait {
            authSessionService.isLoggedInReadCount >= 2
                && authSessionService.loginStateObserverCount == 1
        }

        #expect(
            networkService.calls.isEmpty,
            "It should not fetch anything while logged out"
        )

        // When
        authSessionService.logIn()

        await wait {
            authSessionService.isLoggedInReadCount >= 3
                && !persistenceService.receivedAccounts.isEmpty
        }

        // Then
        #expect(
            networkService.calls == [.fetchAccount, .fetchAddresses],
            "It should fetch the account and then the addresses once, and nothing before the login"
        )

        withExtendedLifetime(repository) {}
    }

    @Test
    func `It should not fetch or check the login state when the user logs out`() async {
        // Given
        let networkService = makeNetworkService()
        let persistenceService = AccountUpdatePersistenceServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: true)
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            authSessionService: authSessionService
        )

        await wait {
            persistenceService.receivedAccounts.count == 3
                && authSessionService.loginStateObserverCount == 1
        }

        // When
        authSessionService.logOut()
        authSessionService.logIn()

        await wait { persistenceService.receivedAccounts.count == 4 }

        // Then
        #expect(
            networkService.count(of: .fetchAccount) == 4,
            "It should fetch only for the login, not for the logout"
        )
        #expect(
            authSessionService.isLoggedInReadCount == 5,
            "It should skip the logout before reaching the login check of a fetch"
        )

        withExtendedLifetime(repository) {}
    }

    @Test
    func `It should be deallocated while its periodic task is running`() async {
        // Given
        let persistenceService = AccountUpdatePersistenceServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: true)
        weak var weakRepository: AnyObject?

        do {
            let repository = makeRepository(
                persistenceService: persistenceService,
                authSessionService: authSessionService
            )
            weakRepository = repository as AnyObject

            await wait {
                persistenceService.receivedAccounts.count == 3
                    && authSessionService.activeLoginStateObserverCount == 1
            }
        }

        // When
        await wait { weakRepository == nil }

        // Then
        #expect(
            weakRepository == nil,
            "It should not be kept alive by its timer or login observation tasks"
        )

        await wait { authSessionService.activeLoginStateObserverCount == 0 }

        #expect(
            authSessionService.activeLoginStateObserverCount == 0,
            "It should stop observing the login state once deallocated"
        )
    }
}

// MARK: - Builders

extension AccountUpdateRepositoryTests {

    func makeRepository(
        networkService: AccountUpdateNetworkServiceProtocolMock? = nil,
        persistenceService: AccountUpdatePersistenceServiceProtocolMock = AccountUpdatePersistenceServiceProtocolMock(),
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock()
    ) -> any AccountUpdateRepositoryProtocol {
        AccountUpdateRepositoryFactory().makeAccountUpdateRepository(
            networkService: networkService ?? makeNetworkService(),
            persistenceService: persistenceService,
            authSessionService: authSessionService
        )
    }

    func makeNetworkService(
        failingMethods: Set<AccountUpdateNetworkServiceProtocolMock.Method> = []
    ) -> AccountUpdateNetworkServiceProtocolMock {
        AccountUpdateNetworkServiceProtocolMock(
            account: AccountResponse(
                email: "alice@example.com",
                name: "Alice Example",
                unixEpochTime: 1_600_000_000
            ),
            addresses: [
                AddressResponse(
                    address: "alice",
                    unixEpochTime: 1_610_000_000,
                    expireUnixEpochTime: 1_710_000_000
                ),
                AddressResponse(
                    address: "alice-forever",
                    unixEpochTime: 1_620_000_000,
                    expireUnixEpochTime: nil
                )
            ],
            failingMethods: failingMethods
        )
    }
}

// swiftlint:enable identifier_name
