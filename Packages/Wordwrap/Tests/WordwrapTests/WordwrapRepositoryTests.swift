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
import WordwrapPersistenceService
import WordwrapRepository
@testable import Wordwrap

struct WordwrapRepositoryTests {

    @Test
    func `It should be deallocated while it is still observing the network stream`() async throws {
        // Given
        let authSessionService = AuthSessionServiceMother.makeAuthSessionService()
        weak var weakRepository: AnyObject?

        do {
            let repository = WordwrapRepositoryFactory().makeWordwrapRepository(
                networkService: WordwrapNetworkServiceProtocolMock(),
                persistenceService: WordwrapPersistenceServiceFactory().makeWordwrapPersistenceService(
                    inMemory: true,
                    authSessionService: authSessionService
                ),
                authSessionService: authSessionService,
                sessionService: SessionServiceProtocolMock()
            )
            weakRepository = repository as AnyObject

            // Give the observation task time to start and suspend on the stream.
            try await Task.sleep(for: .milliseconds(100))
        }

        // When
        for _ in 0..<50 where weakRepository != nil {
            try await Task.sleep(for: .milliseconds(10))
        }

        // Then
        #expect(
            weakRepository == nil,
            "It should not be kept alive by its observation task"
        )
    }
}
