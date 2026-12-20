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

import Testing
@testable import Pastebin

extension CreatePasteViewModelTests {

    @Test
    func `It should post the paste to the selected address and dismiss`() async {
        // Given
        let repository = PastebinRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(
            repository: repository,
            sessionService: makeSessionService(addresses: ["alice", "bob"], selectedAddress: "bob")
        )

        viewModel.title = "notes"
        viewModel.content = "Notes"
        viewModel.isListed = true

        // When
        viewModel.postPaste()

        // Then
        #expect(
            viewModel.isSubmitting,
            "It should be submitting while the paste is being posted"
        )
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting while the paste is being posted"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [
                .createOrUpdatePaste(address: "bob", title: "notes", content: "Notes", isListed: true)
            ],
            "It should post the paste with the selected address, title, content and listed flag"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the paste is posted"
        )

        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        #expect(
            viewModel.shouldDismiss,
            "It should dismiss once the paste is posted"
        )
        #expect(
            !viewModel.isSubmitting && !viewModel.isSubmitDisabled,
            "It should enable submitting again"
        )
    }

    @Test
    func `It should ignore a second submit while the paste is being posted`() async {
        // Given
        let repository = PastebinRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)

        viewModel.title = "notes"
        viewModel.content = "Notes"
        viewModel.postPaste()
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.postPaste()
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        let firstCall = PastebinRepositoryProtocolMock.Call.createOrUpdatePaste(
            address: "alice",
            title: "notes",
            content: "Notes",
            isListed: false
        )
        let nextCall = PastebinRepositoryProtocolMock.Call.createOrUpdatePaste(
            address: "alice",
            title: "todo",
            content: "Notes",
            isListed: false
        )

        viewModel.title = "todo"
        viewModel.postPaste()
        await wait { repository.calls.contains(nextCall) }

        // Then
        #expect(
            repository.calls == [firstCall, nextCall],
            "It should post the paste once while it is in flight and accept the next submit once it has failed"
        )
    }

    @Test
    func `It should ignore a submit after the paste is posted`() async {
        // Given
        let repository = PastebinRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        viewModel.title = "notes"
        viewModel.content = "Notes"
        viewModel.postPaste()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // When
        viewModel.title = "todo"
        viewModel.postPaste()
        let isSubmittingAgain = viewModel.isSubmitting
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            !isSubmittingAgain,
            "It should not start submitting again"
        )
        #expect(
            repository.calls == [
                .createOrUpdatePaste(address: "alice", title: "notes", content: "Notes", isListed: false)
            ],
            "It should post the paste only once"
        )
    }

    @Test
    func `It should stay open when posting the paste fails`() async {
        // Given
        let repository = PastebinRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)

        viewModel.title = "notes"
        viewModel.content = "Notes"
        viewModel.postPaste()
        await wait { !repository.calls.isEmpty }

        // When
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting again so the user can retry"
        )
        #expect(
            viewModel.title == "notes" && viewModel.content == "Notes",
            "It should keep what the user typed"
        )
    }
}

// swiftlint:enable identifier_name
