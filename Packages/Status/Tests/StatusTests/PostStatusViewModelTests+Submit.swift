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
@testable import Status

extension PostStatusViewModelTests {

    @Test
    func `It should post the status, refetch and dismiss`() async {
        // Given
        let repository = StatusRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(content: "Shipping", repository: repository)

        // When
        viewModel.postStatus()

        // Then
        #expect(
            viewModel.isSubmitting && viewModel.isSubmitDisabled,
            "It should be submitting, with submitting disabled, while the status is posted"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [.postStatus(address: "bob", emoji: "🚀", content: "Shipping")],
            "It should post the content and emoji to the selected address, not the first one"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the status is posted"
        )

        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        #expect(
            repository.calls == [
                .postStatus(address: "bob", emoji: "🚀", content: "Shipping"),
                .fetchStatuses
            ],
            "It should refetch the statuses after posting"
        )
        #expect(
            !viewModel.isSubmitting && !viewModel.isSubmitDisabled,
            "It should stop submitting and enable submitting again"
        )
    }

    @Test
    func `It should ignore a second submit while the status is being posted`() async {
        // Given
        let repository = StatusRepositoryProtocolMock(failingMethods: [.postStatus], suspendsCalls: true)
        let viewModel = makeViewModel(content: "Shipping", repository: repository)

        viewModel.postStatus()
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.postStatus()
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        let firstCall = StatusRepositoryProtocolMock.Call.postStatus(
            address: "bob",
            emoji: "🚀",
            content: "Shipping"
        )
        let retryCall = StatusRepositoryProtocolMock.Call.postStatus(
            address: "bob",
            emoji: "🚀",
            content: "Shipping again"
        )

        viewModel.content = "Shipping again"
        viewModel.postStatus()
        await wait { repository.calls.contains(retryCall) }

        // Then
        #expect(
            repository.calls == [firstCall, retryCall],
            "It should post the status once while it is in flight and accept the retry once the first attempt failed"
        )
    }

    @Test
    func `It should ignore a submit after the status is posted`() async {
        // Given
        let repository = StatusRepositoryProtocolMock()
        let viewModel = makeViewModel(content: "Shipping", repository: repository)

        viewModel.postStatus()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // When
        viewModel.content = "Shipping again"
        viewModel.postStatus()
        let isSubmittingAgain = viewModel.isSubmitting
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            !isSubmittingAgain,
            "It should not start submitting again"
        )
        #expect(
            repository.calls == [
                .postStatus(address: "bob", emoji: "🚀", content: "Shipping"),
                .fetchStatuses
            ],
            "It should post the status and refetch only once"
        )
    }

    @Test
    func `It should dismiss when the refetch fails after the status is posted`() async {
        // Given
        let repository = StatusRepositoryProtocolMock(failingMethods: [.fetchStatuses])
        let viewModel = makeViewModel(content: "Shipping", repository: repository)

        // When
        viewModel.postStatus()
        await wait { !viewModel.isSubmitting }

        viewModel.postStatus()
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            viewModel.shouldDismiss,
            "It should dismiss, because the server accepted the status"
        )
        #expect(
            repository.calls == [
                .postStatus(address: "bob", emoji: "🚀", content: "Shipping"),
                .fetchStatuses
            ],
            "It should post the status once, refetch once and ignore the retry"
        )
    }

    @Test
    func `It should stay open when posting the status fails`() async {
        // Given
        let repository = StatusRepositoryProtocolMock(failingMethods: [.postStatus], suspendsCalls: true)
        let viewModel = makeViewModel(content: "Shipping", repository: repository)

        viewModel.postStatus()
        await wait { !repository.calls.isEmpty }

        // When
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            repository.calls == [.postStatus(address: "bob", emoji: "🚀", content: "Shipping")],
            "It should not refetch when the status was not posted"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting again so the user can retry"
        )
        #expect(
            viewModel.content == "Shipping",
            "It should keep what the user typed"
        )
    }
}

// swiftlint:enable identifier_name
