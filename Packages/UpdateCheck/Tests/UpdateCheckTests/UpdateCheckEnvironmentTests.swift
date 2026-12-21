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
import MicroClientTestSupport
import Testing
import UpdateCheckNetworkService
import UpdateCheckRepository
@testable import UpdateCheck

@MainActor
struct UpdateCheckEnvironmentTests {

    @Test
    func `It should fetch the latest release once for every view model it creates`() async {
        // Given
        let networkService = UpdateCheckNetworkServiceProtocolMock(
            release: ReleaseResponse(version: "v1.9.0", url: .releaseURL)
        )
        let networkServiceFactory = UpdateCheckNetworkServiceFactoryProtocolMock(
            networkService: networkService
        )
        let environment = makeEnvironment(networkServiceFactory: networkServiceFactory)
        let first = environment.viewModelFactory.makeUpdateAvailableViewModel()
        let second = environment.viewModelFactory.makeUpdateAvailableViewModel()

        // When
        await first.checkForUpdate()
        await second.checkForUpdate()

        // Then
        #expect(
            networkServiceFactory.calls == [.makeUpdateCheckNetworkService],
            "It should ask the network service factory once, for the one shared repository"
        )
        #expect(
            networkService.calls == [.fetchLatestRelease],
            "It should share one repository, so the release is fetched once per launch"
        )
        #expect(
            first.availableUpdate == AvailableUpdate(version: "1.9.0", url: .releaseURL)
                && second.availableUpdate == first.availableUpdate,
            "It should give both view models the same update"
        )
    }

    // MARK: - Private

    private func makeEnvironment(
        networkServiceFactory: UpdateCheckNetworkServiceFactoryProtocolMock
    ) -> UpdateCheckEnvironment {
        UpdateCheckEnvironment(
            networkServiceFactory: networkServiceFactory,
            repositoryFactory: UpdateCheckRepositoryFactory(),
            networkClient: NetworkClientProtocolMock(),
            currentVersion: "1.8.0"
        )
    }
}

// MARK: - Private

private extension URL {

    static let releaseURL = URL(string: "https://github.com/otaviocc/Triton/releases/tag/v1.9.0")!
}

// swiftlint:enable identifier_name
