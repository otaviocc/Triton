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

struct CreateEntryViewModelTests {

    @Test
    @MainActor
    func `It should expose the text it was created with`() {
        // When
        let viewModel = CreateEntryViewModel(
            text: "Hello, Wordwrap!",
            repository: WordwrapRepositoryMother.makeWordwrapRepository(count: 0),
            sessionService: SessionServiceProtocolMock()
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
    @MainActor
    func `It should start with empty text by default`() {
        // When
        let viewModel = CreateEntryViewModel(
            repository: WordwrapRepositoryMother.makeWordwrapRepository(count: 0),
            sessionService: SessionServiceProtocolMock()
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
}

// swiftlint:enable identifier_name
