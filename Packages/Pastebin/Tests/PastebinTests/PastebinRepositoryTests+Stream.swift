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

import AuthSessionServiceTestSupport
import Foundation
import PastebinPersistenceService
import PastebinRepository
import SessionServiceInterface
import SessionServiceTestSupport
import Testing
@testable import PastebinNetworkService

extension PastebinRepositoryTests {

    @Test
    func `It should persist the lists the stream emits under the address they were fetched for`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        networkService.emit(
            FetchedPastes(
                address: "alice",
                pastes: [
                    PasteResponse(title: "notes", content: "Notes", modifiedOn: 100, listed: true),
                    PasteResponse(title: "todo", content: "Todo", modifiedOn: 200, listed: false)
                ]
            )
        )

        await wait { (try? fetchPastes(in: repository).count) == 2 }

        // Then
        let pastes = try fetchPastes(in: repository)

        #expect(
            pastes.map(\.title) == ["notes", "todo"],
            "It should store every emitted paste"
        )
        #expect(
            pastes.allSatisfy { $0.address == "alice" },
            "It should store the pastes under the address they were fetched for"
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
    func `It should store a list that arrives late under the address it was fetched for`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            sessionService: sessionService
        )

        networkService.emit(makeFetchedPastes(address: "alice", titles: ["notes"]))
        await wait { (try? fetchPastes(in: repository).isEmpty) == false }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit(makeFetchedPastes(address: "alice", titles: ["notes", "todo"]))

        await wait { (try? fetchPastes(in: repository).count) == 2 }

        // Then
        let pastes = try fetchPastes(in: repository)

        #expect(
            pastes.filter { $0.address == "alice" }.map(\.title) == ["notes", "todo"],
            "It should store the late list under the address it was fetched for"
        )
        #expect(
            !pastes.contains { $0.address == "bob" },
            "It should not store the late list under the new session address"
        )
    }

    @Test
    func `It should skip the lists the stream emits while logged out`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: false)
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: authSessionService
        )

        networkService.emit(makeFetchedPastes(address: "alice", titles: ["notes"]))
        networkService.emit(makeFetchedPastes(address: "alice", titles: ["notes"]))
        await wait { authSessionService.isLoggedInReadCount >= 2 }

        // When
        await authSessionService.setAccessToken("token")
        networkService.emit(makeFetchedPastes(address: "bob", titles: ["todo"]))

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
    func `It should store the lists the stream emits even when the session has no address`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        networkService.emit(makeFetchedPastes(address: "bob", titles: ["todo"]))

        await wait { (try? fetchPastes(in: repository).isEmpty) == false }

        // Then
        #expect(
            try fetchPastes(in: repository).map { "\($0.address)/\($0.title)" } == ["bob/todo"],
            "It should store the list under the address it was fetched for"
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

            networkService.emit(makeFetchedPastes(address: "alice", titles: ["notes"]))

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
