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

import Foundation
import Observation
import SessionServiceInterface
import SessionServiceTestSupport
import Testing
@testable import Account

@MainActor
struct AccountViewModelTests {

    @Test(
        arguments: [makeAlice(), makeBob()]
    )
    func `It should have the session account as soon as it is created`(
        currentAccount: CurrentAccount
    ) {
        // When
        let viewModel = makeViewModel(
            sessionService: SessionServiceProtocolMock(account: .account(current: currentAccount))
        )

        // Then
        #expect(
            viewModel.account == .account(current: currentAccount),
            "It should read the account snapshot without waiting for the observation stream"
        )
    }

    @Test
    func `It should follow the account changes of the session`() async {
        // Given
        let sessionService = SessionServiceProtocolMock(account: .account(current: Self.makeAlice()))
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.activeAccountObserverCount == 1 }

        // When
        await sessionService.setCurrentAccount(Self.makeBob())
        await wait { viewModel.account == .account(current: Self.makeBob()) }

        // Then
        #expect(
            viewModel.account == .account(current: Self.makeBob()),
            "It should replace the account with the one the session reports after subscribing"
        )
    }

    @Test
    func `It should stop being synchronized when the session is cleared`() async {
        // Given
        let sessionService = SessionServiceProtocolMock(account: .account(current: Self.makeAlice()))
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.activeAccountObserverCount == 1 }

        // When
        await sessionService.clearSession()
        await wait { viewModel.account == .notSynchronized }

        // Then
        #expect(
            viewModel.account == .notSynchronized,
            "It should clear the account the session reported when subscribing"
        )
    }

    @Test
    func `It should only notify its observers when the account changes`() async {
        // Given
        let sessionService = SessionServiceProtocolMock(account: .account(current: Self.makeAlice()))
        let viewModel = makeViewModel(sessionService: sessionService)
        let changes = ChangeCounter()

        trackAccountChanges(of: viewModel, into: changes)

        await wait { sessionService.activeAccountObserverCount == 1 }

        // When
        await sessionService.setCurrentAccount(Self.makeAlice())
        await sessionService.setCurrentAccount(Self.makeBob())
        await wait { viewModel.account == .account(current: Self.makeBob()) }

        // Then
        #expect(
            changes.count == 1,
            "It should ignore the replayed and repeated account equal to its own and notify once for the new one"
        )
    }

    @Test
    func `It should not be kept alive by its observation task`() async {
        // Given
        let sessionService = SessionServiceProtocolMock(account: .account(current: Self.makeAlice()))
        weak var weakViewModel: AccountViewModel?

        do {
            let viewModel = makeViewModel(sessionService: sessionService)
            weakViewModel = viewModel

            await wait { sessionService.activeAccountObserverCount == 1 }

            #expect(
                sessionService.activeAccountObserverCount == 1,
                "It should be observing the account"
            )
        }

        // When
        await wait { weakViewModel == nil }

        // Then
        #expect(
            weakViewModel == nil,
            "It should deallocate while observing the account"
        )

        await wait { sessionService.activeAccountObserverCount == 0 }

        #expect(
            sessionService.activeAccountObserverCount == 0,
            "It should stop observing the account once deallocated"
        )
    }

    // MARK: - Private

    @MainActor
    private final class ChangeCounter {

        var count = 0
    }

    private func makeViewModel(
        sessionService: SessionServiceProtocolMock
    ) -> AccountViewModel {
        AccountViewModel(
            sessionService: sessionService
        )
    }

    private func trackAccountChanges(
        of viewModel: AccountViewModel,
        into changes: ChangeCounter
    ) {
        withObservationTracking {
            _ = viewModel.account
        } onChange: {
            MainActor.assumeIsolated {
                changes.count += 1
                trackAccountChanges(of: viewModel, into: changes)
            }
        }
    }

    private nonisolated static func makeAlice() -> CurrentAccount {
        CurrentAccount(
            name: "Alice",
            email: "alice@example.com",
            creation: Date(timeIntervalSince1970: 1),
            addresses: [
                CurrentAccount.Address(
                    address: "alice",
                    creation: Date(timeIntervalSince1970: 10),
                    expire: nil
                )
            ]
        )
    }

    private nonisolated static func makeBob() -> CurrentAccount {
        CurrentAccount(
            name: "Bob",
            email: "bob@example.com",
            creation: Date(timeIntervalSince1970: 2),
            addresses: [
                CurrentAccount.Address(
                    address: "bob",
                    creation: Date(timeIntervalSince1970: 20),
                    expire: Date(timeIntervalSince1970: 200)
                ),
                CurrentAccount.Address(
                    address: "robert",
                    creation: Date(timeIntervalSince1970: 30),
                    expire: nil
                )
            ]
        )
    }
}

// swiftlint:enable identifier_name
