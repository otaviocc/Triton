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

import SessionServiceInterface

/// A session service whose observation streams emit the current value
/// and then stay open, like the real service does.
final class SessionServiceProtocolMock: SessionServiceProtocol {

    // MARK: - Properties

    private let accountValue: Account
    private let addressValue: Address

    // MARK: - Lifecycle

    init(
        account: Account = .notSynchronized,
        address: Address = .notSet
    ) {
        accountValue = account
        addressValue = address
    }

    // MARK: - Public

    var account: Account {
        get async { accountValue }
    }

    var address: Address {
        get async { addressValue }
    }

    var accountSnapshot: Account {
        accountValue
    }

    var addressSnapshot: Address {
        addressValue
    }

    func observeAccount() -> AsyncStream<Account> {
        AsyncStream { continuation in
            continuation.yield(accountValue)
        }
    }

    func setCurrentAccount(
        _ currentAccount: CurrentAccount
    ) async {}

    func observeAddress() -> AsyncStream<Address> {
        AsyncStream { continuation in
            continuation.yield(addressValue)
        }
    }

    func setSelectedAddress(
        _ address: SelectedAddress
    ) async {}

    func observeSession() -> AsyncStream<Session> {
        AsyncStream { continuation in
            continuation.yield(.notAvailable)
        }
    }

    func clearSession() async {}
}
