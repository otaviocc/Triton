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

import SessionServiceInterface
import SessionServiceTestSupport
import Testing
@testable import Account

@MainActor
struct AccountDetailsViewModelTests {

    @Test(
        arguments: [
            (.address(current: "alice"), "alice"),
            (.notSet, nil)
        ] as [(Address, String?)]
    )
    func `It should have the session address as soon as it is created`(
        address: Address,
        selectedAddress: String?
    ) {
        // When
        let viewModel = makeViewModel(
            sessionService: SessionServiceProtocolMock(address: address)
        )

        // Then
        #expect(
            viewModel.selectedAddress == selectedAddress,
            "It should read the address snapshot without waiting for the observation stream"
        )
    }

    @Test
    func `It should follow the address changes of the session`() async {
        // Given
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.activeAddressObserverCount == 1 }

        // When
        await sessionService.setSelectedAddress("bob")
        await wait { viewModel.selectedAddress == "bob" }

        // Then
        #expect(
            viewModel.selectedAddress == "bob",
            "It should select the address the session reports after subscribing"
        )
    }

    @Test
    func `It should clear the selected address when the session is cleared`() async {
        // Given
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.activeAddressObserverCount == 1 }

        // When
        await sessionService.clearSession()
        await wait { viewModel.selectedAddress == nil }

        // Then
        #expect(
            viewModel.selectedAddress == nil,
            "It should clear the address the session reported when subscribing"
        )
    }

    @Test
    func `It should ask the session to select an address`() async {
        // Given
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.activeAddressObserverCount == 1 }

        // When
        viewModel.selectAddress("bob")
        await wait { viewModel.selectedAddress == "bob" }

        // Then
        #expect(
            sessionService.selectedAddresses == ["bob"],
            "It should pass the chosen address to the session exactly once"
        )
    }

    @Test
    func `It should not be kept alive by its observation task`() async {
        // Given
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        weak var weakViewModel: AccountDetailsViewModel?

        do {
            let viewModel = makeViewModel(sessionService: sessionService)
            weakViewModel = viewModel

            await wait { sessionService.activeAddressObserverCount == 1 }

            #expect(
                sessionService.activeAddressObserverCount == 1,
                "It should be observing the address"
            )
        }

        // When
        await wait { weakViewModel == nil }

        // Then
        #expect(
            weakViewModel == nil,
            "It should deallocate while observing the address"
        )

        await wait { sessionService.activeAddressObserverCount == 0 }

        #expect(
            sessionService.activeAddressObserverCount == 0,
            "It should stop observing the address once deallocated"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        sessionService: SessionServiceProtocolMock
    ) -> AccountDetailsViewModel {
        AccountDetailsViewModel(
            sessionService: sessionService
        )
    }
}

// swiftlint:enable identifier_name
