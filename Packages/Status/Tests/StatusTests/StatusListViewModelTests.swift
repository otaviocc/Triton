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

import ClipboardServiceTestSupport
import Foundation
import StatusPersistenceService
import Testing
@testable import Status

@MainActor
struct StatusListViewModelTests {

    @Test
    func `It should render the inline Markdown of the content`() {
        // Given
        let viewModel = makeViewModel()

        // When
        let message = viewModel.attributedMessage(
            for: makeStatus(content: "Shipping **today**\nfor real")
        )

        // Then
        #expect(
            String(message.characters) == "Shipping today\nfor real",
            "It should drop the Markdown markers and preserve the line break"
        )
        #expect(
            message.runs.contains { run in
                run.inlinePresentationIntent == .stronglyEmphasized
                    && String(message[run.range].characters) == "today"
            },
            "It should emphasise the bold text"
        )
    }

    @Test
    func `It should mute the trimmed address of the status`() async {
        // Given
        let repository = StatusRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.muteAddress(of: makeStatus(username: "  alice\n"))
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.muteAddress(address: "alice")],
            "It should mute the username without surrounding whitespace"
        )
    }

    @Test
    func `It should copy the status URL`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copyStatusURLToClipboard(of: makeStatus())

        // Then
        #expect(
            clipboardService.copiedStrings == ["https://alice.status.lol/status-1"],
            "It should copy the status.lol address of the status"
        )
    }

    @Test
    func `It should copy the reply URL`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copyReplyURLToClipboard(
            of: makeStatus(externalURL: URL(string: "https://social.example/@alice/1"))
        )

        // Then
        #expect(
            clipboardService.copiedStrings == ["https://social.example/@alice/1"],
            "It should copy the external URL of the status"
        )
    }

    @Test
    func `It should copy nothing when the status has no reply URL`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copyReplyURLToClipboard(of: makeStatus(externalURL: nil))

        // Then
        #expect(
            clipboardService.copiedStrings.isEmpty,
            "It should leave the clipboard untouched"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        repository: StatusRepositoryProtocolMock = StatusRepositoryProtocolMock(),
        clipboardService: ClipboardServiceProtocolMock = ClipboardServiceProtocolMock()
    ) -> StatusListViewModel {
        StatusListViewModel(
            repository: repository,
            clipboardService: clipboardService
        )
    }

    private func makeStatus(
        username: String = "alice",
        content: String = "Shipping",
        externalURL: URL? = nil
    ) -> Status {
        Status(
            username: username,
            statusID: "status-1",
            timestamp: 1_700_000_000,
            icon: "🚀",
            content: content,
            externalURL: externalURL
        )
    }
}

// swiftlint:enable identifier_name
