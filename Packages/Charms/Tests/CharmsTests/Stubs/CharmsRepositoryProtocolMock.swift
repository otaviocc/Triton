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

import CharmsPersistenceService
import CharmsRepository
import SwiftData
import Synchronization

final class CharmsRepositoryProtocolMock: CharmsRepositoryProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Call: Hashable {

        case fetchCatalogue
        case fetchCharmCase
        case fetchArtwork(charmID: String)
        case giveCharm(address: String, charmID: String, recipient: String, note: String?, isNotePrivate: Bool)
        case setNoteHidden(address: String, giftID: Int, isHidden: Bool)
        case deleteNote(address: String, giftID: Int)
        case updateSettings(address: String, isPublic: Bool?, showsSentCharms: Bool?)
    }

    private struct State {

        var calls: [Call] = []
        var shouldFail: Bool
        var isSuspendingCalls: Bool
        var suspendedCalls: [CheckedContinuation<Void, Never>] = []
    }

    // MARK: - Properties

    let charmsContainer: ModelContainer

    private let failingCalls: Set<Call>
    private let error: any Error
    private let state: Mutex<State>

    var calls: [Call] {
        state.withLock { $0.calls }
    }

    // MARK: - Lifecycle

    init(
        shouldFail: Bool = false,
        failingCalls: Set<Call> = [],
        error: any Error = Failure(),
        suspendsCalls: Bool = false
    ) {
        self.failingCalls = failingCalls
        self.error = error
        state = Mutex(State(shouldFail: shouldFail, isSuspendingCalls: suspendsCalls))

        guard let container = try? ModelContainer(
            for: Charm.self, CharmArtwork.self, GivenCharm.self, CharmCaseSettings.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        ) else {
            fatalError("Failed to create the in-memory Charms container")
        }

        charmsContainer = container
    }

    // MARK: - Public

    func fetchCatalogue() async throws {
        try await perform(.fetchCatalogue)
    }

    func fetchCharmCase() async throws {
        try await perform(.fetchCharmCase)
    }

    func fetchArtwork(
        charmID: String
    ) async throws {
        try await perform(.fetchArtwork(charmID: charmID))
    }

    func giveCharm(
        address: String,
        charmID: String,
        recipient: String,
        note: String?,
        isNotePrivate: Bool
    ) async throws {
        try await perform(
            .giveCharm(
                address: address,
                charmID: charmID,
                recipient: recipient,
                note: note,
                isNotePrivate: isNotePrivate
            )
        )
    }

    func setNoteHidden(
        address: String,
        giftID: Int,
        isHidden: Bool
    ) async throws {
        try await perform(.setNoteHidden(address: address, giftID: giftID, isHidden: isHidden))
    }

    func deleteNote(
        address: String,
        giftID: Int
    ) async throws {
        try await perform(.deleteNote(address: address, giftID: giftID))
    }

    func updateSettings(
        address: String,
        isPublic: Bool?,
        showsSentCharms: Bool?
    ) async throws {
        try await perform(
            .updateSettings(address: address, isPublic: isPublic, showsSentCharms: showsSentCharms)
        )
    }

    func stopFailing() {
        state.withLock { $0.shouldFail = false }
    }

    func resumeSuspendedCalls() {
        let continuations = state.withLock { state in
            state.isSuspendingCalls = false
            defer { state.suspendedCalls = [] }
            return state.suspendedCalls
        }

        continuations.forEach { $0.resume() }
    }

    // MARK: - Private

    private func perform(
        _ call: Call
    ) async throws {
        await withCheckedContinuation { continuation in
            let shouldResume = state.withLock { state in
                state.calls.append(call)

                guard state.isSuspendingCalls else { return true }

                state.suspendedCalls.append(continuation)
                return false
            }

            if shouldResume {
                continuation.resume()
            }
        }

        if state.withLock(\.shouldFail) || failingCalls.contains(call) {
            throw error
        }
    }
}
