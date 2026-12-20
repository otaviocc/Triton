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
@testable import Pastebin

@MainActor
struct CreatePasteViewModelTests {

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
    func `It should start with an empty, unlisted paste`() {
        // When
        let viewModel = makeViewModel()

        // Then
        #expect(
            viewModel.title.isEmpty && viewModel.content.isEmpty,
            "It should start with no title and no content"
        )
        #expect(
            !viewModel.isListed,
            "It should start unlisted"
        )
        #expect(
            !viewModel.isSubmitting && !viewModel.shouldDismiss,
            "It should neither be submitting nor dismissing"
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

    @Test
    func `It should disable submitting until the title and content are filled in`() {
        // Given
        let viewModel = makeViewModel()

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting an empty form"
        )

        // When
        viewModel.title = "notes"

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting without content"
        )

        // When
        viewModel.content = "Notes"

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting a title and content"
        )
    }

    @Test(
        arguments: [
            ("   ", "Notes"),
            ("", "Notes"),
            ("notes", " \n\t"),
            ("notes", "")
        ]
    )
    func `It should disable submitting an incomplete form`(
        title: String,
        content: String
    ) {
        // Given
        let viewModel = makeViewModel()

        // When
        viewModel.title = title
        viewModel.content = content

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should require a title and content that are not only whitespace"
        )
    }

    @Test
    func `It should post the paste to the selected address and dismiss`() async {
        // Given
        let repository = PastebinRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(
            repository: repository,
            sessionService: makeSessionService(addresses: ["alice", "bob"], selectedAddress: "bob")
        )

        viewModel.title = "notes"
        viewModel.content = "Notes"
        viewModel.isListed = true

        // When
        viewModel.postPaste()

        // Then
        #expect(
            viewModel.isSubmitting,
            "It should be submitting while the paste is being posted"
        )
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting while the paste is being posted"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [
                .createOrUpdatePaste(address: "bob", title: "notes", content: "Notes", isListed: true)
            ],
            "It should post the paste with the selected address, title, content and listed flag"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the paste is posted"
        )

        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        #expect(
            viewModel.shouldDismiss,
            "It should dismiss once the paste is posted"
        )
        #expect(
            !viewModel.isSubmitting && !viewModel.isSubmitDisabled,
            "It should enable submitting again"
        )
    }

    @Test
    func `It should stay open when posting the paste fails`() async {
        // Given
        let repository = PastebinRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)

        viewModel.title = "notes"
        viewModel.content = "Notes"
        viewModel.postPaste()
        await wait { !repository.calls.isEmpty }

        // When
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting again so the user can retry"
        )
        #expect(
            viewModel.title == "notes" && viewModel.content == "Notes",
            "It should keep what the user typed"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        repository: PastebinRepositoryProtocolMock = PastebinRepositoryProtocolMock(),
        sessionService: SessionServiceProtocolMock? = nil
    ) -> CreatePasteViewModel {
        CreatePasteViewModel(
            repository: repository,
            sessionService: sessionService ?? makeSessionService(addresses: ["alice"], selectedAddress: "alice")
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
