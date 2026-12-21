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

import AuthSessionServiceInterface
import AuthSessionServiceTestSupport
import SessionServiceInterface
import SessionServiceTestSupport
import Testing
@testable import Wordwrap

@MainActor
struct WordwrapAppViewModelTests {

    @Test
    func `It should have the session address as soon as it is created`() {
        // When
        let viewModel = WordwrapAppViewModel(
            authSessionService: AuthSessionServiceMother.makeAuthSessionService(),
            sessionService: SessionServiceProtocolMock(address: .address(current: "alice")),
            repository: WordwrapRepositoryMother.makeWordwrapRepository(count: 0)
        )

        // Then
        #expect(
            viewModel.address == .address(current: "alice"),
            "It should not wait for the observation stream"
        )
        #expect(
            !viewModel.disableAddButton,
            "It should enable adding entries when an address is set"
        )
        #expect(
            !viewModel.isLoading,
            "It should not be loading"
        )
    }

    @Test
    func `It should disable adding entries without an address`() {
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
            "It should disable adding entries"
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
            "It should enable adding entries"
        )
    }

    @Test
    func `It should disable adding entries when the session ends`() async {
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
            "It should disable adding entries"
        )
    }

    @Test
    func `It should be loading while fetching the entries`() async {
        // Given
        let repository = WordwrapRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.fetchEntries()
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            viewModel.isLoading,
            "It should be loading while the fetch is in flight"
        )
        #expect(
            repository.calls == [.fetchEntries],
            "It should fetch the entries from the repository"
        )

        repository.resumeSuspendedCalls()
        await wait { !viewModel.isLoading }

        #expect(
            !viewModel.isLoading,
            "It should stop loading once the fetch finishes"
        )
    }

    @Test
    func `It should fetch the entries when refreshed`() async {
        // Given
        let repository = WordwrapRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.refresh()
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.fetchEntries],
            "It should fetch the entries from the repository"
        )
    }

    @Test
    func `It should stop loading when fetching fails`() async {
        // Given
        let repository = WordwrapRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)

        viewModel.fetchEntries()
        await wait { viewModel.isLoading }

        // When
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isLoading }

        // Then
        #expect(
            !viewModel.isLoading,
            "It should swallow the error and stop loading"
        )
    }

    @Test
    func `It should be deallocated while it is still observing the session`() async {
        // Given
        let sessionService = SessionServiceProtocolMock(address: .notSet)
        weak var weakViewModel: WordwrapAppViewModel?

        do {
            let viewModel = makeViewModel(sessionService: sessionService)
            weakViewModel = viewModel

            await wait { sessionService.addressObserverCount == 1 }

            await sessionService.setSelectedAddress("alice")
            await wait { viewModel.address == .address(current: "alice") }

            #expect(
                viewModel.address == .address(current: "alice"),
                "It should receive the address from the session"
            )
        }

        // When
        await wait { weakViewModel == nil }

        // Then
        #expect(
            weakViewModel == nil,
            "It should not be kept alive by its observation task"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        sessionService: SessionServiceProtocolMock = SessionServiceProtocolMock(address: .address(current: "alice")),
        repository: WordwrapRepositoryProtocolMock = WordwrapRepositoryProtocolMock()
    ) -> WordwrapAppViewModel {
        WordwrapAppViewModel(
            authSessionService: AuthSessionServiceProtocolMock(),
            sessionService: sessionService,
            repository: repository
        )
    }
}

// swiftlint:enable identifier_name
