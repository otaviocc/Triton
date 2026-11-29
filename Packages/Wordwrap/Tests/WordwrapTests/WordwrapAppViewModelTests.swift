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

import AuthSessionServiceInterface
import SessionServiceInterface
import Testing
@testable import Wordwrap

struct WordwrapAppViewModelTests {

    @Test
    @MainActor
    func `It should have the session address as soon as it is created`() {
        // When
        let viewModel = WordwrapAppViewModel(
            authSessionService: AuthSessionServiceMother.makeAuthSessionService(),
            sessionService: SessionServiceProtocolMock(address: .address(current: "alice")),
            repository: WordwrapRepositoryMother.makeWordwrapRepository(count: 0)
        )

        // Then
        #expect(
            viewModel.address == .address(current: "alice"),
            "It should not wait for the observation stream"
        )
        #expect(
            !viewModel.disableAddButton,
            "It should enable adding entries when an address is set"
        )
    }

    @Test
    @MainActor
    func `It should be deallocated while it is still observing the session`() async {
        // Given
        weak var weakViewModel: WordwrapAppViewModel?

        do {
            let viewModel = WordwrapAppViewModel(
                authSessionService: AuthSessionServiceMother.makeAuthSessionService(),
                sessionService: SessionServiceProtocolMock(address: .address(current: "alice")),
                repository: WordwrapRepositoryMother.makeWordwrapRepository(count: 0)
            )
            weakViewModel = viewModel

            // Wait until the observation task is running and suspended on the stream.
            for _ in 0..<1000 where viewModel.address == .notSet {
                await Task.yield()
            }

            #expect(
                viewModel.address == .address(current: "alice"),
                "It should receive the address from the session"
            )
        }

        // When
        for _ in 0..<1000 where weakViewModel != nil {
            await Task.yield()
        }

        // Then
        #expect(
            weakViewModel == nil,
            "It should not be kept alive by its observation task"
        )
    }
}
