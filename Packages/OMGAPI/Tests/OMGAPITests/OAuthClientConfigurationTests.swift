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

import OMGAPI
import Testing

struct OAuthClientConfigurationTests {

    @Test(arguments: [
        ("omg://authenticate", "omg"),
        ("Triton://authenticate", "Triton"),
        ("", nil),
        ("authenticate", nil)
    ] as [(String, String?)])
    func `It should take the redirect scheme from the redirect URI`(
        redirectURI: String,
        expectedScheme: String?
    ) {
        // Given
        let configuration = OAuthClientConfiguration(
            id: "client-id",
            secret: "client-secret",
            redirectURI: redirectURI
        )

        // When
        let scheme = configuration.redirectScheme

        // Then
        #expect(
            scheme == expectedScheme,
            "It should return the scheme as written, or nil when the redirect URI has none"
        )
    }
}

// swiftlint:enable identifier_name
