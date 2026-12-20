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

import StatusPersistenceService
import Testing

extension StatusPersistenceServiceTests {

    @Test
    func `It should store each muted address once`() throws {
        // Given
        let persistenceService = makePersistenceService()

        // When
        try persistenceService.muteAddress(address: "alice")
        try persistenceService.muteAddress(address: "bob")
        try persistenceService.muteAddress(address: "alice")

        // Then
        #expect(
            try fetchMutedAddresses(in: persistenceService) == ["alice", "bob"],
            "It should insert each muted address and not duplicate one muted twice"
        )
    }

    @Test
    func `It should only unmute the given address`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.muteAddress(address: "alice")
        try persistenceService.muteAddress(address: "bob")

        // When
        try persistenceService.unmuteAddress(address: "alice")
        try persistenceService.unmuteAddress(address: "carol")

        // Then
        #expect(
            try fetchMutedAddresses(in: persistenceService) == ["bob"],
            "It should delete the given address, keep the others and ignore an address that is not muted"
        )
    }

    @Test
    func `It should store each muted keyword once`() throws {
        // Given
        let persistenceService = makePersistenceService()

        // When
        try persistenceService.muteKeyword(keyword: "spoiler")
        try persistenceService.muteKeyword(keyword: "crypto")
        try persistenceService.muteKeyword(keyword: "spoiler")

        // Then
        #expect(
            try fetchMutedKeywords(in: persistenceService) == ["crypto", "spoiler"],
            "It should insert each muted keyword and not duplicate one muted twice"
        )
    }

    @Test
    func `It should only unmute the given keyword`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.muteKeyword(keyword: "spoiler")
        try persistenceService.muteKeyword(keyword: "crypto")

        // When
        try persistenceService.unmuteKeyword(keyword: "spoiler")
        try persistenceService.unmuteKeyword(keyword: "weather")

        // Then
        #expect(
            try fetchMutedKeywords(in: persistenceService) == ["crypto"],
            "It should delete the given keyword, keep the others and ignore a keyword that is not muted"
        )
    }
}

// swiftlint:enable identifier_name
