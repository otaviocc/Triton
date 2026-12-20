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
import PicsPersistenceService
import SwiftData
import Testing

extension PicsPersistenceServiceTests {

    @Test
    func `It should open a store written before tags were scoped per address and keep its pictures`() throws {
        // Given
        let storeURL = URL.temporaryDirectory.appending(path: "pics-\(UUID().uuidString).store")
        defer { removeStore(at: storeURL) }

        try writeLegacyStore(at: storeURL)

        // When
        let container = try ModelContainer(
            for: SomePicture.self, SomeTag.self,
            configurations: ModelConfiguration(url: storeURL)
        )

        // Then
        let pictures = try container.mainContext.fetch(FetchDescriptor<SomePicture>())

        #expect(
            pictures.map { "\($0.address)/\($0.id)/\($0.tags)" } == ["alice/pic-1/[\"sunset\"]"],
            "It should keep the pictures of the old store"
        )
        #expect(
            try container.mainContext.fetch(SomeTag.fetchDescriptor(for: "alice")).isEmpty,
            "It should not show the unscoped tags of the old store to any address"
        )

        // When
        container.mainContext.insert(SomeTag(address: "alice", title: "sunset"))
        try container.mainContext.save()

        // Then
        #expect(
            try container.mainContext.fetch(SomeTag.fetchDescriptor(for: "alice")).map(\.title) == ["sunset"],
            "It should store a tag of an address with the title of an old tag"
        )
    }
}

// MARK: - Legacy

private enum LegacyStore {

    @Model
    final class SomePicture {

        var id: String
        var address: String
        var created: Double
        var mime: String
        var size: Double
        var url: String
        var somePicsURL: String
        var caption: String?
        var alt: String?
        var tags: [String]

        #Unique<SomePicture>([\.id])

        init(
            id: String,
            address: String,
            tags: [String]
        ) {
            self.id = id
            self.address = address
            created = 1_700_000_000
            mime = "image/jpeg"
            size = 1024
            url = "https://cdn.some.pics/\(address)/\(id).jpg"
            somePicsURL = "https://some.pics/\(address)/\(id)"
            caption = "Caption"
            alt = "Alt text"
            self.tags = tags
        }
    }

    @Model
    final class SomeTag {

        var title: String

        #Unique<SomeTag>([\.title])

        init(
            title: String
        ) {
            self.title = title
        }
    }
}

// MARK: - Private

private extension PicsPersistenceServiceTests {

    func writeLegacyStore(
        at url: URL
    ) throws {
        let schema = Schema([LegacyStore.SomePicture.self, LegacyStore.SomeTag.self])
        let container = try ModelContainer(
            for: schema,
            configurations: ModelConfiguration(schema: schema, url: url)
        )
        let context = ModelContext(container)

        context.insert(LegacyStore.SomePicture(id: "pic-1", address: "alice", tags: ["sunset"]))
        context.insert(LegacyStore.SomeTag(title: "sunset"))
        try context.save()
    }

    func removeStore(
        at url: URL
    ) {
        for suffix in ["", "-shm", "-wal"] {
            try? FileManager.default.removeItem(
                at: URL(filePath: url.path() + suffix)
            )
        }
    }
}

// swiftlint:enable identifier_name
