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

import AccountUpdateNetworkService
import Foundation
import MicroClient
import MicroClientTestSupport
import Testing

struct AccountUpdateNetworkServiceTests {

    // MARK: - Nested types

    enum Operation: CaseIterable {

        case fetchAccount
        case fetchAddresses

        var endpoint: NetworkClientProtocolMock.Endpoint {
            switch self {
            case .fetchAccount: .account
            case .fetchAddresses: .addresses
            }
        }
    }

    // MARK: - Tests

    @Test
    func `It should fetch the account information and map every field`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .account: makeAccountData(
                    email: "alice@example.com",
                    name: "Alice Example",
                    created: 1_600_000_000
                )
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let account = try await networkService.fetchAccount()

        // Then
        #expect(
            await networkClient.requests == [
                .init(method: .get, path: "/account/application/info", body: nil)
            ],
            "It should send one GET to the account information endpoint without a body"
        )
        #expect(
            account.email == "alice@example.com",
            "It should map the email"
        )
        #expect(
            account.name == "Alice Example",
            "It should map the name"
        )
        #expect(
            account.unixEpochTime == 1_600_000_000,
            "It should map the creation time"
        )
    }

    @Test(arguments: [nil, ""] as [String?])
    func `It should name the account Anonymous when the name is missing or empty`(
        name: String?
    ) async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .account: makeAccountData(
                    email: "alice@example.com",
                    name: name,
                    created: 1_600_000_000
                )
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let account = try await networkService.fetchAccount()

        // Then
        #expect(
            account.name == "Anonymous",
            "It should fall back to Anonymous"
        )
    }

    @Test
    func `It should fetch the addresses and map every field of each`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .addresses: makeAddressesData([
                    (address: "alice", registration: 1_610_000_000, expiration: 1_710_000_000),
                    (address: "alice-forever", registration: 1_620_000_000, expiration: nil)
                ])
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let addresses = try await networkService.fetchAddresses()

        // Then
        #expect(
            await networkClient.requests == [
                .init(method: .get, path: "/account/application/addresses", body: nil)
            ],
            "It should send one GET to the account addresses endpoint without a body"
        )
        #expect(
            addresses.map(\.address) == ["alice", "alice-forever"],
            "It should map every address in order"
        )
        #expect(
            addresses.map(\.unixEpochTime) == [1_610_000_000, 1_620_000_000],
            "It should map the registration time of each address"
        )
        #expect(
            addresses.map(\.expireUnixEpochTime) == [1_710_000_000, nil],
            "It should map the expiration time of each address, or none for a lifetime address"
        )
    }

    @Test(arguments: Operation.allCases)
    func `It should throw when the request fails`(
        operation: Operation
    ) async {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .account: makeAccountData(email: "alice@example.com", name: "Alice", created: 1),
                .addresses: makeAddressesData([(address: "alice", registration: 1, expiration: nil)])
            ],
            failingEndpoints: [operation.endpoint]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let perform = { try await self.perform(operation, on: networkService) }

        // Then
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await perform()
        }
    }

    // MARK: - Private

    private func perform(
        _ operation: Operation,
        on networkService: any AccountUpdateNetworkServiceProtocol
    ) async throws {
        switch operation {
        case .fetchAccount:
            _ = try await networkService.fetchAccount()
        case .fetchAddresses:
            _ = try await networkService.fetchAddresses()
        }
    }

    private func makeNetworkService(
        networkClient: NetworkClientProtocolMock
    ) -> any AccountUpdateNetworkServiceProtocol {
        AccountUpdateNetworkServiceFactory().makeAccountUpdateNetworkService(
            networkClient: networkClient
        )
    }

    private func makeAccountData(
        email: String,
        name: String?,
        created: Int
    ) -> Data {
        var account: [String: Any] = [
            "message": "OK",
            "email": email,
            "created": ["unix_epoch_time": created]
        ]
        account["name"] = name

        let response: [String: Any] = [
            "request": ["status_code": 200, "success": true],
            "response": account
        ]

        return (try? JSONSerialization.data(withJSONObject: response)) ?? Data()
    }

    private func makeAddressesData(
        _ addresses: [(address: String, registration: Int, expiration: Int?)]
    ) -> Data {
        let response: [String: Any] = [
            "request": ["status_code": 200, "success": true],
            "response": addresses.map { address in
                var expiration: [String: Any] = [
                    "expired": false,
                    "will_expire": address.expiration != nil
                ]
                expiration["unix_epoch_time"] = address.expiration

                return [
                    "address": address.address,
                    "message": "Registered",
                    "registration": [
                        "message": "Registered",
                        "unix_epoch_time": address.registration
                    ],
                    "expiration": expiration
                ] as [String: Any]
            }
        ]

        return (try? JSONSerialization.data(withJSONObject: response)) ?? Data()
    }
}

// MARK: - Private

private extension NetworkClientProtocolMock.Endpoint {

    static let account = Self(method: .get, path: "/account/application/info")
    static let addresses = Self(method: .get, path: "/account/application/addresses")
}

// swiftlint:enable identifier_name
