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
import PastebinPersistenceService
import PastebinRepository
import SessionServiceInterface
import Testing
@testable import PastebinNetworkService

extension PastebinRepositoryTests {

    @Test
    func `It should persist the lists the stream emits for the current address`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        networkService.emit([
            PasteResponse(title: "notes", content: "Notes", modifiedOn: 100, listed: true),
            PasteResponse(title: "todo", content: "Todo", modifiedOn: 200, listed: false)
        ])

        await wait { (try? fetchPastes(in: repository).count) == 2 }

        // Then
        let pastes = try fetchPastes(in: repository)

        #expect(
            pastes.map(\.title) == ["notes", "todo"],
            "It should store every emitted paste"
        )
        #expect(
            pastes.allSatisfy { $0.address == "alice" },
            "It should store the pastes under the current address"
        )
        #expect(
            pastes.map(\.content) == ["Notes", "Todo"],
            "It should store the content of each paste"
        )
        #expect(
            pastes.map(\.timestamp) == [100, 200],
            "It should store the modification time of each paste as its timestamp"
        )
        #expect(
            pastes.map(\.listed) == [true, false],
            "It should store the listed flag of each paste"
        )
    }

    @Test
    func `It should store each list under the session address at the moment it arrives`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            sessionService: sessionService
        )

        networkService.emit([makePasteResponse(title: "notes")])
        await wait { (try? fetchPastes(in: repository).isEmpty) == false }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit([makePasteResponse(title: "todo")])

        await wait { (try? fetchPastes(in: repository).contains { $0.address == "bob" }) == true }

        // Then
        let pastes = try fetchPastes(in: repository)

        #expect(
            pastes.filter { $0.address == "alice" }.map(\.title) == ["notes"],
            "It should keep the first list under the address it arrived for"
        )
        #expect(
            pastes.filter { $0.address == "bob" }.map(\.title) == ["todo"],
            "It should store the second list under the new address"
        )
    }

    @Test
    func `It should skip the lists the stream emits while logged out`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: false)
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: authSessionService,
            sessionService: sessionService
        )

        networkService.emit([makePasteResponse(title: "notes")])
        networkService.emit([makePasteResponse(title: "notes")])
        await wait { authSessionService.isLoggedInReadCount >= 2 }

        // When
        await sessionService.setSelectedAddress("bob")
        await authSessionService.setAccessToken("token")
        networkService.emit([makePasteResponse(title: "todo")])

        await wait { (try? fetchPastes(in: repository).isEmpty) == false }

        // Then
        let pastes = try fetchPastes(in: repository)

        #expect(
            !pastes.contains { $0.address == "alice" },
            "It should not store the lists emitted while logged out"
        )
        #expect(
            pastes.map { "\($0.address)/\($0.title)" } == ["bob/todo"],
            "It should store the list emitted after logging in"
        )
    }

    @Test
    func `It should skip the lists the stream emits without an address`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .notSet)
        let repository = makeRepository(
            networkService: networkService,
            sessionService: sessionService
        )

        networkService.emit([makePasteResponse(title: "notes")])
        await wait { sessionService.addressReadCount >= 1 }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit([makePasteResponse(title: "todo")])

        await wait { (try? fetchPastes(in: repository).isEmpty) == false }

        // Then
        #expect(
            try fetchPastes(in: repository).map { "\($0.address)/\($0.title)" } == ["bob/todo"],
            "It should only store the list emitted once an address is set"
        )
    }

    @Test
    func `It should be deallocated while it is still observing the network stream`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        weak var weakRepository: AnyObject?

        do {
            let repository = makeRepository(
                networkService: networkService,
                persistenceService: persistenceService
            )
            weakRepository = repository as AnyObject

            networkService.emit([makePasteResponse(title: "notes")])

            await wait { (try? fetchPastes(in: repository).count) == 1 }

            #expect(
                try fetchPastes(in: repository).count == 1,
                "It should be observing the network stream"
            )
        }

        // When
        await wait { weakRepository == nil }

        // Then
        #expect(
            weakRepository == nil,
            "It should not be kept alive by its observation task"
        )
    }
}

// swiftlint:enable identifier_name
