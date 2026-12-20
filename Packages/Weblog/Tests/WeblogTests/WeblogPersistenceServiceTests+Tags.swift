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

import Testing
import WeblogPersistenceService

extension WeblogPersistenceServiceTests {

    @Test
    func `It should store a tag shared by several entries once`() throws {
        // Given
        let persistenceService = makePersistenceService()

        // When
        try persistenceService.storeEntries(
            address: "alice",
            entries: [
                makeStorableEntry(id: "hello", tags: ["swift"]),
                makeStorableEntry(id: "world", tags: ["swift", "ios"])
            ]
        )

        // Then
        #expect(
            try fetchTags(in: persistenceService) == ["ios", "swift"],
            "It should not duplicate a tag used by more than one entry"
        )
    }

    @Test
    func `It should replace only the tags of the stored address`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(id: "hello", tags: ["old"])]
        )
        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(id: "bobs-post", address: "bob", tags: ["cooking"])]
        )

        // When
        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(id: "hello", tags: ["swift"])]
        )

        // Then
        #expect(
            try storedTags(in: persistenceService) == ["alice/swift", "bob/cooking"],
            "It should replace the tags of the stored address and leave the tags of other addresses intact"
        )
        #expect(
            try fetchEntries(in: persistenceService).first { $0.id == "bobs-post" }?.tags == ["cooking"],
            "It should keep the tags on the entries of other addresses"
        )
    }

    @Test
    func `It should let two addresses hold a tag with the same title`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(id: "hello", tags: ["swift"])]
        )

        // When
        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(id: "bobs-post", address: "bob", tags: ["swift"])]
        )

        // Then
        #expect(
            try storedTags(in: persistenceService) == ["alice/swift", "bob/swift"],
            "It should store one tag row per address, because tags are unique on address and title"
        )
    }

    @Test
    func `It should fetch only the tags of the given address sorted by title`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(id: "hello", tags: ["swift", "ios"])]
        )
        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(id: "bobs-post", address: "bob", tags: ["cooking", "apple"])]
        )

        // When
        let aliceTags = try fetchTags(in: persistenceService, for: "alice")
        let bobTags = try fetchTags(in: persistenceService, for: "bob")

        // Then
        #expect(
            aliceTags == ["ios", "swift"] && bobTags == ["apple", "cooking"],
            "It should return each address only its own tags, in alphabetical order"
        )
    }
}

// swiftlint:enable identifier_name
