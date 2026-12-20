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

import SwiftData
import Synchronization
import WordwrapPersistenceService
import WordwrapRepository

final class WordwrapRepositoryProtocolMock: WordwrapRepositoryProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Call: Equatable {

        case fetchEntries
        case createEntry(
            address: String,
            text: String,
            isPublished: Bool,
            allowsReplies: Bool,
            crossPostsToMastodon: Bool
        )
        case updateEntry(
            address: String,
            entry: String,
            text: String,
            isPublished: Bool,
            allowsReplies: Bool,
            crossPostsToMastodon: Bool?
        )
        case deleteEntry(address: String, entry: String)
    }

    private struct State {

        var calls: [Call] = []
        var isSuspendingCalls: Bool
        var suspendedCalls: [CheckedContinuation<Void, Never>] = []
    }

    // MARK: - Properties

    let wordwrapContainer: ModelContainer

    private let shouldFail: Bool
    private let state: Mutex<State>

    var calls: [Call] {
        state.withLock { $0.calls }
    }

    // MARK: - Lifecycle

    init(
        shouldFail: Bool = false,
        suspendsCalls: Bool = false
    ) {
        self.shouldFail = shouldFail
        state = Mutex(State(isSuspendingCalls: suspendsCalls))

        guard let container = try? ModelContainer(
            for: WordwrapEntry.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        ) else {
            fatalError("Failed to create the in-memory Wordwrap container")
        }

        wordwrapContainer = container
    }

    // MARK: - Public

    func fetchEntries() async throws {
        try await perform(.fetchEntries)
    }

    func createEntry(
        address: String,
        text: String,
        isPublished: Bool,
        allowsReplies: Bool,
        crossPostsToMastodon: Bool
    ) async throws {
        try await perform(
            .createEntry(
                address: address,
                text: text,
                isPublished: isPublished,
                allowsReplies: allowsReplies,
                crossPostsToMastodon: crossPostsToMastodon
            )
        )
    }

    func updateEntry(
        address: String,
        entry: String,
        text: String,
        isPublished: Bool,
        allowsReplies: Bool,
        crossPostsToMastodon: Bool?
    ) async throws {
        try await perform(
            .updateEntry(
                address: address,
                entry: entry,
                text: text,
                isPublished: isPublished,
                allowsReplies: allowsReplies,
                crossPostsToMastodon: crossPostsToMastodon
            )
        )
    }

    func deleteEntry(
        address: String,
        entry: String
    ) async throws {
        try await perform(.deleteEntry(address: address, entry: entry))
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

        if shouldFail {
            throw Failure()
        }
    }
}
