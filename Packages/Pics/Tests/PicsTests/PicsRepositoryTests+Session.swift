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
import PicsRepository
import SessionServiceInterface
import SessionServiceTestSupport
import Testing

extension PicsRepositoryTests {

    @Test
    func `It should not fetch when logged out`() async throws {
        // Given
        let networkService = PicsNetworkServiceProtocolMock(pictures: [makePictureResponse(id: "pic-2")])
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1")]
        )

        // When
        try await repository.fetchPictures()

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
        #expect(
            try fetchPictures(in: repository).map(\.id) == ["pic-1"],
            "It should not change the store"
        )
    }

    @Test(arguments: Operation.allCases)
    func `It should throw without calling the network when changing a picture while logged out`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = PicsNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1")]
        )

        // When
        await #expect(
            throws: PicsRepositoryError.notLoggedIn,
            "It should report that the user is logged out"
        ) {
            try await operation.perform(on: repository)
        }

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should not call the network"
        )
        #expect(
            try fetchPictures(in: repository).map(\.id) == ["pic-1"],
            "It should not change the store, so a deletion keeps the local picture"
        )
    }

    @Test
    func `It should store the pictures under the address they were fetched for`() async throws {
        // Given
        let networkService = PicsNetworkServiceProtocolMock(
            pictures: [makePictureResponse(id: "pic-2")],
            suspendsCalls: true
        )
        let persistenceService = makePersistenceService()
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            sessionService: sessionService
        )

        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1")]
        )
        try persistenceService.storePictures(
            address: "bob",
            pictures: [makeStorablePicture(id: "pic-9", address: "bob")]
        )

        let fetch = Task { try await repository.fetchPictures() }
        await wait { !networkService.calls.isEmpty }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.resumeSuspendedCalls()
        try await fetch.value

        // Then
        #expect(
            networkService.calls == [.fetchPictures(address: "alice")],
            "It should fetch for the address in the session when the fetch started"
        )
        #expect(
            try fetchPictures(in: repository).map { "\($0.address)/\($0.id)" } == [
                "alice/pic-2",
                "bob/pic-9"
            ],
            "It should replace the pictures of alice and leave the pictures of bob untouched"
        )
    }

    @Test(arguments: [Address.address(current: "alice"), .notSet])
    func `It should fetch the given address and store its pictures under it, whatever the session address`(
        sessionAddress: Address
    ) async throws {
        // Given
        let networkService = PicsNetworkServiceProtocolMock(
            pictures: [makePictureResponse(id: "pic-10", address: "bob")]
        )
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            sessionService: SessionServiceProtocolMock(address: sessionAddress)
        )

        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1")]
        )
        try persistenceService.storePictures(
            address: "bob",
            pictures: [makeStorablePicture(id: "pic-9", address: "bob")]
        )

        // When
        try await repository.fetchPictures(for: "bob")

        // Then
        #expect(
            networkService.calls == [.fetchPictures(address: "bob")],
            "It should fetch for the given address, not the address in the session"
        )
        #expect(
            try fetchPictures(in: repository).map { "\($0.address)/\($0.id)" } == [
                "alice/pic-1",
                "bob/pic-10"
            ],
            "It should replace the pictures of bob and leave the pictures of alice untouched"
        )
    }

    @Test
    func `It should not fetch the given address when logged out`() async throws {
        // Given
        let networkService = PicsNetworkServiceProtocolMock(
            pictures: [makePictureResponse(id: "pic-10", address: "bob")]
        )
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        try persistenceService.storePictures(
            address: "bob",
            pictures: [makeStorablePicture(id: "pic-9", address: "bob")]
        )

        // When
        try await repository.fetchPictures(for: "bob")

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
        #expect(
            try fetchPictures(in: repository).map(\.id) == ["pic-9"],
            "It should not change the store"
        )
    }
}

// swiftlint:enable identifier_name
