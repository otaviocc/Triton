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

import SessionServiceTestSupport
import Testing
@testable import PURLs

extension AddPURLViewModelTests {

    @Test
    func `It should keep the picked address when the session is broadcast again`() async {
        // Given
        let sessionService = makeSessionService(addresses: ["alice", "bob"], selectedAddress: "alice")
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.sessionObserverCount == 1 }

        viewModel.selectedAddress = "bob"

        // When
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "bob"]))
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "bob", "carol"]))
        await wait { viewModel.addresses.count == 3 }

        // Then
        #expect(
            viewModel.selectedAddress == "bob",
            "It should not return to the address of the session"
        )
    }

    @Test
    func `It should keep the picked address when the address of the main window changes`() async {
        // Given
        let sessionService = makeSessionService(addresses: ["alice", "bob"], selectedAddress: "alice")
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.sessionObserverCount == 1 }

        viewModel.selectedAddress = "bob"

        // When
        await sessionService.setSelectedAddress("carol")
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "bob", "carol"]))
        await wait { viewModel.addresses.count == 3 }

        // Then
        #expect(
            viewModel.selectedAddress == "bob",
            "It should ignore the address selected in the main window"
        )
    }

    @Test
    func `It should follow the session again once the account no longer lists the picked address`() async {
        // Given
        let sessionService = makeSessionService(addresses: ["alice", "bob"], selectedAddress: "alice")
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.sessionObserverCount == 1 }

        viewModel.selectedAddress = "bob"

        // When
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "carol"]))
        await wait { viewModel.addresses == ["alice", "carol"] }

        // Then
        #expect(
            viewModel.selectedAddress == "alice",
            "It should select the address of the session"
        )

        // When
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "bob", "carol"]))
        await wait { viewModel.addresses.count == 3 }

        // Then
        #expect(
            viewModel.selectedAddress == "alice",
            "It should not return to the address it stopped using"
        )

        // When
        await sessionService.setSelectedAddress("carol")
        await wait { viewModel.selectedAddress == "carol" }

        // Then
        #expect(
            viewModel.selectedAddress == "carol",
            "It should follow the address of the main window"
        )
    }

    @Test
    func `It should drop the picked address when signing out`() async {
        // Given
        let sessionService = makeSessionService(addresses: ["alice", "bob"], selectedAddress: "alice")
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.sessionObserverCount == 1 }

        viewModel.selectedAddress = "bob"

        // When
        await sessionService.clearSession()
        await wait { viewModel.addresses.isEmpty }

        // Then
        #expect(
            viewModel.selectedAddress.isEmpty,
            "It should have no selected address"
        )

        // When
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "bob"]))
        await sessionService.setSelectedAddress("alice")
        await wait { !viewModel.addresses.isEmpty }

        // Then
        #expect(
            viewModel.selectedAddress == "alice",
            "It should select the address of the new session"
        )
    }

    @Test
    func `It should add the PURL to the picked address after the session is broadcast again`() async {
        // Given
        let repository = PURLsRepositoryProtocolMock()
        let sessionService = makeSessionService(addresses: ["alice", "bob"], selectedAddress: "alice")
        let viewModel = makeViewModel(
            name: "blog",
            urlString: "https://example.com/blog",
            repository: repository,
            sessionService: sessionService
        )

        await wait { sessionService.sessionObserverCount == 1 }

        viewModel.selectedAddress = "bob"

        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "bob", "carol"]))
        await wait { viewModel.addresses.count == 3 }

        // When
        viewModel.addPURL()
        await wait { viewModel.shouldDismiss }

        // Then
        #expect(
            repository.calls == [
                .addPURL(address: "bob", name: "blog", url: "https://example.com/blog")
            ],
            "It should add the PURL with the picked address, not the one of the session"
        )
    }

    @Test
    func `It should disable submitting while there is no address`() async {
        // Given
        let sessionService = SessionServiceProtocolMock()
        let viewModel = makeViewModel(
            name: "blog",
            urlString: "https://example.com/blog",
            sessionService: sessionService
        )

        await wait { sessionService.sessionObserverCount == 1 }

        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting a complete form without a session"
        )

        // When
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "bob"]))
        await sessionService.setSelectedAddress("alice")
        await wait { !viewModel.addresses.isEmpty }

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting after signing in"
        )

        // When
        viewModel.selectedAddress = "bob"
        await sessionService.clearSession()
        await wait { viewModel.addresses.isEmpty }

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting after signing out, even with a picked address"
        )
    }

    @Test
    func `It should submit to the address selected when submitting`() async {
        // Given
        let repository = PURLsRepositoryProtocolMock()
        let viewModel = makeViewModel(
            name: "blog",
            urlString: "https://example.com/blog",
            repository: repository,
            sessionService: makeSessionService(addresses: ["alice", "bob"], selectedAddress: "alice")
        )

        // When
        viewModel.addPURL()
        viewModel.selectedAddress = "bob"
        await wait { viewModel.shouldDismiss }

        // Then
        #expect(
            repository.calls == [
                .addPURL(address: "alice", name: "blog", url: "https://example.com/blog")
            ],
            "It should ignore an address picked after submitting"
        )
    }
}

// swiftlint:enable identifier_name
