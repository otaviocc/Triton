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

import Synchronization
import WordwrapNetworkService

final class WordwrapNetworkServiceProtocolMock: WordwrapNetworkServiceProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Method: Hashable {

        case fetchEntries
        case createEntry
        case updateEntry
        case deleteEntry
    }

    enum Call: Equatable {

        case fetchEntries(address: String)
        case createEntry(address: String, text: String, published: Bool, allowReplies: Bool, mastodon: Bool)
        case updateEntry(
            address: String,
            entry: String,
            text: String,
            published: Bool,
            allowReplies: Bool,
            mastodon: Bool?
        )
        case deleteEntry(address: String, entry: String)

        var method: Method {
            switch self {
            case .fetchEntries: .fetchEntries
            case .createEntry: .createEntry
            case .updateEntry: .updateEntry
            case .deleteEntry: .deleteEntry
            }
        }
    }

    // MARK: - Properties

    private let failingMethods: Set<Method>
    private let recordedCalls = Mutex<[Call]>([])
    private let entries = AsyncStream<[WordwrapEntryResponse]>.makeStream()

    var calls: [Call] {
        recordedCalls.withLock { $0 }
    }

    // MARK: - Lifecycle

    init(
        failingMethods: Set<Method> = []
    ) {
        self.failingMethods = failingMethods
    }

    // MARK: - Public

    func entriesStream() -> AsyncStream<[WordwrapEntryResponse]> {
        entries.stream
    }

    func fetchEntries(
        for address: String
    ) async throws {
        try record(.fetchEntries(address: address))
    }

    func createEntry(
        address: String,
        text: String,
        published: Bool,
        allowReplies: Bool,
        mastodon: Bool
    ) async throws {
        try record(
            .createEntry(
                address: address,
                text: text,
                published: published,
                allowReplies: allowReplies,
                mastodon: mastodon
            )
        )
    }

    func updateEntry(
        address: String,
        entry: String,
        text: String,
        published: Bool,
        allowReplies: Bool,
        mastodon: Bool?
    ) async throws {
        try record(
            .updateEntry(
                address: address,
                entry: entry,
                text: text,
                published: published,
                allowReplies: allowReplies,
                mastodon: mastodon
            )
        )
    }

    func deleteEntry(
        address: String,
        entry: String
    ) async throws {
        try record(.deleteEntry(address: address, entry: entry))
    }

    func emit(
        _ entries: [WordwrapEntryResponse]
    ) {
        self.entries.continuation.yield(entries)
    }

    // MARK: - Private

    private func record(
        _ call: Call
    ) throws {
        recordedCalls.withLock { $0.append(call) }

        if failingMethods.contains(call.method) {
            throw Failure()
        }
    }
}
