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

import CoreGraphics
import Testing
@testable import PicsAltTextService

struct PicsAltTextServiceTests {

    @Test
    func `It should make the service that fits the running system`() {
        // When
        let service = PicsAltTextServiceFactory().makePicsAltTextService()

        // Then
        if #available(macOS 27.0, iOS 27.0, *) {
            #expect(
                service is PicsAltTextService,
                "It should use the on-device model where the system has it"
            )
        } else {
            #expect(
                service is UnavailablePicsAltTextService,
                "It should fall back to the unavailable service on older systems"
            )
        }
    }

    @Test
    func `It should report the unavailable service as unavailable`() {
        // When
        let service = UnavailablePicsAltTextService()

        // Then
        #expect(
            !service.isAvailable,
            "It should not offer alt text generation"
        )
    }

    @Test
    func `It should throw when the unavailable service is asked for alt text`() async throws {
        // Given
        let service = UnavailablePicsAltTextService()
        let image = try #require(makeImage())

        // When
        let generation = { try await service.makeAltText(for: image) }

        // Then
        await #expect(
            throws: PicsAltTextServiceError.unavailable,
            "It should throw the unavailable error instead of returning text"
        ) {
            try await generation()
        }
    }

    // MARK: - Private

    private func makeImage() -> CGImage? {
        let context = CGContext(
            data: nil,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )

        return context?.makeImage()
    }
}

// swiftlint:enable identifier_name
