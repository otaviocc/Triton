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
@testable import Charms

extension GiveCharmViewModelTests {

    @Test
    func `It should take the addresses from the session snapshot`() {
        // When
        let viewModel = makeViewModel(
            sessionService: makeSessionService(addresses: ["alice", "carol"], selectedAddress: "carol")
        )

        // Then
        #expect(
            viewModel.addresses == ["alice", "carol"] && viewModel.selectedAddress == "carol",
            "It should list every address and select the one of the session"
        )
        #expect(
            viewModel.showAddressesPicker,
            "It should show the addresses picker"
        )
    }

    @Test(arguments: [nil, []] as [[String]?])
    func `It should have no addresses without a session or when the account has none`(
        addresses: [String]?
    ) {
        // When
        let viewModel = makeViewModel(
            sessionService: addresses.map { makeSessionService(addresses: $0, selectedAddress: "alice") }
                ?? SessionServiceProtocolMock()
        )

        // Then
        #expect(
            viewModel.addresses.isEmpty && viewModel.selectedAddress.isEmpty,
            "It should have nothing to select"
        )
        #expect(
            !viewModel.showAddressesPicker,
            "It should hide the addresses picker"
        )
    }

    @Test
    func `It should follow the session until an address is picked`() async {
        // Given
        let sessionService = makeSessionService(addresses: ["alice", "carol"], selectedAddress: "alice")
        let viewModel = makeReadyViewModel(sessionService: sessionService)

        await wait { sessionService.sessionObserverCount == 1 }

        // When
        await sessionService.setSelectedAddress("carol")
        await wait { viewModel.selectedAddress == "carol" }

        // Then
        #expect(
            viewModel.selectedAddress == "carol" && !viewModel.isSubmitDisabled,
            "It should select the new address"
        )

        // When
        await sessionService.clearSession()
        await wait { viewModel.addresses.isEmpty }

        // Then
        #expect(
            viewModel.selectedAddress.isEmpty && viewModel.isSubmitDisabled,
            "It should disable submitting when the session ends"
        )
    }

    @Test
    func `It should keep the picked address while the account lists it`() async {
        // Given
        let sessionService = makeSessionService(addresses: ["alice", "carol", "dave"], selectedAddress: "alice")
        let viewModel = makeReadyViewModel(sessionService: sessionService)

        await wait { sessionService.sessionObserverCount == 1 }

        viewModel.selectedAddress = "carol"

        // When
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "carol", "dave"]))
        await sessionService.setSelectedAddress("dave")
        await sessionService.setCurrentAccount(makeAccount(addresses: ["carol", "dave"]))
        await wait { viewModel.addresses == ["carol", "dave"] }

        // Then
        #expect(
            viewModel.selectedAddress == "carol",
            "It should ignore repeated broadcasts and the address of the main window"
        )

        // When
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "dave"]))
        await wait { viewModel.addresses == ["alice", "dave"] }

        // Then
        #expect(
            viewModel.selectedAddress == "dave",
            "It should follow the session once the account no longer lists the address"
        )

        // When
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "carol", "dave"]))
        await wait { viewModel.addresses.count == 3 }

        // Then
        #expect(
            viewModel.selectedAddress == "dave",
            "It should not return to an address it stopped using"
        )
    }

    @Test
    func `It should follow the session again after signing out`() async {
        // Given
        let sessionService = makeSessionService(addresses: ["alice", "carol"], selectedAddress: "alice")
        let viewModel = makeReadyViewModel(sessionService: sessionService)

        await wait { sessionService.sessionObserverCount == 1 }

        viewModel.selectedAddress = "carol"

        // When
        await sessionService.clearSession()
        await wait { viewModel.addresses.isEmpty }

        // Then
        #expect(
            viewModel.selectedAddress.isEmpty && viewModel.isSubmitDisabled,
            "It should drop the picked address"
        )

        // When
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "carol"]))
        await sessionService.setSelectedAddress("alice")
        await wait { !viewModel.addresses.isEmpty }

        // Then
        #expect(
            viewModel.selectedAddress == "alice",
            "It should select the address of the new session"
        )
    }

    @Test
    func `It should give the charm from the address chosen in the picker`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let viewModel = makeReadyViewModel(
            repository: repository,
            sessionService: makeSessionService(addresses: ["alice", "carol"], selectedAddress: "alice")
        )

        // When
        viewModel.selectedAddress = "carol"
        viewModel.giveCharm()
        await wait { viewModel.shouldDismiss }

        // Then
        #expect(
            repository.calls == [makeGiveCall(address: "carol")],
            "It should not use the address of the session"
        )
    }

    @Test
    func `It should be deallocated while it is still observing the session`() async {
        // Given
        let sessionService = makeSessionService(addresses: ["alice"], selectedAddress: "alice")
        weak var weakViewModel: GiveCharmViewModel?

        do {
            let viewModel = makeViewModel(sessionService: sessionService)
            weakViewModel = viewModel

            await wait { sessionService.sessionObserverCount == 1 }
        }

        // When
        await wait { weakViewModel == nil }

        // Then
        #expect(
            weakViewModel == nil,
            "It should not be kept alive by its observation task"
        )
    }
}

// swiftlint:enable identifier_name
