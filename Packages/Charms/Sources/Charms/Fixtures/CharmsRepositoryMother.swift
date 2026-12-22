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
    import CharmsPersistenceService
    import CharmsRepository
    import SwiftData

    enum CharmsRepositoryMother {

        // MARK: - Nested types

        private final class FakeCharmsRepository: CharmsRepositoryProtocol {

            // MARK: - Properties

            var charmsContainer: ModelContainer {
                persistenceService.container
            }

            private let persistenceService = CharmsPersistenceServiceFactory()
                .makeCharmsPersistenceService(
                    inMemory: true,
                    authSessionService: AuthSessionServiceMother.makeAuthSessionService()
                )

            private let rejectionMessage: String?

            // MARK: - Lifecycle

            init(
                isEmpty: Bool,
                rejectionMessage: String?
            ) {
                self.rejectionMessage = rejectionMessage

                guard !isEmpty else { return }

                Task {
                    await Charm.makeCharms(in: charmsContainer)
                    await CharmArtwork.makeArtworks(in: charmsContainer)
                    await GivenCharm.makeGivenCharms(in: charmsContainer)
                }
            }

            // MARK: - Public

            func fetchCatalogue() async throws {}

            func fetchCharmCase() async throws {}

            func fetchArtwork(
                charmID: String
            ) async throws {}

            func giveCharm(
                address: String,
                charmID: String,
                recipient: String,
                note: String?,
                isNotePrivate: Bool
            ) async throws {
                if let rejectionMessage {
                    throw CharmsRepositoryError.rejected(message: rejectionMessage)
                }
            }

            func setNoteHidden(
                address: String,
                giftID: Int,
                isHidden: Bool
            ) async throws {}

            func deleteNote(
                address: String,
                giftID: Int
            ) async throws {}

            func updateSettings(
                address: String,
                isPublic: Bool?,
                showsSentCharms: Bool?
            ) async throws {}
        }

        // MARK: - Public

        static func makeCharmsRepository(
            isEmpty: Bool = false,
            rejectionMessage: String? = nil
        ) -> any CharmsRepositoryProtocol {
            FakeCharmsRepository(
                isEmpty: isEmpty,
                rejectionMessage: rejectionMessage
            )
        }
    }

#endif
