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

import CharmsPersistenceService
import SessionServiceInterface
import SessionServiceTestSupport
import Testing
@testable import Charms

@MainActor
struct CharmsAppViewModelTests {

    // MARK: - Tests

    @Test(arguments: [Address.notSet, .address(current: "alice")])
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
            viewModel.disableAddButton == (address == .notSet),
            "It should disable giving a charm while signed out"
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

        // When
        await sessionService.clearSession()
        await wait { viewModel.address == .notSet }

        // Then
        #expect(
            viewModel.address == .notSet,
            "It should clear the address when the session ends"
        )
    }

    @Test(arguments: [true, false])
    func `It should fetch only the charm case, ignoring failures`(
        shouldFail: Bool
    ) async {
        // Given
        let repository = CharmsRepositoryProtocolMock(shouldFail: shouldFail)
        let viewModel = makeViewModel(repository: repository)

        // When
        await viewModel.fetchCharmCase()

        // Then
        #expect(
            repository.calls == [.fetchCharmCase],
            "It should fetch the charm case once"
        )
    }

    @Test(arguments: [true, false])
    func `It should be loading while it refreshes the charm case and the catalogue`(
        shouldFail: Bool
    ) async {
        // Given
        let repository = CharmsRepositoryProtocolMock(shouldFail: shouldFail, suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.refresh()
        viewModel.refresh()
        await wait { repository.calls.count == 2 }

        // Then
        #expect(
            viewModel.isLoading,
            "It should be loading while the requests are in flight"
        )
        #expect(
            viewModel.refreshCount == 0,
            "It should not count a refresh that has not finished"
        )

        // When
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isLoading }

        // Then
        #expect(
            !viewModel.isLoading,
            "It should stop loading once both requests finish, even when they fail"
        )
        #expect(
            repository.calls.count == 2 && Set(repository.calls) == [.fetchCharmCase, .fetchCatalogue],
            "It should ignore a refresh while another one is in flight"
        )
        #expect(
            viewModel.refreshCount == 1,
            "It should count the refresh once it finishes, even when it fails, so that artwork is retried"
        )
    }

    @Test(arguments: [CharmsRepositoryProtocolMock.Call.fetchCharmCase, .fetchCatalogue])
    func `It should count a refresh that partly fails`(
        failingCall: CharmsRepositoryProtocolMock.Call
    ) async {
        // Given
        let viewModel = makeViewModel(
            repository: CharmsRepositoryProtocolMock(failingCalls: [failingCall])
        )

        // When
        viewModel.refresh()
        await wait { !viewModel.isLoading }

        // Then
        #expect(
            viewModel.refreshCount == 1,
            "It should let artwork be retried when one of the requests fails"
        )
    }

    @Test
    func `It should read the settings`() {
        // Given
        let viewModel = makeViewModel()
        let settings = CharmCaseSettings(address: "alice", isPublic: true, showsSentCharms: true)

        // Then
        #expect(
            viewModel[isPublicIn: settings] && viewModel[showsSentCharmsIn: settings],
            "It should return the stored values"
        )
        #expect(
            !viewModel[isPublicIn: nil] && !viewModel[showsSentCharmsIn: nil],
            "It should be off until the settings are loaded"
        )
    }

    @Test
    func `It should update only the setting that changed`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)
        let settings = CharmCaseSettings(address: "alice", isPublic: true, showsSentCharms: false)

        // When
        viewModel[isPublicIn: settings] = false
        await wait { repository.calls.count == 1 }

        viewModel[showsSentCharmsIn: settings] = true
        await wait { repository.calls.count == 2 }

        // Then
        #expect(
            repository.calls == [
                .updateSettings(address: "alice", isPublic: false, showsSentCharms: nil),
                .updateSettings(address: "alice", isPublic: nil, showsSentCharms: true)
            ],
            "It should leave the other setting unchanged"
        )
    }

    @Test
    func `It should not update settings that are not loaded`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel[isPublicIn: nil] = true
        viewModel[showsSentCharmsIn: nil] = true
        await viewModel.fetchCharmCase()

        // Then
        #expect(
            repository.calls == [.fetchCharmCase],
            "It should send nothing for the missing settings"
        )
    }

    @Test
    func `It should be deallocated while it is still observing the session`() async {
        // Given
        let sessionService = SessionServiceProtocolMock(address: .notSet)
        weak var weakViewModel: CharmsAppViewModel?

        do {
            let viewModel = makeViewModel(sessionService: sessionService)
            weakViewModel = viewModel

            await wait { sessionService.addressObserverCount == 1 }

            await sessionService.setSelectedAddress("alice")
            await wait { viewModel.address == .address(current: "alice") }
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
        repository: CharmsRepositoryProtocolMock = CharmsRepositoryProtocolMock()
    ) -> CharmsAppViewModel {
        CharmsAppViewModel(
            sessionService: sessionService,
            repository: repository
        )
    }
}

// swiftlint:enable identifier_name
