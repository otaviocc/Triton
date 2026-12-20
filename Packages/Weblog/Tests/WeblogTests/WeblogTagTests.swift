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

import Foundation
import SwiftData
import Testing
import WeblogPersistenceService

@MainActor
struct WeblogTagTests {

    @Test
    func `It should open a store written before tags had an address and keep its entries`() throws {
        // Given
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "WeblogTagTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let url = directory.appending(path: "entries.store")
        try writeLegacyStore(at: url)

        // When
        let schema = Schema([WeblogEntry.self, WeblogTag.self])
        let container = try ModelContainer(
            for: schema,
            configurations: ModelConfiguration(schema: schema, url: url)
        )

        // Then
        let entries = try container.mainContext.fetch(FetchDescriptor<WeblogEntry>(sortBy: [.init(\.id)]))

        #expect(
            entries.map { "\($0.address)/\($0.id)" } == ["alice/hello", "alice/world"],
            "It should keep the entries written with the old model"
        )
        #expect(
            entries.first?.tags == ["swift"],
            "It should keep the tags on the entries"
        )
        #expect(
            try container.mainContext.fetch(WeblogTag.fetchDescriptor(for: "alice")).isEmpty,
            "It should not show the address-less tags of the old store to an address"
        )

        container.mainContext.insert(WeblogTag(address: "alice", title: "swift"))
        try container.mainContext.save()

        #expect(
            try container.mainContext.fetch(WeblogTag.fetchDescriptor(for: "alice")).map(\.title) == ["swift"],
            "It should store a tag for an address next to an old tag with the same title"
        )
    }
}

// MARK: - Legacy

extension WeblogTagTests {

    enum LegacySchema {

        @Model
        final class WeblogEntry {

            var id: String
            var title: String
            var body: String
            var date: Double
            var status: String
            var location: String
            var address: String
            var tags: [String]?

            #Unique<WeblogEntry>([\.id])

            init(
                id: String,
                address: String,
                tags: [String]?
            ) {
                self.id = id
                title = "Title \(id)"
                body = "Body \(id)"
                date = 1_700_000_000
                status = "Live"
                location = "/\(id)"
                self.address = address
                self.tags = tags
            }
        }

        @Model
        final class WeblogTag {

            var title: String

            #Unique<WeblogTag>([\.title])

            init(
                title: String
            ) {
                self.title = title
            }
        }
    }
}

// MARK: - Private

private extension WeblogTagTests {

    func writeLegacyStore(
        at url: URL
    ) throws {
        let schema = Schema([LegacySchema.WeblogEntry.self, LegacySchema.WeblogTag.self])
        let container = try ModelContainer(
            for: schema,
            configurations: ModelConfiguration(schema: schema, url: url)
        )

        container.mainContext.insert(LegacySchema.WeblogEntry(id: "hello", address: "alice", tags: ["swift"]))
        container.mainContext.insert(LegacySchema.WeblogEntry(id: "world", address: "alice", tags: nil))
        container.mainContext.insert(LegacySchema.WeblogTag(title: "swift"))
        try container.mainContext.save()
    }
}

// swiftlint:enable identifier_name
