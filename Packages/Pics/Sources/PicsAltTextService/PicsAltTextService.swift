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
}

@available(macOS 27.0, iOS 27.0, *)
struct PicsAltTextService: PicsAltTextServiceProtocol {

    // MARK: - Properties

    private static let instructions = """
    You write alt text for pictures shared on the web, for people who can't see them. \
    Describe what is in the picture in one or two plain sentences. \
    Don't start with "Image of" or "Picture of". Don't use quotes, lists or markdown.
    """

    private static let prompt = "Write the alt text for this picture."

    var isAvailable: Bool {
        let model = SystemLanguageModel.default

        return model.isAvailable && model.capabilities.contains(.vision)
    }

    // MARK: - Public

    func makeAltText(
        for image: CGImage
    ) async throws -> String {
        let session = LanguageModelSession(
            instructions: Self.instructions
        )

        let response = try await session.respond {
            Self.prompt
            Attachment(image)
        }

        return response.content.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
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
