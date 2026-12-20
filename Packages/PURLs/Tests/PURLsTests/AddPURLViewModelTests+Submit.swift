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
@testable import PURLs

extension AddPURLViewModelTests {

    @Test
    func `It should add the PURL to the selected address and dismiss`() async {
        // Given
        let repository = PURLsRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(
            name: "blog",
            urlString: "https://example.com/blog",
            repository: repository
        )

        // When
        viewModel.addPURL()

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting while the PURL is being added"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [
                .addPURL(address: "alice", name: "blog", url: "https://example.com/blog")
            ],
            "It should add the PURL with the selected address, name and URL"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the PURL is added"
        )

        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        #expect(
            viewModel.shouldDismiss,
            "It should dismiss once the PURL is added"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting again"
        )
    }

    @Test
    func `It should ignore a second submit while the PURL is being added`() async {
        // Given
        let repository = PURLsRepositoryProtocolMock(failingMethods: [.addPURL], suspendsCalls: true)
        let viewModel = makeViewModel(
            name: "blog",
            urlString: "https://example.com/blog",
            repository: repository
        )

        viewModel.addPURL()
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.addPURL()
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        let firstCall = PURLsRepositoryProtocolMock.Call.addPURL(
            address: "alice",
            name: "blog",
            url: "https://example.com/blog"
        )
        let retryCall = PURLsRepositoryProtocolMock.Call.addPURL(
            address: "alice",
            name: "code",
            url: "https://example.com/blog"
        )

        viewModel.name = "code"
        viewModel.addPURL()
        await wait { repository.calls.contains(retryCall) }

        // Then
        #expect(
            repository.calls == [firstCall, retryCall],
            "It should add the PURL once while it is in flight and accept the retry once the first attempt failed"
        )
    }

    @Test
    func `It should ignore a submit after the PURL was added`() async {
        // Given
        let repository = PURLsRepositoryProtocolMock()
        let viewModel = makeViewModel(
            name: "blog",
            urlString: "https://example.com/blog",
            repository: repository
        )

        viewModel.addPURL()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // When
        viewModel.addPURL()
        let isSubmittingAgain = viewModel.isSubmitting
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            !isSubmittingAgain,
            "It should not start submitting again"
        )
        #expect(
            repository.calls == [
                .addPURL(address: "alice", name: "blog", url: "https://example.com/blog")
            ],
            "It should not add the PURL again while the sheet is being dismissed"
        )
    }

    @Test
    func `It should stay open when adding the PURL fails`() async {
        // Given
        let repository = PURLsRepositoryProtocolMock(failingMethods: [.addPURL], suspendsCalls: true)
        let viewModel = makeViewModel(
            name: "blog",
            urlString: "https://example.com/blog",
            repository: repository
        )

        viewModel.addPURL()
        await wait { !repository.calls.isEmpty }

        // When
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitDisabled }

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
            viewModel.name == "blog" && viewModel.urlString == "https://example.com/blog",
            "It should keep what the user typed"
        )
    }
}

// swiftlint:enable identifier_name
