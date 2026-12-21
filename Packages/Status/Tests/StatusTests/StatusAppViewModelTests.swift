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
import Foundation
import SessionServiceInterface
import SessionServiceTestSupport
import Testing
@testable import Status

@MainActor
struct StatusAppViewModelTests {

    @Test(
        arguments: [
            (true, ["alice"], false),
            (false, ["alice"], true),
            (true, [], true),
            (true, nil, true)
        ] as [(Bool, [String]?, Bool)]
    )
    func `It should enable composing from the snapshots only when logged in with an address`(
        isLoggedIn: Bool,
        addresses: [String]?,
        isDisabled: Bool
    ) {
        // When
        let viewModel = makeViewModel(
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: isLoggedIn),
            sessionService: makeSessionService(addresses: addresses)
        )

        // Then
        #expect(
            viewModel.disableComposeButton == isDisabled,
            "It should require a login and at least one address, without waiting for the observation streams"
        )
    }

    @Test
    func `It should enable composing once the account has addresses`() async {
        // Given
        let sessionService = makeSessionService(addresses: nil)
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.accountObserverCount == 1 }

        // When
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice"]))
        await wait { !viewModel.disableComposeButton }

        // Then
        #expect(
            !viewModel.disableComposeButton,
            "It should enable composing when the logged-in account gains an address"
        )
    }

    @Test
    func `It should keep composing disabled when a logged-out account gains addresses`() async {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: false)
        let sessionService = makeSessionService(addresses: nil)
        let viewModel = makeViewModel(
            authSessionService: authSessionService,
            sessionService: sessionService
        )

        await wait { authSessionService.isLoggedInReadCount >= 1 }

        // When
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice"]))
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice"]))

        await wait { authSessionService.isLoggedInReadCount >= 3 }

        // Then
        #expect(
            viewModel.disableComposeButton,
            "It should keep composing disabled while logged out"
        )
    }

    @Test(
        arguments: [false, true]
    )
    func `It should disable composing when the account loses its addresses`(
        clearsSession: Bool
    ) async {
        // Given
        let sessionService = makeSessionService(addresses: nil)
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.accountObserverCount == 1 }

        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice"]))
        await wait { !viewModel.disableComposeButton }

        // When
        if clearsSession {
            await sessionService.clearSession()
        } else {
            await sessionService.setCurrentAccount(makeAccount(addresses: []))
        }

        await wait { viewModel.disableComposeButton }

        // Then
        #expect(
            viewModel.disableComposeButton,
            "It should disable composing when the account has no addresses or is cleared"
        )
    }

    @Test
    func `It should follow the login state`() async {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock()
        let sessionService = makeSessionService(addresses: nil)
        let viewModel = makeViewModel(
            authSessionService: authSessionService,
            sessionService: sessionService
        )

        await wait {
            sessionService.accountObserverCount == 1
                && authSessionService.loginStateObserverCount == 1
        }

        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice"]))
        await wait { !viewModel.disableComposeButton }

        // When
        await authSessionService.setAccessToken(nil)
        await wait { viewModel.disableComposeButton }

        // Then
        #expect(
            viewModel.disableComposeButton,
            "It should disable composing after logging out"
        )

        // When
        await authSessionService.setAccessToken("token")
        await wait { !viewModel.disableComposeButton }

        // Then
        #expect(
            !viewModel.disableComposeButton,
            "It should enable composing again after logging back in"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock(),
        sessionService: SessionServiceProtocolMock
    ) -> StatusAppViewModel {
        StatusAppViewModel(
            authSessionService: authSessionService,
            sessionService: sessionService
        )
    }

    private func makeSessionService(
        addresses: [String]?
    ) -> SessionServiceProtocolMock {
        SessionServiceProtocolMock(
            account: addresses.map { .account(current: makeAccount(addresses: $0)) } ?? .notSynchronized
        )
    }

    private func makeAccount(
        addresses: [String]
    ) -> CurrentAccount {
        CurrentAccount(
            name: "Alice",
            email: "alice@example.com",
            creation: Date(timeIntervalSince1970: 0),
            addresses: addresses.map { address in
                CurrentAccount.Address(
                    address: address,
                    creation: Date(timeIntervalSince1970: 0),
                    expire: nil
                )
            }
        )
    }
}

// swiftlint:enable identifier_name
