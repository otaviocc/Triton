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
@testable import Charms

@MainActor
struct GiveCharmViewModelTests {

    // MARK: - Tests

    @Test
    func `It should start empty by default`() {
        // Given
        let viewModel = makeViewModel()

        // When
        viewModel.updateCatalogue(makeCatalogue())

        // Then
        #expect(
            viewModel.charm == nil && viewModel.recipient.isEmpty && viewModel.note.isEmpty,
            "It should prefill nothing"
        )
        #expect(
            !viewModel.isNotePrivate && viewModel.errorMessage == nil,
            "It should start with a public note and no error"
        )
        #expect(
            !viewModel.isSubmitting && !viewModel.shouldDismiss && viewModel.isSubmitDisabled,
            "It should wait for input"
        )
    }

    @Test
    func `It should prefill the charm and the recipient`() {
        // Given
        let viewModel = makeViewModel(charmID: "tea", recipient: "bob")

        #expect(
            viewModel.charm == nil && viewModel.isSubmitDisabled,
            "It should wait for the catalogue"
        )

        // When
        viewModel.updateCatalogue(makeCatalogue())

        // Then
        #expect(
            viewModel.charm?.id == "tea" && viewModel.recipient == "bob",
            "It should choose the charm once the catalogue lists it"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting prefilled input"
        )
    }

    @Test(arguments: ["unknown", "early"])
    func `It should not choose a charm that is unknown or not giveable`(
        charmID: String
    ) {
        // Given
        let viewModel = makeViewModel(charmID: charmID, recipient: "bob")

        // When
        viewModel.updateCatalogue(makeCatalogue())

        // Then
        #expect(
            viewModel.charm == nil,
            "It should count as no charm chosen"
        )
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting without a charm"
        )
    }

    @Test
    func `It should offer only the giveable charms`() {
        // Given
        let viewModel = makeViewModel()

        // When
        viewModel.updateCatalogue(makeCatalogue())

        // Then
        #expect(
            viewModel.charms.map(\.id) == ["coffee", "tea"],
            "It should leave out the charms that members cannot give"
        )
    }

    @Test
    func `It should choose another charm and follow the catalogue`() {
        // Given
        let viewModel = makeViewModel(charmID: "coffee", recipient: "bob")

        viewModel.updateCatalogue(makeCatalogue())

        // When
        viewModel.chooseCharm(id: "tea")

        // Then
        #expect(
            viewModel.charm?.id == "tea" && !viewModel.isSubmitDisabled,
            "It should replace the prefilled charm"
        )

        // When
        viewModel.updateCatalogue([CharmItem(charm: .make("tea", name: "Renamed"))])

        // Then
        #expect(
            viewModel.charm?.name == "Renamed",
            "It should keep the choice and update its content"
        )

        // When
        viewModel.updateCatalogue([CharmItem(charm: .make("tea", isGiveable: false))])

        // Then
        #expect(
            viewModel.charm == nil && viewModel.isSubmitDisabled,
            "It should drop a charm that can no longer be given"
        )
    }

    @Test(arguments: ["", " \n", "@", " @ "])
    func `It should disable submitting without a recipient`(
        recipient: String
    ) {
        // Given
        let viewModel = makeReadyViewModel()

        // When
        viewModel.recipient = recipient

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should require more than spaces and an at sign"
        )

        // When
        viewModel.recipient = "bob"

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting once there is a recipient"
        )
    }

    @Test
    func `It should disable submitting without an address`() {
        // Given
        let viewModel = makeViewModel(
            charmID: "coffee",
            recipient: "bob",
            sessionService: SessionServiceProtocolMock()
        )

        // When
        viewModel.updateCatalogue(makeCatalogue())

        // Then
        #expect(
            viewModel.charm != nil && viewModel.isSubmitDisabled,
            "It should require an address to give the charm from"
        )
    }
}

// MARK: - Builders

extension GiveCharmViewModelTests {

    func makeViewModel(
        charmID: String? = nil,
        recipient: String = "",
        repository: CharmsRepositoryProtocolMock = CharmsRepositoryProtocolMock(),
        sessionService: SessionServiceProtocolMock? = nil
    ) -> GiveCharmViewModel {
        GiveCharmViewModel(
            charmID: charmID,
            recipient: recipient,
            repository: repository,
            sessionService: sessionService ?? makeSessionService(addresses: ["alice"], selectedAddress: "alice")
        )
    }

    func makeReadyViewModel(
        recipient: String = "bob",
        repository: CharmsRepositoryProtocolMock = CharmsRepositoryProtocolMock(),
        sessionService: SessionServiceProtocolMock? = nil
    ) -> GiveCharmViewModel {
        let viewModel = makeViewModel(
            charmID: "coffee",
            recipient: recipient,
            repository: repository,
            sessionService: sessionService
        )

        viewModel.updateCatalogue(makeCatalogue())

        return viewModel
    }

    func makeCatalogue() -> [CharmItem] {
        [
            CharmItem(charm: .make("coffee")),
            CharmItem(charm: .make("early", isGiveable: false)),
            CharmItem(charm: .make("tea"))
        ]
    }

    func makeSessionService(
        addresses: [String],
        selectedAddress: String
    ) -> SessionServiceProtocolMock {
        SessionServiceProtocolMock(
            account: .account(current: makeAccount(addresses: addresses)),
            address: .address(current: selectedAddress)
        )
    }

    func makeAccount(
        addresses: [String]
    ) -> CurrentAccount {
        CurrentAccount(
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
    }

    func makeGiveCall(
        address: String = "alice",
        charmID: String = "coffee",
        recipient: String = "bob",
        note: String? = nil,
        isNotePrivate: Bool = false
    ) -> CharmsRepositoryProtocolMock.Call {
        .giveCharm(
            address: address,
            charmID: charmID,
            recipient: recipient,
            note: note,
            isNotePrivate: isNotePrivate
        )
    }
}

// swiftlint:enable identifier_name
