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
import Synchronization
import WeblogNetworkService

final class WeblogNetworkServiceProtocolMock: WeblogNetworkServiceProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Call: Equatable {

        case fetchWeblogEntries(address: String)
        case fetchWeblogEntry(address: String, entryID: String)
        case createWeblogEntry(address: String, content: String, status: String, tags: [String], date: Date)
        case updateWeblogEntry(
            address: String,
            entryID: String,
            content: String,
            status: String,
            tags: [String],
            date: Date
        )
        case deleteWeblogEntry(address: String, entryID: String)

        var method: Method {
            switch self {
            case .fetchWeblogEntries: .fetchWeblogEntries
            case .fetchWeblogEntry: .fetchWeblogEntry
            case .createWeblogEntry: .createWeblogEntry
            case .updateWeblogEntry: .updateWeblogEntry
            case .deleteWeblogEntry: .deleteWeblogEntry
            }
        }
    }

    enum Method: Hashable {

        case fetchWeblogEntries
        case fetchWeblogEntry
        case createWeblogEntry
        case updateWeblogEntry
        case deleteWeblogEntry
    }

    // MARK: - Properties

    private let entries: [EntryResponse]
    private let failingMethods: Set<Method>
    private let whileFetchingEntries: (@Sendable () async -> Void)?
    private let recordedCalls = Mutex<[Call]>([])

    var calls: [Call] {
        recordedCalls.withLock { $0 }
    }

    // MARK: - Lifecycle

    init(
        entries: [EntryResponse] = [],
        failingMethods: Set<Method> = [],
        whileFetchingEntries: (@Sendable () async -> Void)? = nil
    ) {
        self.entries = entries
        self.failingMethods = failingMethods
        self.whileFetchingEntries = whileFetchingEntries
    }

    // MARK: - Public

    func fetchWeblogEntries(
        for address: String
    ) async throws -> [EntryResponse] {
        try record(.fetchWeblogEntries(address: address))

        await whileFetchingEntries?()

        return entries
    }

    func fetchWeblogEntry(
        for address: String,
        entryID: String
    ) async throws -> EntryResponse {
        try record(.fetchWeblogEntry(address: address, entryID: entryID))

        return makeEntryResponse(address: address, entryID: entryID, content: "", status: "")
    }

    func createWeblogEntry(
        address: String,
        content: String,
        status: String,
        tags: [String],
        date: Date
    ) async throws -> EntryResponse {
        try record(
            .createWeblogEntry(address: address, content: content, status: status, tags: tags, date: date)
        )

        return makeEntryResponse(address: address, entryID: "new", content: content, status: status)
    }

    func updateWeblogEntry(
        address: String,
        entryID: String,
        content: String,
        status: String,
        tags: [String],
        date: Date
    ) async throws -> EntryResponse {
        try record(
            .updateWeblogEntry(
                address: address,
                entryID: entryID,
                content: content,
                status: status,
                tags: tags,
                date: date
            )
        )

        return makeEntryResponse(address: address, entryID: entryID, content: content, status: status)
    }

    func deleteWeblogEntry(
        address: String,
        entryID: String
    ) async throws {
        try record(.deleteWeblogEntry(address: address, entryID: entryID))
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

    private func makeEntryResponse(
        address: String,
        entryID: String,
        content: String,
        status: String
    ) -> EntryResponse {
        EntryResponse(
            id: entryID,
            location: "/\(entryID)",
            date: 0,
            status: status,
            title: entryID,
            body: content,
            address: address
        )
    }
}
