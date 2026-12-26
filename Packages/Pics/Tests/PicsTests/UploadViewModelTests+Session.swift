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
import SessionServiceTestSupport
import Testing
@testable import Pics

extension UploadViewModelTests {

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
            viewModel.addresses.isEmpty && viewModel.selectedAddress.isEmpty,
            "It should have no addresses and no selected address"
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
    func `It should upload the picture to the picked address after the session is broadcast again`() async {
        // Given
        let repository = PicsRepositoryProtocolMock()
        let sessionService = makeSessionService(addresses: ["alice", "bob"], selectedAddress: "alice")
        let viewModel = makeViewModel(
            repository: repository,
            sessionService: sessionService
        )

        await wait { sessionService.sessionObserverCount == 1 }

        viewModel.imageData = Data([0x01])
        viewModel.caption = "Sunset"
        viewModel.selectedAddress = "bob"

        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "bob", "carol"]))
        await wait { viewModel.addresses.count == 3 }

        // When
        viewModel.uploadPicture()
        await wait { viewModel.shouldDismiss }

        // Then
        #expect(
            repository.calls == [
                .uploadPicture(
                    address: "bob",
                    data: Data([0x01]),
                    caption: "Sunset",
                    alt: "",
                    isHidden: false,
                    tags: []
                ),
                .fetchAddressPictures(address: "bob")
            ],
            "It should upload the picture and refetch the pictures with the picked address, not the one of the session"
        )
    }

    @Test
    func `It should disable submitting while there is no address`() async {
        // Given
        let sessionService = SessionServiceProtocolMock()
        let viewModel = makeViewModel(sessionService: sessionService)

        viewModel.imageData = Data([0x01])
        viewModel.caption = "Sunset"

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
        let repository = PicsRepositoryProtocolMock()
        let viewModel = makeViewModel(
            repository: repository,
            sessionService: makeSessionService(addresses: ["alice", "bob"], selectedAddress: "alice")
        )

        viewModel.imageData = Data([0x01])
        viewModel.caption = "Sunset"

        // When
        viewModel.uploadPicture()
        viewModel.selectedAddress = "bob"
        await wait { viewModel.shouldDismiss }

        // Then
        #expect(
            repository.calls == [
                .uploadPicture(
                    address: "alice",
                    data: Data([0x01]),
                    caption: "Sunset",
                    alt: "",
                    isHidden: false,
                    tags: []
                ),
                .fetchAddressPictures(address: "alice")
            ],
            "It should ignore an address picked after submitting"
        )
    }
}

// swiftlint:enable identifier_name
