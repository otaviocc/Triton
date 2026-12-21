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

import AuthSessionServiceTestSupport
import SessionServiceInterface
import SessionServiceTestSupport
import Testing
@testable import Webpage

@MainActor
struct WebpageAppViewModelTests {

    @Test(
        arguments: [Address.address(current: "alice"), .notSet]
    )
    func `It should have the session address as soon as it is created`(
        address: Address
    ) {
        // When
        let viewModel = makeViewModel(
            sessionService: SessionServiceProtocolMock(address: address)
        )

        // Then
        #expect(
            viewModel.address == address,
            "It should not wait for the observation stream"
        )
        #expect(
            !viewModel.isLoading,
            "It should not be loading"
        )
    }

    @Test
    func `It should follow the address changes of the session`() async {
        // Given
        let sessionService = SessionServiceProtocolMock(address: .notSet)
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.addressObserverCount == 1 }

        // When
        await sessionService.setSelectedAddress("bob")
        await wait { viewModel.address == .address(current: "bob") }

        // Then
        #expect(
            viewModel.address == .address(current: "bob"),
            "It should update the address"
        )
    }

    @Test
    func `It should clear the address when the session ends`() async {
        // Given
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let viewModel = makeViewModel(sessionService: sessionService)

        await wait { sessionService.addressObserverCount == 1 }

        // When
        await sessionService.clearSession()
        await wait { viewModel.address == .notSet }

        // Then
        #expect(
            viewModel.address == .notSet,
            "It should clear the address"
        )
    }

    @Test
    func `It should be loading while fetching the webpage`() async {
        // Given
        let repository = WebpageRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.fetchWebpage()
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            viewModel.isLoading,
            "It should be loading while the fetch is in flight"
        )
        #expect(
            repository.calls == [.fetchWebpage],
            "It should fetch the webpage from the repository"
        )

        repository.resumeSuspendedCalls()
        await wait { !viewModel.isLoading }

        #expect(
            !viewModel.isLoading,
            "It should stop loading once the fetch finishes"
        )
    }

    @Test
    func `It should fetch the webpage when refreshed`() async {
        // Given
        let repository = WebpageRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.refresh()
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.fetchWebpage],
            "It should fetch the webpage from the repository"
        )
    }

    @Test
    func `It should stop loading when fetching fails`() async {
        // Given
        let repository = WebpageRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)

        viewModel.fetchWebpage()
        await wait { viewModel.isLoading }

        // When
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isLoading }

        // Then
        #expect(
            !viewModel.isLoading,
            "It should stop loading after the failed fetch"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        sessionService: SessionServiceProtocolMock = SessionServiceProtocolMock(address: .address(current: "alice")),
        repository: WebpageRepositoryProtocolMock = WebpageRepositoryProtocolMock()
    ) -> WebpageAppViewModel {
        WebpageAppViewModel(
            authSessionService: AuthSessionServiceProtocolMock(),
            sessionService: sessionService,
            repository: repository
        )
    }
}

// swiftlint:enable identifier_name
