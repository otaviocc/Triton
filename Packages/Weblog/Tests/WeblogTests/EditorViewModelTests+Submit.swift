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

extension EditorViewModelTests {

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

    @Test
    func `It should ignore a second submit while the entry is being published`() async {
        // Given
        let repository = WeblogRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(body: "Hello", repository: repository)

        viewModel.publishWeblogEntry()
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.body = "Again"
        viewModel.publishWeblogEntry()
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        let firstCall = makeCall(body: "Hello")
        let retryCall = makeCall(body: "Retry")

        viewModel.body = "Retry"
        viewModel.publishWeblogEntry()
        await wait { repository.calls.contains(retryCall) }

        // Then
        #expect(
            repository.calls == [firstCall, retryCall],
            "It should publish once while a publish is in flight and accept the retry once it has failed"
        )
    }

    @Test
    func `It should ignore a submit after the entry has been published`() async {
        // Given
        let repository = WeblogRepositoryProtocolMock()
        let viewModel = makeViewModel(body: "Hello", repository: repository)

        viewModel.publishWeblogEntry()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // When
        viewModel.body = "Again"
        viewModel.publishWeblogEntry()
        let isSubmittingAgain = viewModel.isSubmitting
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            !isSubmittingAgain,
            "It should not start publishing again"
        )
        #expect(
            repository.calls == [makeCall(body: "Hello")],
            "It should have published the entry only once"
        )
    }

    @Test
    func `It should dismiss when the refetch fails after a successful publish`() async {
        // Given
        let networkService = WeblogNetworkServiceProtocolMock(failingMethods: [.fetchWeblogEntries])
        let viewModel = makeViewModel(
            body: "Hello",
            repository: makeRepository(networkService: networkService)
        )

        // When
        viewModel.publishWeblogEntry()
        await wait { networkService.calls.count == 2 && !viewModel.isSubmitting }

        // Then
        #expect(
            networkService.calls == [
                .createWeblogEntry(
                    address: "alice",
                    content: "Hello",
                    status: "live",
                    tags: [],
                    date: Date(timeIntervalSince1970: 0)
                ),
                .fetchWeblogEntries(address: "alice")
            ],
            "It should have published the entry before the refetch failed"
        )
        #expect(
            viewModel.shouldDismiss,
            "It should dismiss because the entry was published"
        )
    }
}

// MARK: - Private

private extension EditorViewModelTests {

    func makeCall(
        body: String
    ) -> WeblogRepositoryProtocolMock.Call {
        .createOrUpdateEntry(
            address: "alice",
            entryID: nil,
            body: body,
            status: "live",
            tags: [],
            date: Date(timeIntervalSince1970: 0)
        )
    }
}

private extension WeblogRepositoryProtocolMock.Call {

    var status: String? {
        guard case let .createOrUpdateEntry(_, _, _, status, _, _) = self else { return nil }

        return status
    }
}

// swiftlint:enable identifier_name
