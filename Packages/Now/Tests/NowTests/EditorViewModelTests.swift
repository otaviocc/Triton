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

@MainActor
struct EditorViewModelTests {

    @Test(
        arguments: [true, false]
    )
    func `It should start with the given content and listed flag`(
        isListed: Bool
    ) {
        // When
        let viewModel = makeViewModel(content: "Reading", isListed: isListed)

        // Then
        #expect(
            viewModel.content == "Reading",
            "It should keep the given content"
        )
        #expect(
            viewModel.isListed == isListed,
            "It should keep the given listed flag"
        )
        #expect(
            !viewModel.isSubmitting,
            "It should not be submitting"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting prefilled content"
        )
    }

    @Test(
        arguments: ["", "   ", "\n\t "]
    )
    func `It should disable submitting blank content`(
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
    func `It should update the submit state as the content changes`() {
        // Given
        let viewModel = makeViewModel(content: "")

        // When
        viewModel.content = "Reading"

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting once there is content"
        )

        // When
        viewModel.content = "  "

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting when the content becomes blank"
        )
    }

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

    // MARK: - Private

    private func makeViewModel(
        address: String = "alice",
        content: String = "",
        isListed: Bool = true,
        repository: NowRepositoryProtocolMock = NowRepositoryProtocolMock()
    ) -> EditorViewModel {
        EditorViewModel(
            address: address,
            content: content,
            isListed: isListed,
            repository: repository
        )
    }
}

// swiftlint:enable identifier_name
