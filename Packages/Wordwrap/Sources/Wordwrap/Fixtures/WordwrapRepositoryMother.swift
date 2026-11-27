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

#if DEBUG

    import AuthSessionServiceInterface
    import SwiftData
    import WordwrapPersistenceService
    import WordwrapRepository

    enum WordwrapRepositoryMother {

        // MARK: - Nested types

        private final class FakeWordwrapRepository: WordwrapRepositoryProtocol {

            // MARK: - Properties

            var wordwrapContainer: ModelContainer {
                persistenceService.container
            }

            private let persistenceService = WordwrapPersistenceServiceFactory()
                .makeWordwrapPersistenceService(
                    inMemory: true,
                    authSessionService: AuthSessionServiceMother.makeAuthSessionService()
                )

            // MARK: - Lifecycle

            init(count: Int) {
                Task {
                    await WordwrapEntry.makeEntry(
                        count: count,
                        in: wordwrapContainer
                    )
                }
            }

            // MARK: - Public

            func fetchEntries() async throws {}

            func createEntry(
                address: String,
                text: String,
                isPublished: Bool,
                allowsReplies: Bool,
                crossPostsToMastodon: Bool
            ) async throws {}

            func updateEntry(
                address: String,
                entry: String,
                text: String,
                isPublished: Bool,
                allowsReplies: Bool,
                crossPostsToMastodon: Bool?
            ) async throws {}

            func deleteEntry(
                address: String,
                entry: String
            ) async throws {}
        }

        // MARK: - Public

        static func makeWordwrapRepository(
            count: Int = 5
        ) -> any WordwrapRepositoryProtocol {
            FakeWordwrapRepository(count: count)
        }
    }

#endif
