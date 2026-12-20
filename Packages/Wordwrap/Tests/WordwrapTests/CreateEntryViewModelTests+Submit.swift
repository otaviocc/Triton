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
@testable import Wordwrap

extension CreateEntryViewModelTests {

    @Test
    func `It should ignore a second submit while the entry is being created`() async {
        // Given
        let repository = WordwrapRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(text: "Hello, Wordwrap!", repository: repository)

        viewModel.postEntry()
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.postEntry()
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        viewModel.text = "Second try"
        viewModel.postEntry()
        await wait { repository.calls.contains(makeCreateCall(text: "Second try")) }

        // Then
        #expect(
            repository.calls == [makeCreateCall(text: "Hello, Wordwrap!"), makeCreateCall(text: "Second try")],
            "It should create the entry once while it is in flight and accept a retry once it has failed"
        )
    }

    @Test
    func `It should ignore a submit once the entry has been created`() async {
        // Given
        let repository = WordwrapRepositoryProtocolMock()
        let viewModel = makeViewModel(text: "Hello, Wordwrap!", repository: repository)
        let otherViewModel = makeViewModel(text: "Another entry", repository: repository)

        viewModel.postEntry()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // When
        viewModel.postEntry()

        let isSubmittingAgain = viewModel.isSubmitting

        otherViewModel.postEntry()
        await wait { otherViewModel.shouldDismiss }

        // Then
        #expect(
            !isSubmittingAgain,
            "It should not start submitting again"
        )
        #expect(
            repository.calls == [makeCreateCall(text: "Hello, Wordwrap!"), makeCreateCall(text: "Another entry")],
            "It should create the entry only once, so the later submit of another sheet is the next call"
        )
    }
}

// swiftlint:enable identifier_name
