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

import Foundation
import SwiftData
import Synchronization
import WeblogPersistenceService
import WeblogRepository

final class WeblogRepositoryProtocolMock: WeblogRepositoryProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Call: Equatable {

        case fetchEntries
        case createOrUpdateEntry(
            address: String,
            entryID: String?,
            body: String,
            status: String,
            tags: [String],
            date: Date
        )
        case deleteEntry(address: String, entryID: String)
    }

    private struct State {

        var calls: [Call] = []
        var isSuspendingCalls: Bool
        var suspendedCalls: [CheckedContinuation<Void, Never>] = []
    }

    // MARK: - Properties

    let entriesContainer: ModelContainer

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
            for: WeblogEntry.self, WeblogTag.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        ) else {
            fatalError("Failed to create the in-memory weblog container")
        }

        entriesContainer = container
    }

    // MARK: - Public

    func fetchEntries() async throws {
        try await perform(.fetchEntries)
    }

    func createOrUpdateEntry(
        address: String,
        entryID: String?,
        body: String,
        status: String,
        tags: [String],
        date: Date
    ) async throws {
        try await perform(
            .createOrUpdateEntry(
                address: address,
                entryID: entryID,
                body: body,
                status: status,
                tags: tags,
                date: date
            )
        )
    }

    func deleteEntry(
        address: String,
        entryID: String
    ) async throws {
        try await perform(.deleteEntry(address: address, entryID: entryID))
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
