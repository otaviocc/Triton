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
import Synchronization

final class SessionServiceProtocolMock: SessionServiceProtocol {

    // MARK: - Nested types

    enum Call: Equatable {

        case setCurrentAccount(CurrentAccount)
        case clearSession
    }

    private struct State {

        var account: Account = .notSynchronized
        var calls: [Call] = []
    }

    // MARK: - Properties

    private let state = Mutex(State())

    var account: Account {
        get async { accountSnapshot }
    }

    var address: Address {
        get async { addressSnapshot }
    }

    var accountSnapshot: Account {
        state.withLock { $0.account }
    }

    var addressSnapshot: Address {
        .notSet
    }

    var calls: [Call] {
        state.withLock { $0.calls }
    }

    // MARK: - Public

    func observeAccount() -> AsyncStream<Account> {
        AsyncStream { $0.finish() }
    }

    func observeAddress() -> AsyncStream<Address> {
        AsyncStream { $0.finish() }
    }

    func observeSession() -> AsyncStream<Session> {
        AsyncStream { $0.finish() }
    }

    func setCurrentAccount(
        _ currentAccount: CurrentAccount
    ) async {
        state.withLock { state in
            state.account = .account(current: currentAccount)
            state.calls.append(.setCurrentAccount(currentAccount))
        }
    }

    func setSelectedAddress(
        _ address: SelectedAddress
    ) async {}

    func clearSession() async {
        state.withLock { state in
            state.account = .notSynchronized
            state.calls.append(.clearSession)
        }
    }
}
