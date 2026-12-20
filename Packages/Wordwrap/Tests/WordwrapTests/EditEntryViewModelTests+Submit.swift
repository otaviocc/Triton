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

extension EditEntryViewModelTests {

    @Test
    func `It should ignore a second submit while the entry is being updated`() async {
        // Given
        let repository = WordwrapRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeViewModel(text: "Edited entry", repository: repository)

        viewModel.publishEntry()
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.publishEntry()
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        viewModel.text = "Second try"
        viewModel.publishEntry()
        await wait { repository.calls.contains(makeUpdateCall(text: "Second try")) }

        // Then
        #expect(
            repository.calls == [makeUpdateCall(text: "Edited entry"), makeUpdateCall(text: "Second try")],
            "It should update the entry once while it is in flight and accept a retry once it has failed"
        )
    }

    @Test
    func `It should ignore a submit once the entry has been updated`() async {
        // Given
        let repository = WordwrapRepositoryProtocolMock()
        let viewModel = makeViewModel(text: "Edited entry", repository: repository)
        let otherViewModel = makeViewModel(text: "Another edit", repository: repository)

        viewModel.publishEntry()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // When
        viewModel.publishEntry()

        let isSubmittingAgain = viewModel.isSubmitting

        otherViewModel.publishEntry()
        await wait { otherViewModel.shouldDismiss }

        // Then
        #expect(
            !isSubmittingAgain,
            "It should not start submitting again"
        )
        #expect(
            repository.calls == [makeUpdateCall(text: "Edited entry"), makeUpdateCall(text: "Another edit")],
            "It should update the entry only once, so the later submit of another sheet is the next call"
        )
    }
}

// swiftlint:enable identifier_name
