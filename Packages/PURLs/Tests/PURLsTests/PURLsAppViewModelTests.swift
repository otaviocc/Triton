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
@testable import PURLs

@MainActor
struct PURLsAppViewModelTests {

    @Test
    func `It should have the session address as soon as it is created`() {
        // When
        let viewModel = makeViewModel(
            sessionService: SessionServiceProtocolMock(address: .address(current: "alice"))
        )

        // Then
        #expect(
            viewModel.address == .address(current: "alice"),
            "It should not wait for the observation stream"
        )
        #expect(
            !viewModel.disableAddButton,
            "It should enable adding PURLs when an address is set"
        )
        #expect(
            !viewModel.isLoading,
            "It should not be loading"
        )
    }

    @Test
    func `It should disable adding PURLs without an address`() {
        // When
        let viewModel = makeViewModel(
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // Then
        #expect(
            viewModel.address == .notSet,
            "It should have no address"
        )
        #expect(
            viewModel.disableAddButton,
            "It should disable adding PURLs"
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
        #expect(
            !viewModel.disableAddButton,
            "It should enable adding PURLs"
        )
    }

    @Test
    func `It should disable adding PURLs when the address is cleared`() async {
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
        #expect(
            viewModel.disableAddButton,
            "It should disable adding PURLs"
        )
    }

    @Test
    func `It should be loading while fetching the PURLs`() async {
        // Given
        let repository = PURLsRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.fetchPURLs()
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            viewModel.isLoading,
            "It should be loading while the fetch is in flight"
        )
        #expect(
            repository.calls == [.fetchPURLs],
            "It should fetch the PURLs from the repository"
        )

        repository.resumeSuspendedCalls()
        await wait { !viewModel.isLoading }

        #expect(
            !viewModel.isLoading,
            "It should stop loading once the fetch finishes"
        )
    }

    @Test
    func `It should fetch the PURLs when refreshed`() async {
        // Given
        let repository = PURLsRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.refresh()
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.fetchPURLs],
            "It should fetch the PURLs from the repository"
        )
    }

    @Test
    func `It should stop loading when fetching fails`() async {
        // Given
        let repository = PURLsRepositoryProtocolMock(failingMethods: [.fetchPURLs], suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)

        viewModel.fetchPURLs()
        await wait { viewModel.isLoading }

        // When
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isLoading }

        // Then
        #expect(
            !viewModel.isLoading,
            "It should stop loading after the failed fetch"
        )
        #expect(
            viewModel.address == .address(current: "alice") && !viewModel.disableAddButton,
            "It should keep the address and leave adding PURLs enabled"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        sessionService: SessionServiceProtocolMock = SessionServiceProtocolMock(address: .address(current: "alice")),
        repository: PURLsRepositoryProtocolMock = PURLsRepositoryProtocolMock()
    ) -> PURLsAppViewModel {
        PURLsAppViewModel(
            authSessionService: AuthSessionServiceProtocolMock(),
            sessionService: sessionService,
            repository: repository
        )
    }
}

// swiftlint:enable identifier_name
