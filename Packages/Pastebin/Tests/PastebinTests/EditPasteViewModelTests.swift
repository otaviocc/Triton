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

@MainActor
struct EditPasteViewModelTests {

    @Test
    func `It should start with the paste it edits`() {
        // When
        let viewModel = makeViewModel(title: "notes", content: "Notes", isListed: true)

        // Then
        #expect(
            viewModel.title == "notes" && viewModel.content == "Notes",
            "It should start with the title and content of the paste"
        )
        #expect(
            viewModel.isListed,
            "It should start with the listed flag of the paste"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting a paste with content"
        )
        #expect(
            !viewModel.isSubmitting && !viewModel.shouldDismiss,
            "It should neither be submitting nor dismissing"
        )
    }

    @Test(
        arguments: ["", "   ", "\n\t"]
    )
    func `It should disable submitting a paste without content`(
        content: String
    ) {
        // When
        let viewModel = makeViewModel(content: content)

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should require content that is not only whitespace"
        )
    }

    @Test
    func `It should follow the content changes`() {
        // Given
        let viewModel = makeViewModel(content: "Notes")

        // When
        viewModel.content = "  "

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting once the content is cleared"
        )

        // When
        viewModel.content = "New notes"

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting once there is content again"
        )
    }

    @Test(
        arguments: ["", "   "]
    )
    func `It should not validate the title`(
        title: String
    ) {
        // When
        let viewModel = makeViewModel(title: title, content: "Notes")

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should only require content to submit"
        )
    }

    @Test
    func `It should publish the edited paste to its address and dismiss`() async {
        // Given
        let repository = PastebinRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(
            address: "bob",
            title: "notes",
            content: "Notes",
            isListed: false,
            repository: repository
        )

        viewModel.content = "New notes"
        viewModel.isListed = true

        // When
        viewModel.publishPaste()

        // Then
        #expect(
            viewModel.isSubmitting,
            "It should be submitting while the paste is being published"
        )
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting while the paste is being published"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [
                .createOrUpdatePaste(address: "bob", title: "notes", content: "New notes", isListed: true)
            ],
            "It should publish the paste with its address and title and the edited content and listed flag"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the paste is published"
        )

        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        #expect(
            viewModel.shouldDismiss,
            "It should dismiss once the paste is published"
        )
        #expect(
            !viewModel.isSubmitting && !viewModel.isSubmitDisabled,
            "It should enable submitting again"
        )
    }

    @Test
    func `It should ignore a second submit while the paste is being published`() async {
        // Given
        let repository = PastebinRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(content: "Notes", repository: repository)

        viewModel.publishPaste()
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.publishPaste()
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
            title: "notes",
            content: "New notes",
            isListed: false
        )

        viewModel.content = "New notes"
        viewModel.publishPaste()
        await wait { repository.calls.contains(nextCall) }

        // Then
        #expect(
            repository.calls == [firstCall, nextCall],
            "It should publish the paste once while it is in flight and accept the next submit once it has failed"
        )
    }

    @Test
    func `It should ignore a submit after the paste is published`() async {
        // Given
        let repository = PastebinRepositoryProtocolMock()
        let viewModel = makeViewModel(content: "Notes", repository: repository)

        viewModel.publishPaste()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // When
        viewModel.content = "New notes"
        viewModel.publishPaste()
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
            "It should publish the paste only once"
        )
    }

    @Test
    func `It should stay open when publishing the paste fails`() async {
        // Given
        let repository = PastebinRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(content: "Notes", repository: repository)

        viewModel.content = "New notes"
        viewModel.publishPaste()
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
            viewModel.content == "New notes",
            "It should keep what the user typed"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        address: String = "alice",
        title: String = "notes",
        content: String = "Notes",
        isListed: Bool = false,
        repository: PastebinRepositoryProtocolMock = PastebinRepositoryProtocolMock()
    ) -> EditPasteViewModel {
        EditPasteViewModel(
            address: address,
            title: title,
            content: content,
            isListed: isListed,
            repository: repository
        )
    }
}

// swiftlint:enable identifier_name
