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
import SessionServiceInterface
import SessionServiceTestSupport
import Testing
@testable import Wordwrap

@MainActor
struct CreateEntryViewModelTests {

    @Test
    func `It should expose the text it was created with`() {
        // When
        let viewModel = CreateEntryViewModel(
            text: "Hello, Wordwrap!",
            repository: WordwrapRepositoryMother.makeWordwrapRepository(count: 0),
            sessionService: makeSessionService(addresses: ["alice"], selectedAddress: "alice")
        )

        // Then
        #expect(
            viewModel.text == "Hello, Wordwrap!",
            "It should prefill the text"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting prefilled text"
        )
    }

    @Test
    func `It should start with empty text by default`() {
        // When
        let viewModel = CreateEntryViewModel(
            repository: WordwrapRepositoryMother.makeWordwrapRepository(count: 0),
            sessionService: makeSessionService(addresses: ["alice"], selectedAddress: "alice")
        )

        // Then
        #expect(
            viewModel.text.isEmpty,
            "It should not prefill any text"
        )
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting empty text"
        )
    }

    @Test
    func `It should start as a published entry without replies or cross-posting`() {
        // When
        let viewModel = makeViewModel()

        // Then
        #expect(
            viewModel.isPublished,
            "It should publish the entry by default"
        )
        #expect(
            !viewModel.allowsReplies,
            "It should not allow replies by default"
        )
        #expect(
            !viewModel.crossPostsToMastodon,
            "It should not cross-post to Mastodon by default"
        )
        #expect(
            !viewModel.isSubmitting && !viewModel.shouldDismiss,
            "It should be neither submitting nor dismissed"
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
        viewModel.text = "Hello"

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting once there is text"
        )

        // When
        viewModel.text = "   "

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting when the text becomes blank"
        )
    }

    @Test(
        arguments: [(true, false, false), (false, true, false), (false, false, true)]
    )
    func `It should create the entry on the selected address and dismiss`(
        isPublished: Bool,
        allowsReplies: Bool,
        crossPostsToMastodon: Bool
    ) async {
        // Given
        let repository = WordwrapRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(
            text: "Hello, Wordwrap!",
            repository: repository,
            sessionService: makeSessionService(addresses: ["alice", "bob"], selectedAddress: "bob")
        )

        viewModel.isPublished = isPublished
        viewModel.allowsReplies = allowsReplies
        viewModel.crossPostsToMastodon = crossPostsToMastodon

        // When
        viewModel.postEntry()

        // Then
        #expect(
            viewModel.isSubmitting && viewModel.isSubmitDisabled,
            "It should be submitting, with submitting disabled, while the entry is being created"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [
                .createEntry(
                    address: "bob",
                    text: "Hello, Wordwrap!",
                    isPublished: isPublished,
                    allowsReplies: allowsReplies,
                    crossPostsToMastodon: crossPostsToMastodon
                )
            ],
            "It should create the entry with the selected address, text and flags"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the entry is created"
        )

        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        #expect(
            viewModel.shouldDismiss,
            "It should dismiss once the entry is created"
        )
        #expect(
            !viewModel.isSubmitting && !viewModel.isSubmitDisabled,
            "It should stop submitting and enable submitting again"
        )
    }

    @Test
    func `It should stay open when creating the entry fails`() async {
        // Given
        let repository = WordwrapRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(text: "Hello, Wordwrap!", repository: repository)

        viewModel.postEntry()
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
            viewModel.text == "Hello, Wordwrap!",
            "It should keep what the user typed"
        )
    }
}

// MARK: - Builders

extension CreateEntryViewModelTests {

    func makeViewModel(
        text: String = "",
        repository: WordwrapRepositoryProtocolMock = WordwrapRepositoryProtocolMock(),
        sessionService: SessionServiceProtocolMock? = nil
    ) -> CreateEntryViewModel {
        CreateEntryViewModel(
            text: text,
            repository: repository,
            sessionService: sessionService ?? makeSessionService(addresses: ["alice"], selectedAddress: "alice")
        )
    }

    func makeSessionService(
        addresses: [String],
        selectedAddress: String
    ) -> SessionServiceProtocolMock {
        SessionServiceProtocolMock(
            account: .account(current: makeAccount(addresses: addresses)),
            address: .address(current: selectedAddress)
        )
    }

    func makeAccount(
        addresses: [String]
    ) -> CurrentAccount {
        CurrentAccount(
            name: "Alice",
            email: "alice@example.com",
            creation: Date(timeIntervalSince1970: 0),
            addresses: addresses.map { address in
                CurrentAccount.Address(
                    address: address,
                    creation: Date(timeIntervalSince1970: 0),
                    expire: nil
                )
            }
        )
    }

    func makeCreateCall(
        address: String = "alice",
        text: String
    ) -> WordwrapRepositoryProtocolMock.Call {
        .createEntry(
            address: address,
            text: text,
            isPublished: true,
            allowsReplies: false,
            crossPostsToMastodon: false
        )
    }
}

// swiftlint:enable identifier_name
