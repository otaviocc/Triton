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
@testable import PURLs

@MainActor
struct AddPURLViewModelTests {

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

    @Test
    func `It should disable submitting until the name and URL are valid`() {
        // Given
        let viewModel = makeViewModel()

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting an empty form"
        )

        // When
        viewModel.name = "blog"

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting without a URL"
        )

        // When
        viewModel.urlString = "https://example.com/blog"

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting a name and a valid URL"
        )
    }

    @Test(
        arguments: [
            ("   ", "https://example.com"),
            ("blog", "example.com"),
            ("blog", "ftp://example.com"),
            ("blog", "")
        ]
    )
    func `It should disable submitting an invalid form`(
        name: String,
        urlString: String
    ) {
        // When
        let viewModel = makeViewModel(name: name, urlString: urlString)

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should require a name and an http or https URL"
        )
    }

    @Test(
        arguments: ["http://example.com", "https://example.com/blog?ref=omg"]
    )
    func `It should enable submitting a prefilled valid form`(
        urlString: String
    ) {
        // When
        let viewModel = makeViewModel(name: "blog", urlString: urlString)

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should accept http and https URLs"
        )
    }

    @Test
    func `It should add the PURL to the selected address and dismiss`() async {
        // Given
        let repository = PURLsRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(
            name: "blog",
            urlString: "https://example.com/blog",
            repository: repository
        )

        // When
        viewModel.addPURL()

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting while the PURL is being added"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [
                .addPURL(address: "alice", name: "blog", url: "https://example.com/blog")
            ],
            "It should add the PURL with the selected address, name and URL"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the PURL is added"
        )

        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        #expect(
            viewModel.shouldDismiss,
            "It should dismiss once the PURL is added"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting again"
        )
    }

    @Test
    func `It should ignore a second submit while the PURL is being added`() async {
        // Given
        let repository = PURLsRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(
            name: "blog",
            urlString: "https://example.com/blog",
            repository: repository
        )

        viewModel.addPURL()
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.addPURL()
        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        let firstCall = PURLsRepositoryProtocolMock.Call.addPURL(
            address: "alice",
            name: "blog",
            url: "https://example.com/blog"
        )
        let nextCall = PURLsRepositoryProtocolMock.Call.addPURL(
            address: "alice",
            name: "code",
            url: "https://example.com/blog"
        )

        viewModel.name = "code"
        viewModel.addPURL()
        await wait { repository.calls.contains(nextCall) }

        // Then
        #expect(
            repository.calls == [firstCall, nextCall],
            "It should add the PURL once while it is in flight and accept the next submit once it is done"
        )
    }

    @Test
    func `It should stay open when adding the PURL fails`() async {
        // Given
        let repository = PURLsRepositoryProtocolMock(failingMethods: [.addPURL], suspendsCalls: true)
        let viewModel = makeViewModel(
            name: "blog",
            urlString: "https://example.com/blog",
            repository: repository
        )

        viewModel.addPURL()
        await wait { !repository.calls.isEmpty }

        // When
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitDisabled }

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
            viewModel.name == "blog" && viewModel.urlString == "https://example.com/blog",
            "It should keep what the user typed"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        name: String = "",
        urlString: String = "",
        repository: PURLsRepositoryProtocolMock = PURLsRepositoryProtocolMock(),
        sessionService: SessionServiceProtocolMock? = nil
    ) -> AddPURLViewModel {
        AddPURLViewModel(
            name: name,
            urlString: urlString,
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
