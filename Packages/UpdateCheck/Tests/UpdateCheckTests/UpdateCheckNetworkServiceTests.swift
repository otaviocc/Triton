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
import MicroClient
import MicroClientTestSupport
import Testing
import UpdateCheckNetworkService

struct UpdateCheckNetworkServiceTests {

    @Test
    func `It should fetch the latest release of Triton and map the tag and the release page`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .latestRelease: makeReleaseData(
                    tagName: "v1.9.0",
                    htmlURL: "https://github.com/otaviocc/Triton/releases/tag/v1.9.0"
                )
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let release = try await networkService.fetchLatestRelease()

        // Then
        #expect(
            await networkClient.requests == [
                .init(method: .get, path: "/repos/otaviocc/Triton/releases/latest", body: nil)
            ],
            "It should send one GET for the latest release of otaviocc/Triton without a body"
        )
        #expect(
            release.version == "v1.9.0",
            "It should map the release tag to the version"
        )
        #expect(
            release.url == URL(string: "https://github.com/otaviocc/Triton/releases/tag/v1.9.0"),
            "It should map the release page to the URL"
        )
    }

    @Test
    func `It should throw when the request fails`() async {
        // Given
        let networkClient = NetworkClientProtocolMock(
            failingEndpoints: [.latestRelease]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let fetch = { try await networkService.fetchLatestRelease() }

        // Then
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await fetch()
        }
    }

    // MARK: - Private

    private func makeNetworkService(
        networkClient: NetworkClientProtocolMock
    ) -> any UpdateCheckNetworkServiceProtocol {
        UpdateCheckNetworkServiceFactory().makeUpdateCheckNetworkService(
            networkClient: networkClient
        )
    }

    private func makeReleaseData(
        tagName: String,
        htmlURL: String
    ) -> Data {
        let response: [String: Any] = [
            "tag_name": tagName,
            "name": "Triton \(tagName)",
            "html_url": htmlURL
        ]

        return (try? JSONSerialization.data(withJSONObject: response)) ?? Data()
    }
}

// MARK: - Private

private extension NetworkClientProtocolMock.Endpoint {

    static let latestRelease = Self(method: .get, path: "/repos/otaviocc/Triton/releases/latest")
}

// swiftlint:enable identifier_name
