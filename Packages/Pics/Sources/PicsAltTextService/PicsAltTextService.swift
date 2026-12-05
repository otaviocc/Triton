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

import CoreGraphics
import Foundation
import FoundationModels

/// A service that writes alt text for a picture with the on-device language model.
public protocol PicsAltTextServiceProtocol: Sendable {

    /// Whether this device can generate alt text right now.
    var isAvailable: Bool { get }

    /// Describes the given image in one or two sentences.
    ///
    /// - Throws: `PicsAltTextServiceError.unavailable` when the device has no model, or the model's own error.
    func makeAltText(
        for image: CGImage
    ) async throws -> String
}

/// The errors thrown by the alt text service itself.
public enum PicsAltTextServiceError: Error {

    case unavailable
    case emptyResponse
}

@available(macOS 27.0, iOS 27.0, *)
struct PicsAltTextService: PicsAltTextServiceProtocol {

    // MARK: - Nested types

    @Generable
    struct AltText {

        @Guide(description: "One or two plain sentences of alt text, most important detail first.")
        var text: String
    }

    // MARK: - Properties

    private static let instructions = """
    You write alt text for images on a blog or photoblog, for readers who use screen readers.
    Write one or two short, plain sentences. Put the most important thing first.
    Describe only what is visible. If unsure what something is, describe it in general terms.
    Don't name people, brands or places unless the name is written in the image.
    If the image has readable text that matters, include it exactly, in quotes.
    For screenshots, charts or code, say what it shows and its main point.
    Mention the kind of image (photo, screenshot, drawing) only when it matters.
    Start directly with the subject, for example: A tabby cat asleep on a stack of books by a window.
    """

    var isAvailable: Bool {
        let model = SystemLanguageModel.default

        return model.isAvailable && model.capabilities.contains(.vision)
    }

    // MARK: - Public

    func makeAltText(
        for image: CGImage
    ) async throws -> String {
        guard isAvailable else {
            throw PicsAltTextServiceError.unavailable
        }

        let session = LanguageModelSession(
            instructions: Self.instructions
        )

        let response = try await session.respond(
            generating: AltText.self
        ) {
            Attachment(image)
        }

        let text = response.content.text
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !text.isEmpty else {
            throw PicsAltTextServiceError.emptyResponse
        }

        return text
    }
}

struct UnavailablePicsAltTextService: PicsAltTextServiceProtocol {

    // MARK: - Properties

    let isAvailable = false

    // MARK: - Public

    func makeAltText(
        for image: CGImage
    ) async throws -> String {
        throw PicsAltTextServiceError.unavailable
    }
}
