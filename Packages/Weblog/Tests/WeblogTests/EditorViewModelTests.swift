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
@testable import Weblog

@MainActor
struct EditorViewModelTests {

    @Test
    func `It should take its initial state from its arguments`() {
        // Given
        let date = Date(timeIntervalSince1970: 1_700_000_000)

        // When
        let viewModel = makeViewModel(
            body: "Hello",
            date: date,
            entryID: "abc",
            status: .draft,
            tags: ["swift", "ios"]
        )

        // Then
        #expect(
            viewModel.body == "Hello" && viewModel.date == date && viewModel.entryID == "abc",
            "It should keep the body, date and entry ID"
        )
        #expect(
            viewModel.status == .draft,
            "It should keep the status"
        )
        #expect(
            viewModel.tagsViewModel.tags == ["swift", "ios"],
            "It should hand the tags to the tags view model"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting a body with text"
        )
        #expect(
            !viewModel.isTextEditorDisabled && !viewModel.shouldShowProgress && !viewModel.shouldDismiss,
            "It should be idle"
        )
    }

    @Test(arguments: ["", "   ", "\n\t "])
    func `It should disable submitting a blank body`(
        body: String
    ) {
        // When
        let viewModel = makeViewModel(body: body)

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should require a body with text"
        )
    }

    @Test
    func `It should update the submit state as the body changes`() {
        // Given
        let viewModel = makeViewModel(body: "")

        // When
        viewModel.body = "Hello"

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting once the body has text"
        )

        // When
        viewModel.body = "  "

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting once the body is blank again"
        )
    }

    @Test
    func `It should publish the entry and dismiss`() async {
        // Given
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let repository = WeblogRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(
            body: "Hello",
            date: date,
            entryID: "abc",
            status: .unlisted,
            tags: ["swift"],
            repository: repository
        )

        viewModel.tagsViewModel.addTag("ios")

        // When
        viewModel.publishWeblogEntry()
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [
                .createOrUpdateEntry(
                    address: "alice",
                    entryID: "abc",
                    body: "Hello",
                    status: "Unlisted",
                    tags: ["swift", "ios"],
                    date: date
                )
            ],
            "It should save the entry with the address, ID, body, status, current tags and date"
        )
        #expect(
            viewModel.isSubmitDisabled && viewModel.isTextEditorDisabled && viewModel.shouldShowProgress,
            "It should disable submitting and editing and show progress while the entry is being saved"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the entry is saved"
        )

        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        #expect(
            viewModel.shouldDismiss,
            "It should dismiss once the entry is saved"
        )
        #expect(
            !viewModel.isSubmitDisabled && !viewModel.isTextEditorDisabled && !viewModel.shouldShowProgress,
            "It should be idle again"
        )
    }

    @Test
    func `It should publish a new entry without an ID`() async {
        // Given
        let repository = WeblogRepositoryProtocolMock()
        let viewModel = makeViewModel(entryID: nil, repository: repository)

        // When
        viewModel.publishWeblogEntry()
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [
                .createOrUpdateEntry(
                    address: "alice",
                    entryID: nil,
                    body: "Hello",
                    status: "live",
                    tags: [],
                    date: Date(timeIntervalSince1970: 0)
                )
            ],
            "It should save the entry without an ID so the repository creates it"
        )
    }

    @Test(
        arguments: [
            (WeblogEntryStatus.draft, "Draft"),
            (.live, "live"),
            (.liveRSSOnly, "Feed Only"),
            (.liveWebOnly, "Web Only"),
            (.unlisted, "Unlisted")
        ]
    )
    func `It should send the raw value of the status`(
        status: WeblogEntryStatus,
        rawValue: String
    ) async {
        // Given
        let repository = WeblogRepositoryProtocolMock()
        let viewModel = makeViewModel(status: status, repository: repository)

        // When
        viewModel.publishWeblogEntry()
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls.map(\.status) == [rawValue],
            "It should send the status as its raw value"
        )
    }

    @Test
    func `It should stay open when publishing fails`() async {
        // Given
        let repository = WeblogRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(body: "Hello", repository: repository)

        viewModel.publishWeblogEntry()
        await wait { viewModel.isSubmitDisabled && !repository.calls.isEmpty }

        // When
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitDisabled }

        // Then
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss"
        )
        #expect(
            !viewModel.isSubmitDisabled && !viewModel.isTextEditorDisabled && !viewModel.shouldShowProgress,
            "It should be idle again so the user can retry"
        )
        #expect(
            viewModel.body == "Hello",
            "It should keep what the user typed"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        body: String = "Hello",
        date: Date = Date(timeIntervalSince1970: 0),
        entryID: String? = nil,
        status: WeblogEntryStatus = .live,
        tags: [String] = [],
        repository: WeblogRepositoryProtocolMock = WeblogRepositoryProtocolMock()
    ) -> EditorViewModel {
        EditorViewModel(
            address: "alice",
            body: body,
            date: date,
            entryID: entryID,
            status: status,
            tags: tags,
            repository: repository
        )
    }
}

// MARK: - Private

private extension WeblogRepositoryProtocolMock.Call {

    var status: String? {
        guard case let .createOrUpdateEntry(_, _, _, status, _, _) = self else { return nil }

        return status
    }
}

// swiftlint:enable identifier_name
