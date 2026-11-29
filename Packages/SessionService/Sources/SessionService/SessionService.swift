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

import Archiver
import Foundation
import SessionServiceInterface
import Synchronization

actor SessionService: SessionServiceProtocol {

    // MARK: - Properties

    var account: Account {
        get async { _account }
    }

    var address: Address {
        get async { _address }
    }

    nonisolated var accountSnapshot: Account {
        accountStorage.withLock { $0 }
    }

    nonisolated var addressSnapshot: Address {
        addressStorage.withLock { $0 }
    }

    private var _account: Account = .notSynchronized {
        didSet { accountStorage.withLock { $0 = _account } }
    }

    private var _address: Address = .notSet {
        didSet { addressStorage.withLock { $0 = _address } }
    }

    private let accountStorage = Mutex<Account>(.notSynchronized)
    private let addressStorage = Mutex<Address>(.notSet)
    private var accountContinuations: [UUID: AsyncStream<Account>.Continuation] = [:]
    private var addressContinuations: [UUID: AsyncStream<Address>.Continuation] = [:]
    private var sessionContinuations: [UUID: AsyncStream<Session>.Continuation] = [:]
    private let accountArchiver: Archiver<CurrentAccount>
    private let addressArchiver: Archiver<SelectedAddress>

    // MARK: - Lifecycle

    init(
        accountArchiver: Archiver<CurrentAccount>,
        addressArchiver: Archiver<SelectedAddress>
    ) {
        self.accountArchiver = accountArchiver
        self.addressArchiver = addressArchiver

        Task {
            await fetchAccountFromArchiver()
            await fetchAddressFromArchiver()
        }
    }

    // MARK: - Public

    func clearSession() async {
        await removeCurrentAccount()
        await removeSelectedAddress()
    }

    func setCurrentAccount(
        _ currentAccount: CurrentAccount
    ) async {
        do {
            try await accountArchiver.archiveItem(currentAccount)
            _account = .account(current: currentAccount)

            broadcastAccount(_account)
            broadcastSession()

            await updateAddressIfNecessary(currentAccount: currentAccount)
        } catch {
            await removeCurrentAccount()
            await removeSelectedAddress()
        }
    }

    nonisolated func observeAccount() -> AsyncStream<Account> {
        let id = UUID()

        return .init { continuation in
            Task { [weak self] in
                await self?.addAccountObserver(id: id, continuation: continuation)
            }

            continuation.onTermination = { @Sendable [weak self] _ in
                Task { await self?.removeAccountObserver(id) }
            }
        }
    }

    nonisolated func observeAddress() -> AsyncStream<Address> {
        let id = UUID()

        return .init { continuation in
            Task { [weak self] in
                await self?.addAddressObserver(id: id, continuation: continuation)
            }

            continuation.onTermination = { @Sendable [weak self] _ in
                Task { await self?.removeAddressObserver(id) }
            }
        }
    }

    func setSelectedAddress(
        _ currentAddress: SelectedAddress
    ) async {
        do {
            try await addressArchiver.archiveItem(currentAddress)
            _address = .address(current: currentAddress)

            broadcastAddress(_address)
            broadcastSession()
        } catch {
            await removeSelectedAddress()
        }
    }

    nonisolated func observeSession() -> AsyncStream<Session> {
        let id = UUID()

        return .init { continuation in
            Task { [weak self] in
                await self?.addSessionObserver(id: id, continuation: continuation)
            }

            continuation.onTermination = { @Sendable [weak self] _ in
                Task { await self?.removeSessionObserver(id) }
            }
        }
    }

    // MARK: - Private

    private func computeSession() -> Session {
        switch (_account, _address) {
        case let (.account(currentAccount), .address(selectedAddress)):
            .session(account: currentAccount, selectedAddress: selectedAddress)
        default:
            .notAvailable
        }
    }

    private func broadcastAccount(
        _ account: Account
    ) {
        for continuation in accountContinuations.values {
            continuation.yield(account)
        }
    }

    private func broadcastAddress(
        _ address: Address
    ) {
        for continuation in addressContinuations.values {
            continuation.yield(address)
        }
    }

    private func broadcastSession() {
        let session = computeSession()
        for continuation in sessionContinuations.values {
            continuation.yield(session)
        }
    }

    private func addAccountObserver(
        id: UUID,
        continuation: AsyncStream<Account>.Continuation
    ) {
        accountContinuations[id] = continuation
        continuation.yield(_account)
    }

    private func addAddressObserver(
        id: UUID,
        continuation: AsyncStream<Address>.Continuation
    ) {
        addressContinuations[id] = continuation
        continuation.yield(_address)
    }

    private func addSessionObserver(
        id: UUID,
        continuation: AsyncStream<Session>.Continuation
    ) {
        sessionContinuations[id] = continuation
        continuation.yield(computeSession())
    }

    private func removeAccountObserver(
        _ id: UUID
    ) {
        accountContinuations.removeValue(forKey: id)
    }

    private func removeAddressObserver(
        _ id: UUID
    ) {
        addressContinuations.removeValue(forKey: id)
    }

    private func removeSessionObserver(
        _ id: UUID
    ) {
        sessionContinuations.removeValue(forKey: id)
    }

    private func updateAddressIfNecessary(
        currentAccount: CurrentAccount
    ) async {
        guard
            _address == .notSet,
            let firstAddress = currentAccount.addresses.first
        else {
            return
        }

        _address = .address(current: firstAddress.address)

        broadcastAddress(_address)
        broadcastSession()
    }

    private func fetchAccountFromArchiver() async {
        do {
            let currentAccount = try await accountArchiver.unarchiveItem()
            _account = .account(current: currentAccount)

            broadcastAccount(_account)
            broadcastSession()
        } catch {
            _account = .notSynchronized

            broadcastAccount(_account)
            broadcastSession()
        }
    }

    private func fetchAddressFromArchiver() async {
        do {
            let currentAddress = try await addressArchiver.unarchiveItem()
            _address = .address(current: currentAddress)

            broadcastAddress(_address)
            broadcastSession()
        } catch {
            _address = .notSet

            broadcastAddress(_address)
            broadcastSession()
        }
    }

    private func removeCurrentAccount() async {
        try? await accountArchiver.clearArchive()

        _account = .notSynchronized

        broadcastAccount(_account)
        broadcastSession()
    }

    private func removeSelectedAddress() async {
        try? await addressArchiver.clearArchive()

        _address = .notSet

        broadcastAddress(_address)
        broadcastSession()
    }
}
