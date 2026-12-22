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
import CharmsPersistenceService
import CharmsRepository
import ClipboardServiceTestSupport
import MicroClientTestSupport
import SessionServiceTestSupport
import Testing
@testable import Charms

@MainActor
struct CharmsEnvironmentTests {

    @Test
    func `It should share one repository between every view model it creates`() async {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let networkServiceFactory = CharmsNetworkServiceFactoryProtocolMock(networkService: networkService)
        let environment = makeEnvironment(networkServiceFactory: networkServiceFactory)
        let first = environment.viewModelFactory.makeCharmodexViewModel()
        let second = environment.viewModelFactory.makeCharmodexViewModel()

        // When
        await first.fetchArtwork(charmID: "coffee")
        await second.fetchArtwork(charmID: "coffee")

        // Then
        #expect(
            networkServiceFactory.calls == [.makeCharmsNetworkService],
            "It should ask the network service factory once, for the one shared repository"
        )
        #expect(
            networkService.calls == [.fetchArtwork(charmID: "coffee")],
            "It should share one repository, so the artwork is requested once"
        )
    }

    // MARK: - Private

    private func makeEnvironment(
        networkServiceFactory: CharmsNetworkServiceFactoryProtocolMock
    ) -> CharmsEnvironment {
        let authSessionService = AuthSessionServiceProtocolMock()

        return CharmsEnvironment(
            networkServiceFactory: networkServiceFactory,
            persistenceServiceFactory: CharmsPersistenceServiceFactoryProtocolMock(
                persistenceService: CharmsPersistenceServiceFactory().makeCharmsPersistenceService(
                    inMemory: true,
                    authSessionService: authSessionService
                )
            ),
            repositoryFactory: CharmsRepositoryFactory(),
            networkClient: NetworkClientProtocolMock(),
            authSessionService: authSessionService,
            sessionService: SessionServiceProtocolMock(),
            clipboardService: ClipboardServiceProtocolMock()
        )
    }
}

// swiftlint:enable identifier_name
