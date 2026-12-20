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

import AccountUpdateNetworkService
import Synchronization

final class AccountUpdateNetworkServiceProtocolMock: AccountUpdateNetworkServiceProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Method: Hashable {

        case fetchAccount
        case fetchAddresses
    }

    enum Call: Equatable {

        case fetchAccount
        case fetchAddresses

        var method: Method {
            switch self {
            case .fetchAccount: .fetchAccount
            case .fetchAddresses: .fetchAddresses
            }
        }
    }

    private struct State {

        var calls: [Call] = []
        var failingMethods: Set<Method>
    }

    // MARK: - Properties

    private let account: AccountResponse
    private let addresses: [AddressResponse]
    private let state: Mutex<State>

    var calls: [Call] {
        state.withLock { $0.calls }
    }

    // MARK: - Lifecycle

    init(
        account: AccountResponse,
        addresses: [AddressResponse],
        failingMethods: Set<Method> = []
    ) {
        self.account = account
        self.addresses = addresses
        state = Mutex(State(failingMethods: failingMethods))
    }

    // MARK: - Public

    func fetchAccount() async throws -> AccountResponse {
        try record(.fetchAccount)

        return account
    }

    func fetchAddresses() async throws -> [AddressResponse] {
        try record(.fetchAddresses)

        return addresses
    }

    func setFailing(
        _ isFailing: Bool,
        for method: Method
    ) {
        state.withLock { state in
            if isFailing {
                state.failingMethods.insert(method)
            } else {
                state.failingMethods.remove(method)
            }
        }
    }

    func count(
        of call: Call
    ) -> Int {
        calls.count { $0 == call }
    }

    // MARK: - Private

    private func record(
        _ call: Call
    ) throws {
        let shouldFail = state.withLock { state in
            state.calls.append(call)
            return state.failingMethods.contains(call.method)
        }

        if shouldFail {
            throw Failure()
        }
    }
}
