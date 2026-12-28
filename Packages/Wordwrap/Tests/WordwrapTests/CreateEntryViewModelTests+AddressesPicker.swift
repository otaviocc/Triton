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
@testable import Wordwrap

extension CreateEntryViewModelTests {

    @Test
    func `It should hide the addresses picker when the only address is the selected one`() {
        // When
        let viewModel = makeViewModel(
            sessionService: makeSessionService(addresses: ["alice"], selectedAddress: "alice")
        )

        // Then
        #expect(
            !viewModel.showAddressesPicker,
            "It should have no other address to pick"
        )
    }

    @Test
    func `It should show the addresses picker when there are several addresses`() {
        // When
        let viewModel = makeViewModel(
            sessionService: makeSessionService(addresses: ["alice", "bob"], selectedAddress: "alice")
        )

        // Then
        #expect(
            viewModel.showAddressesPicker,
            "It should offer the other address"
        )
    }

    @Test
    func `It should show the addresses picker when the only address is not the selected one`() {
        // When
        let viewModel = makeViewModel(
            sessionService: makeSessionService(addresses: ["alice"], selectedAddress: "bob")
        )

        // Then
        #expect(
            viewModel.showAddressesPicker,
            "It should offer the address of the account"
        )
    }

    @Test
    func `It should update the addresses picker when the account gains or loses an address`() async {
        // Given
        let sessionService = makeSessionService(addresses: ["alice"], selectedAddress: "alice")
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.sessionObserverCount == 1 }

        // When
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice", "bob"]))
        await wait { viewModel.addresses == ["alice", "bob"] }

        // Then
        #expect(
            viewModel.showAddressesPicker,
            "It should show the picker once there is another address"
        )

        // When
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice"]))
        await wait { viewModel.addresses == ["alice"] }

        // Then
        #expect(
            !viewModel.showAddressesPicker,
            "It should hide the picker once only the selected address is left"
        )
    }
}

// swiftlint:enable identifier_name
