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
    func `It should not fetch a catalogue that is already stored`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let sessionService = SessionServiceProtocolMock()
        let viewModel = makeViewModel(charmID: "tea", repository: repository, sessionService: sessionService)

        // When
        viewModel.fetchMissingCatalogue()
        viewModel.updateCatalogue(makeCatalogue())
        viewModel.fetchMissingCatalogue()

        await signIn(sessionService)
        await wait { viewModel.selectedAddress == "alice" }

        viewModel.recipient = "bob"
        viewModel.giveCharm()
        await wait { viewModel.shouldDismiss }

        // Then
        #expect(
            repository.calls == [makeGiveCall(charmID: "tea")],
            "It should send nothing but the charm, whether the picker opens or the user signs in"
        )
    }

    @Test
    func `It should not fetch before it knows whether a catalogue is stored`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.fetchMissingCatalogue()
        await settle()

        // Then
        #expect(
            repository.calls.isEmpty,
            "It should wait for the stored catalogue"
        )
    }

    @Test
    func `It should fetch a missing catalogue once and resolve the prefilled charm`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(charmID: "tea", repository: repository)

        // When
        viewModel.updateCatalogue([])
        viewModel.fetchMissingCatalogue()
        await wait { !repository.calls.isEmpty }

        viewModel.fetchMissingCatalogue()
        repository.resumeSuspendedCalls()
        await settle()

        // Then
        #expect(
            repository.calls == [.fetchCatalogue],
            "It should not fetch again when the picker opens during the fetch"
        )

        // When
        viewModel.updateCatalogue(makeCatalogue())

        // Then
        #expect(
            viewModel.charm?.id == "tea",
            "It should choose the prefilled charm once the catalogue arrives"
        )
    }

    @Test
    func `It should fetch again when the picker opens after a failed fetch`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock(shouldFail: true)
        let viewModel = makeViewModel(repository: repository)

        viewModel.updateCatalogue([])
        await wait { repository.calls.count == 1 }
        await settle()

        #expect(
            repository.calls == [.fetchCatalogue],
            "It should not retry on its own"
        )

        // When
        viewModel.fetchMissingCatalogue()
        await wait { repository.calls.count == 2 }

        // Then
        #expect(
            repository.calls == [.fetchCatalogue, .fetchCatalogue],
            "It should retry when the picker opens"
        )
    }

    @Test
    func `It should fetch once the user signs in`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let sessionService = SessionServiceProtocolMock()
        let viewModel = makeViewModel(repository: repository, sessionService: sessionService)

        await wait { sessionService.sessionObserverCount == 1 }

        // When
        viewModel.updateCatalogue([])
        viewModel.fetchMissingCatalogue()
        await settle()

        // Then
        #expect(
            repository.calls.isEmpty,
            "It should not fetch while signed out"
        )

        // When
        await signIn(sessionService)
        await wait { !repository.calls.isEmpty }

        await sessionService.setSelectedAddress("alice")
        await settle()

        // Then
        #expect(
            repository.calls == [.fetchCatalogue],
            "It should fetch once, ignoring repeated broadcasts"
        )
    }

    @Test(arguments: [nil, "coffee"] as [String?])
    func `It should bring the charm back after signing out and in`(
        laterChoice: String?
    ) async {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let sessionService = makeSessionService(addresses: ["alice"], selectedAddress: "alice")
        let viewModel = makeViewModel(charmID: "tea", repository: repository, sessionService: sessionService)

        await wait { sessionService.sessionObserverCount == 1 }
        viewModel.updateCatalogue(makeCatalogue())

        // When
        await sessionService.clearSession()
        await wait { viewModel.selectedAddress.isEmpty }
        viewModel.updateCatalogue([])

        // Then
        #expect(
            viewModel.charm == nil && repository.calls.isEmpty,
            "It should have no charm and fetch nothing while signed out"
        )

        // When
        await signIn(sessionService)
        await wait { !repository.calls.isEmpty }

        viewModel.updateCatalogue(makeCatalogue())

        // Then
        #expect(
            viewModel.charm?.id == "tea" && repository.calls == [.fetchCatalogue],
            "It should choose the same charm once the catalogue is back"
        )

        // When
        if let laterChoice {
            viewModel.chooseCharm(id: laterChoice)
        }
        viewModel.updateCatalogue([])
        viewModel.updateCatalogue(makeCatalogue())

        // Then
        #expect(
            viewModel.charm?.id == laterChoice ?? "tea",
            "It should bring back the latest choice"
        )
    }

    @Test
    func `It should not bring back a charm that can no longer be given`() {
        // Given
        let viewModel = makeViewModel(charmID: "tea")

        viewModel.updateCatalogue(makeCatalogue())

        // When
        viewModel.updateCatalogue([])
        viewModel.updateCatalogue([CharmItem(charm: .make("tea", isGiveable: false))])

        // Then
        #expect(
            viewModel.charm == nil,
            "It should count as no charm chosen"
        )
    }

    @Test
    func `It should fetch again when the user signs back in during a fetch`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock(suspendsCalls: true)
        let sessionService = makeSessionService(addresses: ["alice"], selectedAddress: "alice")
        let viewModel = makeViewModel(repository: repository, sessionService: sessionService)

        await wait { sessionService.sessionObserverCount == 1 }
        viewModel.updateCatalogue([])
        await wait { !repository.calls.isEmpty }

        // When
        await sessionService.clearSession()
        await wait { viewModel.selectedAddress.isEmpty }
        await signIn(sessionService)
        await wait { viewModel.selectedAddress == "alice" }
        await settle()

        // Then
        #expect(
            repository.calls == [.fetchCatalogue],
            "It should not run two fetches at once"
        )

        // When
        repository.resumeSuspendedCalls()
        await wait { repository.calls.count == 2 }
        await settle()

        // Then
        #expect(
            repository.calls == [.fetchCatalogue, .fetchCatalogue],
            "It should fetch once more, because the first response may belong to the old session"
        )
    }

    @Test
    func `It should fetch again when the catalogue is cleared during a fetch`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)

        viewModel.updateCatalogue([])
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.updateCatalogue(makeCatalogue())
        viewModel.updateCatalogue([])
        repository.resumeSuspendedCalls()
        await wait { repository.calls.count == 2 }

        // Then
        #expect(
            repository.calls == [.fetchCatalogue, .fetchCatalogue],
            "It should fetch the catalogue that was cleared"
        )
    }

    // MARK: - Private

    private func signIn(
        _ sessionService: SessionServiceProtocolMock
    ) async {
        await sessionService.setCurrentAccount(makeAccount(addresses: ["alice"]))
        await sessionService.setSelectedAddress("alice")
    }

    private func settle() async {
        for _ in 0..<100 {
            await Task.yield()
        }
    }
}

// swiftlint:enable identifier_name
