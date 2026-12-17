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

import ClipboardService
import Foundation
import StatusPersistenceService
import StatusRepository

@MainActor
final class StatusListViewModel {

    // MARK: - Properties

    private let repository: any StatusRepositoryProtocol
    private let clipboardService: ClipboardServiceProtocol
    private var attributedMessages: [String: AttributedString] = [:]

    // MARK: - Lifecycle

    init(
        repository: any StatusRepositoryProtocol,
        clipboardService: ClipboardServiceProtocol
    ) {
        self.repository = repository
        self.clipboardService = clipboardService
    }

    // MARK: - Public

    /// Parses the inline Markdown of a status once, so that links render
    /// without treating the message as a localization key.
    func attributedMessage(
        for status: Status
    ) -> AttributedString {
        let content = status.content

        if let attributedMessage = attributedMessages[content] {
            return attributedMessage
        }

        let parsedMessage = try? AttributedString(
            markdown: content,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        )
        let attributedMessage = parsedMessage ?? AttributedString(content)

        attributedMessages[content] = attributedMessage

        return attributedMessage
    }

    func muteAddress(
        of status: Status
    ) {
        let address = status.username.trimmingCharacters(in: .whitespacesAndNewlines)

        Task { [repository] in
            try? await repository.muteAddress(address: address)
        }
    }

    func copyStatusURLToClipboard(
        of status: Status
    ) {
        clipboardService.copy(status.statusURL.absoluteString)
    }

    func copyReplyURLToClipboard(
        of status: Status
    ) {
        guard let replyURL = status.externalURL else { return }

        clipboardService.copy(replyURL.absoluteString)
    }
}
