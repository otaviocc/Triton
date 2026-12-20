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
import WordwrapPersistenceService

@MainActor
struct WordwrapEntryTests {

    // MARK: - Nested types

    enum LegacySchema {

        @Model
        final class WordwrapEntry {

            var entry: String
            var url: String
            var text: String
            var created: Double
            var updated: Double
            var address: String
            var published: Bool
            var allowReplies: Bool
            var mastodonURL: String?

            #Unique<WordwrapEntry>([\.address, \.entry])

            init(
                entry: String,
                created: Double,
                updated: Double
            ) {
                self.entry = entry
                url = "https://wordwrap.lol/alice/\(entry)"
                text = "Hello, Wordwrap!"
                self.created = created
                self.updated = updated
                address = "alice"
                published = true
                allowReplies = false
                mastodonURL = nil
            }
        }
    }

    // MARK: - Tests

    @Test
    func `It should read the update time of the entries stored before the rename`() throws {
        // Given
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let storeURL = directory.appending(path: "wordwrap.store")
        try writeLegacyEntries(at: storeURL)

        // When
        let container = try ModelContainer(
            for: WordwrapEntry.self,
            configurations: ModelConfiguration(url: storeURL)
        )
        let entries = try container.mainContext.fetch(
            FetchDescriptor<WordwrapEntry>(sortBy: [.init(\.entry)])
        )

        // Then
        #expect(
            entries.map(\.entry) == ["one", "two"],
            "It should keep every entry of the existing store"
        )
        #expect(
            entries.map(\.created) == [100, 300],
            "It should keep the creation time of each entry"
        )
        #expect(
            entries.map(\.updatedAt) == [200, 400],
            "It should carry the stored update time over to the renamed property"
        )
    }

    // MARK: - Private

    private func writeLegacyEntries(
        at storeURL: URL
    ) throws {
        let container = try ModelContainer(
            for: LegacySchema.WordwrapEntry.self,
            configurations: ModelConfiguration(url: storeURL)
        )

        container.mainContext.insert(LegacySchema.WordwrapEntry(entry: "one", created: 100, updated: 200))
        container.mainContext.insert(LegacySchema.WordwrapEntry(entry: "two", created: 300, updated: 400))
        try container.mainContext.save()
    }
}

// swiftlint:enable identifier_name
