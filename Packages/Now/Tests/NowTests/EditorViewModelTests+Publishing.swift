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
@testable import Now

extension EditorViewModelTests {

    @Test(
        arguments: [true, false]
    )
    func `It should publish the now page and dismiss`(
        isListed: Bool
    ) async {
        // Given
        let repository = NowRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(
            address: "bob",
            content: "Reading",
            isListed: isListed,
            repository: repository
        )

        // When
        viewModel.content = "Writing"
        viewModel.publishNowPage()

        // Then
        #expect(
            viewModel.isSubmitting,
            "It should be submitting while the now page is being published"
        )
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting while the now page is being published"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [
                .updateNowPage(address: "bob", content: "Writing", isListed: isListed)
            ],
            "It should publish the edited content with the address and listed flag"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the now page is published"
        )

        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        #expect(
            viewModel.shouldDismiss,
            "It should dismiss once the now page is published"
        )

        await wait { !viewModel.isSubmitting }

        #expect(
            !viewModel.isSubmitting,
            "It should stop submitting"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting again"
        )
    }

    @Test
    func `It should stay open when publishing fails`() async {
        // Given
        let repository = NowRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(content: "Writing", repository: repository)

        viewModel.publishNowPage()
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
            viewModel.content == "Writing",
            "It should keep what the user typed"
        )
    }

    @Test(
        arguments: [true, false]
    )
    func `It should publish the listed flag as toggled before publishing`(
        initiallyListed: Bool
    ) async {
        // Given
        let repository = NowRepositoryProtocolMock()
        let viewModel = makeViewModel(
            content: "Writing",
            isListed: initiallyListed,
            repository: repository
        )

        // When
        viewModel.isListed.toggle()
        viewModel.publishNowPage()
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [
                .updateNowPage(address: "alice", content: "Writing", isListed: !initiallyListed)
            ],
            "It should publish the listed flag as it is when publishing, not as it was created"
        )
    }

    @Test
    func `It should publish even when publishing is disabled`() async {
        // Given
        let repository = NowRepositoryProtocolMock()
        let viewModel = makeViewModel(content: "  ", repository: repository)

        // When
        viewModel.publishNowPage()
        await wait { !repository.calls.isEmpty && !viewModel.isSubmitting }

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should report publishing as disabled for blank content"
        )
        #expect(
            repository.calls == [.updateNowPage(address: "alice", content: "  ", isListed: true)],
            "It should publish blank content without checking isSubmitDisabled"
        )
    }

    @Test
    func `It should ignore a second publish while the now page is being published`() async {
        // Given
        let repository = NowRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(content: "Writing", repository: repository)

        viewModel.publishNowPage()
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.publishNowPage()
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        let firstCall = NowRepositoryProtocolMock.Call.updateNowPage(
            address: "alice",
            content: "Writing",
            isListed: true
        )
        let nextCall = NowRepositoryProtocolMock.Call.updateNowPage(
            address: "alice",
            content: "Reading",
            isListed: true
        )

        viewModel.content = "Reading"
        viewModel.publishNowPage()
        await wait { repository.calls.contains(nextCall) }

        // Then
        #expect(
            repository.calls == [firstCall, nextCall],
            "It should publish once while the now page is in flight and accept the next publish once it is done"
        )
    }

    @Test
    func `It should ignore a publish after the now page was published`() async {
        // Given
        let repository = NowRepositoryProtocolMock()
        let viewModel = makeViewModel(content: "Writing", repository: repository)

        viewModel.publishNowPage()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // When
        viewModel.content = "Reading"
        viewModel.publishNowPage()
        let isSubmittingAfterPublishing = viewModel.isSubmitting
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            !isSubmittingAfterPublishing,
            "It should not start submitting again"
        )
        #expect(
            repository.calls == [.updateNowPage(address: "alice", content: "Writing", isListed: true)],
            "It should only have published the first time"
        )
    }

    @Test
    func `It should dismiss when the refetch fails after a successful update`() async {
        // Given
        let networkService = NowNetworkServiceProtocolMock(failingMethods: [.fetchNowPage])
        let viewModel = makeViewModel(
            address: "bob",
            content: "Writing",
            isListed: false,
            repository: makeRepository(networkService: networkService)
        )

        // When
        viewModel.publishNowPage()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // Then
        #expect(
            networkService.calls == [
                .updateNowPage(address: "bob", content: "Writing", listed: false),
                .fetchNowPage(address: "bob")
            ],
            "It should have sent the update and then refetched the updated address"
        )
        #expect(
            viewModel.shouldDismiss,
            "It should dismiss because the now page was updated"
        )
    }
}

// swiftlint:enable identifier_name
