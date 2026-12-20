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

import UpdateCheckNetworkService

/// Tells whether a newer release than the running version of Triton exists.
public protocol UpdateCheckRepositoryProtocol: Sendable {

    /// Returns the newer release, or `nil` when the running version is current; checks GitHub at most once.
    func checkForUpdate() async throws -> AvailableUpdate?
}

actor UpdateCheckRepository: UpdateCheckRepositoryProtocol {

    // MARK: - Properties

    private let networkService: any UpdateCheckNetworkServiceProtocol
    private let currentVersion: String
    private var check: Task<AvailableUpdate?, any Error>?

    // MARK: - Lifecycle

    init(
        networkService: any UpdateCheckNetworkServiceProtocol,
        currentVersion: String
    ) {
        self.networkService = networkService
        self.currentVersion = currentVersion
    }

    // MARK: - Public

    func checkForUpdate() async throws -> AvailableUpdate? {
        if let check {
            return try await check.value
        }

        let check = Task { [networkService, currentVersion] in
            let release = try await networkService.fetchLatestRelease()

            guard
                let latest = ReleaseVersion(release.version),
                let current = ReleaseVersion(currentVersion),
                latest > current
            else {
                return AvailableUpdate?.none
            }

            return AvailableUpdate(
                version: latest.description,
                url: release.url
            )
        }

        self.check = check

        return try await check.value
    }
}
