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

import AuthSessionServiceTestSupport
import SessionServiceInterface
import SessionServiceTestSupport
import Testing
import WebpagePersistenceService
import WebpageRepository
@testable import Webpage

@MainActor
struct EditorViewModelTests {

    @Test
    func `It should start with an empty form that cannot be published`() {
        // When
        let viewModel = makeViewModel()

        // Then
        #expect(
            viewModel.content.isEmpty,
            "It should have no content"
        )
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable publishing an empty webpage"
        )
        #expect(
            !viewModel.isSubmitting,
            "It should not be publishing"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss"
        )
    }

    @Test
    func `It should enable publishing prefilled content`() {
        // When
        let viewModel = makeViewModel(content: "# Hello")

        // Then
        #expect(
            viewModel.content == "# Hello",
            "It should keep the prefilled content"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable publishing"
        )
    }

    @Test(
        arguments: ["", "   ", "\n\t "]
    )
    func `It should disable publishing blank content`(
        content: String
    ) {
        // When
        let viewModel = makeViewModel(content: content)

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should require some content that is not whitespace"
        )
    }

    @Test
    func `It should update the publish state as the content is edited`() {
        // Given
        let viewModel = makeViewModel()

        // When
        viewModel.content = "# Hello"

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable publishing once there is content"
        )

        // When
        viewModel.content = "  "

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable publishing once the content is blank again"
        )
    }

    @Test
    func `It should publish the content to the address and dismiss`() async {
        // Given
        let repository = WebpageRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(content: "# Hello", repository: repository)

        // When
        viewModel.publishWebpage()

        // Then
        #expect(
            viewModel.isSubmitting,
            "It should be publishing as soon as it is asked to"
        )
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable publishing while the webpage is being published"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [.updateWebpage(address: "alice", content: "# Hello")],
            "It should publish the content to the address of the editor"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the webpage is published"
        )

        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        #expect(
            viewModel.shouldDismiss,
            "It should dismiss once the webpage is published"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable publishing again"
        )
    }

    @Test
    func `It should publish even when publishing is disabled`() async {
        // Given
        let repository = WebpageRepositoryProtocolMock()
        let viewModel = makeViewModel(content: "  ", repository: repository)

        // When
        viewModel.publishWebpage()
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.updateWebpage(address: "alice", content: "  ")],
            "It should publish blank content without checking isSubmitDisabled"
        )
    }

    @Test
    func `It should stay open when publishing fails`() async {
        // Given
        let repository = WebpageRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(content: "# Hello", repository: repository)

        viewModel.publishWebpage()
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
            "It should enable publishing again so the user can retry"
        )
        #expect(
            viewModel.content == "# Hello",
            "It should keep what the user typed"
        )
    }

    @Test
    func `It should ignore a second publish while the webpage is being published`() async {
        // Given
        let repository = WebpageRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(content: "# Hello", repository: repository)

        viewModel.publishWebpage()
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.content = "# Again"
        viewModel.publishWebpage()
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        let firstCall = WebpageRepositoryProtocolMock.Call.updateWebpage(address: "alice", content: "# Hello")
        let retryCall = WebpageRepositoryProtocolMock.Call.updateWebpage(address: "alice", content: "# Retry")

        viewModel.content = "# Retry"
        viewModel.publishWebpage()
        await wait { repository.calls.contains(retryCall) }

        // Then
        #expect(
            repository.calls == [firstCall, retryCall],
            "It should publish once while a publish is in flight and accept the retry once it has failed"
        )
    }

    @Test
    func `It should ignore a publish after the webpage has been published`() async {
        // Given
        let repository = WebpageRepositoryProtocolMock()
        let viewModel = makeViewModel(content: "# Hello", repository: repository)

        viewModel.publishWebpage()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // When
        viewModel.publishWebpage()
        let isSubmittingAfterPublish = viewModel.isSubmitting
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            !isSubmittingAfterPublish,
            "It should not start publishing again"
        )
        #expect(
            repository.calls == [.updateWebpage(address: "alice", content: "# Hello")],
            "It should have published the webpage only once"
        )
    }

    @Test
    func `It should dismiss when the refetch fails after a successful publish`() async {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock(failingMethods: [.fetchWebpage])
        let viewModel = makeViewModel(
            content: "# Hello",
            repository: makeRepository(networkService: networkService)
        )

        // When
        viewModel.publishWebpage()
        await wait { networkService.calls.count == 2 && !viewModel.isSubmitting }

        // Then
        #expect(
            networkService.calls == [
                .updateWebpage(address: "alice", content: "# Hello"),
                .fetchWebpage(address: "alice")
            ],
            "It should have published the content before the refetch failed"
        )
        #expect(
            viewModel.shouldDismiss,
            "It should dismiss because the content was published"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        content: String = "",
        repository: any WebpageRepositoryProtocol = WebpageRepositoryProtocolMock()
    ) -> EditorViewModel {
        EditorViewModel(
            address: "alice",
            content: content,
            repository: repository
        )
    }

    private func makeRepository(
        networkService: WebpageNetworkServiceProtocolMock
    ) -> any WebpageRepositoryProtocol {
        WebpageRepositoryFactory().makeWebpageRepository(
            networkService: networkService,
            persistenceService: WebpagePersistenceServiceFactory().makeWebpagePersistenceService(
                inMemory: true,
                authSessionService: AuthSessionServiceProtocolMock()
            ),
            authSessionService: AuthSessionServiceProtocolMock(),
            sessionService: SessionServiceProtocolMock(address: .address(current: "alice"))
        )
    }
}

// swiftlint:enable identifier_name
