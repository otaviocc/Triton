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

    private struct State {

        var account: Account
        var address: Address
        var addressReadCount = 0
        var accountContinuations: [AsyncStream<Account>.Continuation] = []
        var addressContinuations: [AsyncStream<Address>.Continuation] = []
        var sessionContinuations: [AsyncStream<Session>.Continuation] = []

        var session: Session {
            switch (account, address) {
            case let (.account(currentAccount), .address(selectedAddress)):
                .session(account: currentAccount, selectedAddress: selectedAddress)
            default:
                .notAvailable
            }
        }

        func broadcast() {
            accountContinuations.forEach { $0.yield(account) }
            addressContinuations.forEach { $0.yield(address) }
            sessionContinuations.forEach { $0.yield(session) }
        }
    }

    // MARK: - Properties

    private let state: Mutex<State>

    var account: Account {
        get async { accountSnapshot }
    }

    var address: Address {
        get async {
            state.withLock { state in
                state.addressReadCount += 1
                return state.address
            }
        }
    }

    var accountSnapshot: Account {
        state.withLock { $0.account }
    }

    var addressSnapshot: Address {
        state.withLock { $0.address }
    }

    var addressReadCount: Int {
        state.withLock { $0.addressReadCount }
    }

    var addressObserverCount: Int {
        state.withLock { $0.addressContinuations.count }
    }

    var sessionObserverCount: Int {
        state.withLock { $0.sessionContinuations.count }
    }

    // MARK: - Lifecycle

    init(
        account: Account = .notSynchronized,
        address: Address = .notSet
    ) {
        state = Mutex(State(account: account, address: address))
    }

    // MARK: - Public

    func observeAccount() -> AsyncStream<Account> {
        let (stream, continuation) = AsyncStream<Account>.makeStream()

        state.withLock { state in
            continuation.yield(state.account)
            state.accountContinuations.append(continuation)
        }

        return stream
    }

    func observeAddress() -> AsyncStream<Address> {
        let (stream, continuation) = AsyncStream<Address>.makeStream()

        state.withLock { state in
            continuation.yield(state.address)
            state.addressContinuations.append(continuation)
        }

        return stream
    }

    func observeSession() -> AsyncStream<Session> {
        let (stream, continuation) = AsyncStream<Session>.makeStream()

        state.withLock { state in
            continuation.yield(state.session)
            state.sessionContinuations.append(continuation)
        }

        return stream
    }

    func setCurrentAccount(
        _ currentAccount: CurrentAccount
    ) async {
        state.withLock { state in
            state.account = .account(current: currentAccount)
            state.broadcast()
        }
    }

    func setSelectedAddress(
        _ address: SelectedAddress
    ) async {
        state.withLock { state in
            state.address = .address(current: address)
            state.broadcast()
        }
    }

    func clearSession() async {
        state.withLock { state in
            state.account = .notSynchronized
            state.address = .notSet
            state.broadcast()
        }
    }
}
