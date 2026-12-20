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
@testable import Wordwrap

@MainActor
struct EditEntryViewModelTests {

    @Test(
        arguments: [(true, false, false), (false, true, false), (false, false, true)]
    )
    func `It should start with the values of the entry`(
        isPublished: Bool,
        allowsReplies: Bool,
        isCrossPostedToMastodon: Bool
    ) {
        // When
        let viewModel = makeViewModel(
            isPublished: isPublished,
            allowsReplies: allowsReplies,
            isCrossPostedToMastodon: isCrossPostedToMastodon
        )

        // Then
        #expect(
            viewModel.entry == "2026-11-26_093015",
            "It should keep the identifier of the entry"
        )
        #expect(
            viewModel.created == Date(timeIntervalSince1970: 1_792_682_067),
            "It should keep the creation date of the entry"
        )
        #expect(
            viewModel.text == "Hello, Wordwrap!",
            "It should prefill the text of the entry"
        )
        #expect(
            viewModel.isPublished == isPublished,
            "It should prefill the published flag of the entry"
        )
        #expect(
            viewModel.allowsReplies == allowsReplies,
            "It should prefill the replies flag of the entry"
        )
        #expect(
            viewModel.crossPostsToMastodon == isCrossPostedToMastodon,
            "It should prefill the Mastodon flag with whether the entry is cross-posted"
        )
        #expect(
            !viewModel.isSubmitDisabled && !viewModel.isSubmitting && !viewModel.shouldDismiss,
            "It should be ready to submit, neither submitting nor dismissed"
        )
    }

    @Test(
        arguments: ["", " ", "\n\t "]
    )
    func `It should disable submitting blank text`(
        text: String
    ) {
        // When
        let viewModel = makeViewModel(text: text)

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should require text that is not only whitespace"
        )
    }

    @Test
    func `It should update the submit state as the text changes`() {
        // Given
        let viewModel = makeViewModel()

        // When
        viewModel.text = "   "

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting when the text becomes blank"
        )

        // When
        viewModel.text = "Edited"

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting once there is text again"
        )
    }

    @Test(
        arguments: [(true, false, false), (false, true, false), (false, false, true)]
    )
    func `It should update the entry and dismiss`(
        isPublished: Bool,
        allowsReplies: Bool,
        crossPostsToMastodon: Bool
    ) async {
        // Given
        let repository = WordwrapRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(
            isPublished: !isPublished,
            allowsReplies: !allowsReplies,
            isCrossPostedToMastodon: !crossPostsToMastodon,
            repository: repository
        )

        viewModel.text = "Edited entry"
        viewModel.isPublished = isPublished
        viewModel.allowsReplies = allowsReplies
        viewModel.crossPostsToMastodon = crossPostsToMastodon

        // When
        viewModel.publishEntry()

        // Then
        #expect(
            viewModel.isSubmitting && viewModel.isSubmitDisabled,
            "It should be submitting, with submitting disabled, while the entry is being updated"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [
                .updateEntry(
                    address: "alice",
                    entry: "2026-11-26_093015",
                    text: "Edited entry",
                    isPublished: isPublished,
                    allowsReplies: allowsReplies,
                    crossPostsToMastodon: crossPostsToMastodon
                )
            ],
            "It should update the entry of the address with the edited text and flags"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the entry is updated"
        )

        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        #expect(
            viewModel.shouldDismiss,
            "It should dismiss once the entry is updated"
        )
        #expect(
            !viewModel.isSubmitting && !viewModel.isSubmitDisabled,
            "It should stop submitting and enable submitting again"
        )
    }

    @Test(
        arguments: [false, true]
    )
    func `It should leave the Mastodon flag out when it did not change`(
        isCrossPostedToMastodon: Bool
    ) async {
        // Given
        let repository = WordwrapRepositoryProtocolMock()
        let viewModel = makeViewModel(
            isCrossPostedToMastodon: isCrossPostedToMastodon,
            repository: repository
        )

        // When
        viewModel.publishEntry()
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [
                .updateEntry(
                    address: "alice",
                    entry: "2026-11-26_093015",
                    text: "Hello, Wordwrap!",
                    isPublished: true,
                    allowsReplies: false,
                    crossPostsToMastodon: nil
                )
            ],
            "It should send nil for the Mastodon flag so an existing Mastodon post is left untouched"
        )
    }

    @Test
    func `It should stay open when updating the entry fails`() async {
        // Given
        let repository = WordwrapRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)

        viewModel.text = "Edited entry"
        viewModel.publishEntry()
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
            viewModel.text == "Edited entry",
            "It should keep what the user typed"
        )
    }
}

// MARK: - Builders

extension EditEntryViewModelTests {

    func makeViewModel(
        text: String = "Hello, Wordwrap!",
        isPublished: Bool = true,
        allowsReplies: Bool = false,
        isCrossPostedToMastodon: Bool = false,
        repository: WordwrapRepositoryProtocolMock = WordwrapRepositoryProtocolMock()
    ) -> EditEntryViewModel {
        EditEntryViewModel(
            address: "alice",
            entry: "2026-11-26_093015",
            created: Date(timeIntervalSince1970: 1_792_682_067),
            text: text,
            isPublished: isPublished,
            allowsReplies: allowsReplies,
            isCrossPostedToMastodon: isCrossPostedToMastodon,
            repository: repository
        )
    }

    func makeUpdateCall(
        text: String
    ) -> WordwrapRepositoryProtocolMock.Call {
        .updateEntry(
            address: "alice",
            entry: "2026-11-26_093015",
            text: text,
            isPublished: true,
            allowsReplies: false,
            crossPostsToMastodon: nil
        )
    }
}

// swiftlint:enable identifier_name
