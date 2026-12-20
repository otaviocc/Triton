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
import Testing
import UpdateCheckNetworkService
import UpdateCheckRepository

@MainActor
struct UpdateCheckRepositoryTests {

    @Test(arguments: [
        (currentVersion: "1.8.0", releaseVersion: "1.9.0", expectedVersion: "1.9.0"),
        (currentVersion: "1.9.0", releaseVersion: "1.9.1", expectedVersion: "1.9.1"),
        (currentVersion: "1.9.9", releaseVersion: "1.10.0", expectedVersion: "1.10.0"),
        (currentVersion: "1.9", releaseVersion: "1.9.1", expectedVersion: "1.9.1"),
        (currentVersion: "1.8.0", releaseVersion: "v1.9.0", expectedVersion: "1.9.0"),
        (currentVersion: "v1.8.0", releaseVersion: "2", expectedVersion: "2")
    ])
    func `It should return the release when it is newer than the running version`(
        currentVersion: String,
        releaseVersion: String,
        expectedVersion: String
    ) async throws {
        // Given
        let repository = makeRepository(
            networkService: makeNetworkService(version: releaseVersion),
            currentVersion: currentVersion
        )

        // When
        let update = try await repository.checkForUpdate()

        // Then
        #expect(
            update == AvailableUpdate(version: expectedVersion, url: .releaseURL),
            "It should return the release version without a leading v and its release page"
        )
    }

    @Test(arguments: [
        (currentVersion: "1.9.0", releaseVersion: "1.9.0"),
        (currentVersion: "1.9.0", releaseVersion: "1.8.9"),
        (currentVersion: "1.10.0", releaseVersion: "1.9.0"),
        (currentVersion: "1.9.0", releaseVersion: "1.9"),
        (currentVersion: "1.9", releaseVersion: "1.9.0"),
        (currentVersion: "1.9.0", releaseVersion: "v1.9.0"),
        (currentVersion: "1.9.0", releaseVersion: "nightly"),
        (currentVersion: "1.9.0", releaseVersion: "2.0.0-beta"),
        (currentVersion: "1.9.0", releaseVersion: "2..0"),
        (currentVersion: "1.9.0", releaseVersion: ""),
        (currentVersion: "development", releaseVersion: "2.0.0"),
        (currentVersion: "", releaseVersion: "2.0.0")
    ])
    func `It should return nil when the release is not newer or a version cannot be read`(
        currentVersion: String,
        releaseVersion: String
    ) async throws {
        // Given
        let repository = makeRepository(
            networkService: makeNetworkService(version: releaseVersion),
            currentVersion: currentVersion
        )

        // When
        let update = try await repository.checkForUpdate()

        // Then
        #expect(
            update == nil,
            "It should report no update"
        )
    }

    @Test
    func `It should fetch the latest release only once across repeated checks`() async throws {
        // Given
        let networkService = makeNetworkService(version: "1.9.0")
        let repository = makeRepository(networkService: networkService)

        // When
        let first = try await repository.checkForUpdate()
        let second = try await repository.checkForUpdate()
        let third = try await repository.checkForUpdate()

        // Then
        #expect(
            networkService.calls == [.fetchLatestRelease],
            "It should call the network service once"
        )
        #expect(
            first == AvailableUpdate(version: "1.9.0", url: .releaseURL) && second == first && third == first,
            "It should give every check the same result"
        )
    }

    @Test
    func `It should fetch the latest release only once across concurrent checks`() async throws {
        // Given
        let networkService = makeNetworkService(version: "1.9.0", suspendsCalls: true)
        let repository = makeRepository(networkService: networkService)

        // When
        let checks = (0..<5).map { _ in
            Task { try await repository.checkForUpdate() }
        }

        await wait { !networkService.calls.isEmpty }
        networkService.resumeSuspendedCalls()

        var updates: [AvailableUpdate?] = []
        for check in checks {
            try await updates.append(check.value)
        }

        // Then
        #expect(
            networkService.calls == [.fetchLatestRelease],
            "It should call the network service once while the first check is in flight"
        )
        #expect(
            updates == Array(repeating: AvailableUpdate(version: "1.9.0", url: .releaseURL), count: 5),
            "It should give every concurrent check the same result"
        )
    }

    @Test
    func `It should not retry after a failed check`() async {
        // Given
        let networkService = makeNetworkService(version: "1.9.0", failingMethods: [.fetchLatestRelease])
        let repository = makeRepository(networkService: networkService)

        await #expect(
            throws: UpdateCheckNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await repository.checkForUpdate()
        }

        networkService.stopFailing(.fetchLatestRelease)

        // When
        let check = { try await repository.checkForUpdate() }

        // Then
        await #expect(
            throws: UpdateCheckNetworkServiceProtocolMock.Failure.self,
            "It should give a later check the same error"
        ) {
            try await check()
        }
        #expect(
            networkService.calls == [.fetchLatestRelease],
            "It should not call the network service again"
        )
    }

    // MARK: - Private

    private func makeRepository(
        networkService: UpdateCheckNetworkServiceProtocolMock,
        currentVersion: String = "1.8.0"
    ) -> any UpdateCheckRepositoryProtocol {
        UpdateCheckRepositoryFactory().makeUpdateCheckRepository(
            networkService: networkService,
            currentVersion: currentVersion
        )
    }

    private func makeNetworkService(
        version: String,
        failingMethods: Set<UpdateCheckNetworkServiceProtocolMock.Method> = [],
        suspendsCalls: Bool = false
    ) -> UpdateCheckNetworkServiceProtocolMock {
        UpdateCheckNetworkServiceProtocolMock(
            release: ReleaseResponse(version: version, url: .releaseURL),
            failingMethods: failingMethods,
            suspendsCalls: suspendsCalls
        )
    }
}

// MARK: - Private

private extension URL {

    static let releaseURL = URL(string: "https://github.com/otaviocc/Triton/releases/latest")!
}

// swiftlint:enable identifier_name
