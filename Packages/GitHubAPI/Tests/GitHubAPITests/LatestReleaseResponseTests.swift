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
@testable import GitHubAPI

struct LatestReleaseResponseTests {

    @Test
    func `It should decode a GitHub latest release payload`() throws {
        // Given
        let data = makeLatestReleaseData(name: #""Triton 1.2.0""#)

        // When
        let response = try JSONDecoder().decode(LatestReleaseResponse.self, from: data)

        // Then
        #expect(
            response.tagName == "v1.2.0",
            "It should decode the tag name from tag_name"
        )

        #expect(
            response.name == "Triton 1.2.0",
            "It should decode the release name"
        )

        #expect(
            response.htmlURL == URL(string: "https://github.com/otaviocc/Triton/releases/tag/v1.2.0"),
            "It should decode the release page URL from html_url"
        )
    }

    @Test
    func `It should decode a release without a name`() throws {
        // Given
        let data = makeLatestReleaseData(name: "null")

        // When
        let response = try JSONDecoder().decode(LatestReleaseResponse.self, from: data)

        // Then
        #expect(
            response.name == nil,
            "It should decode a null name as nil"
        )

        #expect(
            response.tagName == "v1.2.0",
            "It should still decode the tag name"
        )
    }

    // MARK: - Private

    private func makeLatestReleaseData(
        name: String
    ) -> Data {
        Data(
            #"""
            {
              "url": "https://api.github.com/repos/otaviocc/Triton/releases/1",
              "assets_url": "https://api.github.com/repos/otaviocc/Triton/releases/1/assets",
              "upload_url": "https://uploads.github.com/repos/otaviocc/Triton/releases/1/assets{?name,label}",
              "html_url": "https://github.com/otaviocc/Triton/releases/tag/v1.2.0",
              "id": 1,
              "author": {
                "login": "otaviocc",
                "id": 1,
                "type": "User",
                "site_admin": false
              },
              "node_id": "RE_kwDOAAAAAc4AAAAB",
              "tag_name": "v1.2.0",
              "target_commitish": "main",
              "name": \#(name),
              "draft": false,
              "immutable": false,
              "prerelease": false,
              "created_at": "2026-12-01T10:00:00Z",
              "updated_at": "2026-12-01T10:05:00Z",
              "published_at": "2026-12-01T10:05:00Z",
              "assets": [
                {
                  "id": 1,
                  "name": "Triton.zip",
                  "content_type": "application/zip",
                  "state": "uploaded",
                  "size": 1024,
                  "download_count": 3,
                  "browser_download_url": "https://github.com/otaviocc/Triton/releases/download/v1.2.0/Triton.zip"
                }
              ],
              "tarball_url": "https://api.github.com/repos/otaviocc/Triton/tarball/v1.2.0",
              "zipball_url": "https://api.github.com/repos/otaviocc/Triton/zipball/v1.2.0",
              "body": "Bug fixes and improvements."
            }
            """#.utf8
        )
    }
}

// swiftlint:enable identifier_name
