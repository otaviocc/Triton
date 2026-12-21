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

import AuthSessionServiceTestSupport
import Testing

extension AccountUpdateRepositoryTests {

    @Test
    func `It should store nothing when fetching the account fails`() async {
        // Given
        let networkService = makeNetworkService(failingMethods: [.fetchAccount])
        let persistenceService = AccountUpdatePersistenceServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: true)
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            authSessionService: authSessionService
        )

        await wait {
            networkService.count(of: .fetchAccount) == 3
                && authSessionService.loginStateObserverCount == 1
        }

        // When
        networkService.stopFailing(.fetchAccount)
        authSessionService.logOut()
        authSessionService.logIn()

        await wait { persistenceService.receivedAccounts.count == 1 }

        // Then
        #expect(
            networkService.count(of: .fetchAccount) == 4,
            "It should try the account again on the next login"
        )
        #expect(
            networkService.count(of: .fetchAddresses) == 1,
            "It should not fetch the addresses after the account fetch fails"
        )
        #expect(
            persistenceService.receivedAccounts.count == 1,
            "It should store only the account of the successful fetch"
        )

        withExtendedLifetime(repository) {}
    }

    @Test
    func `It should store nothing when fetching the addresses fails`() async {
        // Given
        let networkService = makeNetworkService(failingMethods: [.fetchAddresses])
        let persistenceService = AccountUpdatePersistenceServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: true)
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            authSessionService: authSessionService
        )

        await wait {
            networkService.count(of: .fetchAddresses) == 3
                && authSessionService.loginStateObserverCount == 1
        }

        // When
        networkService.stopFailing(.fetchAddresses)
        authSessionService.logOut()
        authSessionService.logIn()

        await wait { persistenceService.receivedAccounts.count == 1 }

        // Then
        #expect(
            networkService.count(of: .fetchAccount) == 4,
            "It should fetch the account before each addresses fetch"
        )
        #expect(
            networkService.count(of: .fetchAddresses) == 4,
            "It should try the addresses again on the next login"
        )
        #expect(
            persistenceService.receivedAccounts.count == 1,
            "It should not store an account without its addresses"
        )

        withExtendedLifetime(repository) {}
    }

    @Test
    func `It should keep fetching after storing the account fails`() async {
        // Given
        let networkService = makeNetworkService()
        let persistenceService = AccountUpdatePersistenceServiceProtocolMock(shouldFail: true)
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
        persistenceService.stopFailing()
        authSessionService.logOut()
        authSessionService.logIn()

        await wait { persistenceService.receivedAccounts.count == 4 }

        // Then
        #expect(
            networkService.count(of: .fetchAccount) == 4,
            "It should swallow the storage error and fetch again on the next login"
        )

        withExtendedLifetime(repository) {}
    }
}

// swiftlint:enable identifier_name
