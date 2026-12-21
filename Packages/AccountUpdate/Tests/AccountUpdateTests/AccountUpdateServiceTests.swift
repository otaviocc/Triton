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

import AccountUpdateService
import AuthSessionServiceTestSupport
import Foundation
import MicroClient
import MicroClientTestSupport
import SessionServiceInterface
import SessionServiceTestSupport
import Testing

struct AccountUpdateServiceTests {

    @Test
    func `It should keep the session in sync with the fetched account as soon as it is made`() async {
        // Given
        let sessionService = SessionServiceProtocolMock()
        let networkClient = NetworkClientProtocolMock(responses: makeResponses())

        // When
        let service = makeService(
            sessionService: sessionService,
            networkClient: networkClient
        )

        await wait { !sessionService.calls.isEmpty }

        // Then
        #expect(
            sessionService.calls.first == .setCurrentAccount(
                CurrentAccount(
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
            ),
            "It should set the account fetched through the network client as the current account, with every field"
        )
        #expect(
            await Set(networkClient.requests.map(\.path)) == [
                "/account/application/info",
                "/account/application/addresses"
            ],
            "It should request the account information and the addresses"
        )

        withExtendedLifetime(service) {}
    }

    @Test
    func `It should keep syncing for as long as the service is alive`() async {
        // Given
        let sessionService = SessionServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: true)
        let service = makeService(
            sessionService: sessionService,
            authSessionService: authSessionService
        )

        await wait {
            sessionService.calls.count == 3
                && authSessionService.loginStateObserverCount == 1
                && authSessionService.logoutObserverCount == 1
        }

        // When
        authSessionService.logOut()

        await wait { sessionService.calls.last == .clearSession }

        authSessionService.logIn()

        await wait { sessionService.calls.count == 5 }

        // Then
        #expect(
            sessionService.calls.count { $0 == .clearSession } == 1,
            "It should clear the session once on logout"
        )
        #expect(
            sessionService.accountSnapshot != .notSynchronized,
            "It should store the account again on the next login"
        )

        withExtendedLifetime(service) {}
    }

    @Test
    func `It should stop syncing once the service is released`() async {
        // Given
        let sessionService = SessionServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: true)

        do {
            let service = makeService(
                sessionService: sessionService,
                authSessionService: authSessionService
            )

            await wait {
                sessionService.calls.count == 3
                    && authSessionService.activeLoginStateObserverCount == 1
            }

            withExtendedLifetime(service) {}
        }

        // When
        await wait { authSessionService.activeLoginStateObserverCount == 0 }

        // Then
        #expect(
            authSessionService.activeLoginStateObserverCount == 0,
            "It should release the repository and its login observation with the service"
        )
    }

    // MARK: - Private

    private func makeService(
        sessionService: SessionServiceProtocolMock,
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock(),
        networkClient: NetworkClientProtocolMock? = nil
    ) -> AccountUpdateService {
        AccountUpdateAppFactory(
            sessionService: sessionService,
            authSessionService: authSessionService,
            networkClient: networkClient ?? NetworkClientProtocolMock(responses: makeResponses())
        )
        .makeAccountUpdateService()
    }

    private func makeResponses() -> [NetworkClientProtocolMock.Endpoint: Data] {
        let account: [String: Any] = [
            "request": ["status_code": 200, "success": true],
            "response": [
                "message": "OK",
                "email": "alice@example.com",
                "name": "Alice Example",
                "created": ["unix_epoch_time": 1_600_000_000]
            ]
        ]
        let addresses: [String: Any] = [
            "request": ["status_code": 200, "success": true],
            "response": [
                [
                    "address": "alice",
                    "message": "Registered",
                    "registration": ["message": "Registered", "unix_epoch_time": 1_610_000_000],
                    "expiration": ["expired": false, "will_expire": true, "unix_epoch_time": 1_710_000_000]
                ],
                [
                    "address": "alice-forever",
                    "message": "Registered",
                    "registration": ["message": "Registered", "unix_epoch_time": 1_620_000_000],
                    "expiration": ["expired": false, "will_expire": false]
                ]
            ]
        ]

        return [
            .init(method: .get, path: "/account/application/info"): makeData(account),
            .init(method: .get, path: "/account/application/addresses"): makeData(addresses)
        ]
    }

    private func makeData(
        _ object: [String: Any]
    ) -> Data {
        (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
    }
}

// swiftlint:enable identifier_name
