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
import SessionServiceInterface
import Testing
@testable import Status

@MainActor
struct PostStatusViewModelTests {

    @Test
    func `It should take the addresses from the session snapshot`() {
        // When
        let viewModel = makeViewModel(
            sessionService: makeSessionService(addresses: ["alice", "bob"], selectedAddress: "bob")
        )

        // Then
        #expect(
            viewModel.addresses == ["alice", "bob"],
            "It should list every address of the account"
        )
        #expect(
            viewModel.selectedAddress == "bob",
            "It should select the address of the session"
        )
        #expect(
            viewModel.showAddressesPicker,
            "It should show the addresses picker"
        )
    }

    @Test
    func `It should have no addresses without a session`() {
        // When
        let viewModel = makeViewModel(sessionService: SessionServiceProtocolMock())

        // Then
        #expect(
            viewModel.addresses.isEmpty,
            "It should have no addresses"
        )
        #expect(
            viewModel.selectedAddress.isEmpty,
            "It should have no selected address"
        )
        #expect(
            !viewModel.showAddressesPicker,
            "It should hide the addresses picker"
        )
    }

    @Test
    func `It should have no addresses when the account has none`() {
        // When
        let viewModel = makeViewModel(
            sessionService: makeSessionService(addresses: [], selectedAddress: "alice")
        )

        // Then
        #expect(
            viewModel.addresses.isEmpty,
            "It should have no addresses"
        )
        #expect(
            viewModel.selectedAddress.isEmpty,
            "It should ignore the selected address"
        )
    }

    @Test
    func `It should follow the selected address of the session`() async {
        // Given
        let sessionService = makeSessionService(addresses: ["alice", "bob"], selectedAddress: "alice")
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.sessionObserverCount == 1 }

        // When
        await sessionService.setSelectedAddress("bob")
        await wait { viewModel.selectedAddress == "bob" }

        // Then
        #expect(
            viewModel.selectedAddress == "bob",
            "It should select the new address"
        )
    }

    @Test
    func `It should clear the addresses when the session ends`() async {
        // Given
        let sessionService = makeSessionService(addresses: ["alice", "bob"], selectedAddress: "alice")
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.sessionObserverCount == 1 }

        // When
        await sessionService.clearSession()
        await wait { viewModel.addresses.isEmpty }

        // Then
        #expect(
            viewModel.addresses.isEmpty,
            "It should clear the addresses"
        )
        #expect(
            viewModel.selectedAddress.isEmpty,
            "It should clear the selected address"
        )
    }

    @Test(
        arguments: [
            ("", true),
            ("   \n\t", true),
            ("Shipping", false),
            ("  Shipping  ", false)
        ]
    )
    func `It should only enable submitting content that is not blank`(
        content: String,
        isDisabled: Bool
    ) {
        // When
        let viewModel = makeViewModel(content: content)

        // Then
        #expect(
            viewModel.isSubmitDisabled == isDisabled,
            "It should disable submitting empty or whitespace-only content"
        )
    }

    @Test
    func `It should update the submit state as the content changes`() {
        // Given
        let viewModel = makeViewModel()

        // When
        viewModel.content = "Shipping"

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting once there is content"
        )

        // When
        viewModel.content = "  "

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting again when the content becomes blank"
        )
    }

    @Test
    func `It should post the status, refetch and dismiss`() async {
        // Given
        let repository = StatusRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(content: "Shipping", repository: repository)

        // When
        viewModel.postStatus()

        // Then
        #expect(
            viewModel.isSubmitting && viewModel.isSubmitDisabled,
            "It should be submitting, with submitting disabled, while the status is posted"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [.postStatus(address: "bob", emoji: "🚀", content: "Shipping")],
            "It should post the content and emoji to the selected address, not the first one"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the status is posted"
        )

        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        #expect(
            repository.calls == [
                .postStatus(address: "bob", emoji: "🚀", content: "Shipping"),
                .fetchStatuses
            ],
            "It should refetch the statuses after posting"
        )
        #expect(
            !viewModel.isSubmitting && !viewModel.isSubmitDisabled,
            "It should stop submitting and enable submitting again"
        )
    }

    @Test(
        arguments: [
            (StatusRepositoryProtocolMock.Method.postStatus, false),
            (.fetchStatuses, true)
        ]
    )
    func `It should stay open when posting or refetching fails`(
        failingMethod: StatusRepositoryProtocolMock.Method,
        refetches: Bool
    ) async {
        // Given
        let repository = StatusRepositoryProtocolMock(failingMethods: [failingMethod])
        let viewModel = makeViewModel(content: "Shipping", repository: repository)

        // When
        viewModel.postStatus()
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            repository.calls.contains(.fetchStatuses) == refetches,
            "It should only refetch once the status is posted"
        )
        #expect(
            repository.calls.first == .postStatus(address: "bob", emoji: "🚀", content: "Shipping"),
            "It should post the status first"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting again so the user can retry"
        )
        #expect(
            viewModel.content == "Shipping",
            "It should keep what the user typed"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        content: String = "",
        repository: StatusRepositoryProtocolMock = StatusRepositoryProtocolMock(),
        sessionService: SessionServiceProtocolMock? = nil
    ) -> PostStatusViewModel {
        PostStatusViewModel(
            content: content,
            emoji: "🚀",
            repository: repository,
            sessionService: sessionService ?? makeSessionService(addresses: ["alice", "bob"], selectedAddress: "bob")
        )
    }

    private func makeSessionService(
        addresses: [String],
        selectedAddress: String
    ) -> SessionServiceProtocolMock {
        SessionServiceProtocolMock(
            account: .account(
                current: CurrentAccount(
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
            ),
            address: .address(current: selectedAddress)
        )
    }
}

// swiftlint:enable identifier_name
