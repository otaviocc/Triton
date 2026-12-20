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

import AuthSessionServiceInterface
import Foundation
import SwiftData

/// A protocol for managing pictures persistence operations.
///
/// This protocol defines the interface for local storage operations of pictures
/// using SwiftData. It handles storing, updating, and deleting picture collections
/// in the local database, as well as managing data cleanup when users log out.
///
/// The service maintains a complete sync of picture collections from the remote server,
/// automatically removing pictures that no longer exist remotely to keep local storage
/// consistent with the server state. All mutation operations are constrained to the
/// main actor to ensure thread safety with SwiftData operations and UI updates.
public protocol PicsPersistenceServiceProtocol: AnyObject, Sendable {

    /// The SwiftData model container for pictures persistence.
    ///
    /// This container manages the SQLite database and provides the context
    /// for all SwiftData operations related to picture storage. The container
    /// handles unique constraints to prevent duplicate pictures based on their
    /// unique identifiers.
    var container: ModelContainer { get }

    /// Stores multiple pictures in the persistent container with synchronization.
    ///
    /// This method performs a comprehensive sync operation:
    /// 1. Inserts or updates the provided pictures in local storage
    /// 2. Replaces the stored tags of the address with the tags of the provided pictures,
    ///    leaving the tags of other addresses untouched
    /// 3. Removes any locally stored pictures that are no longer present in the provided array
    ///
    /// This ensures the local storage accurately reflects the current state of
    /// pictures available on the remote server, removing any pictures that may have been
    /// deleted remotely since the last sync.
    ///
    /// - Parameters:
    ///   - address: The address the pictures were fetched for. Only this address's cached pictures
    ///     are pruned, and only its tags are replaced.
    ///   - pictures: An array of `StorablePicture` objects to store locally.
    /// - Throws: SwiftData persistence errors or validation errors during storage operations.
    @MainActor
    func storePictures(
        address: String,
        pictures: [StorablePicture]
    ) throws

    /// Deletes a specific picture from local storage.
    ///
    /// - Parameters:
    ///   - address: The OMG.LOL address that owns the picture.
    ///   - pictureID: The unique identifier of the picture to delete.
    ///
    /// - Throws: SwiftData persistence errors if the deletion fails.
    @MainActor
    func deletePicture(
        address: String,
        pictureID: String
    ) throws
}

actor PicsPersistenceService: PicsPersistenceServiceProtocol {

    // MARK: - Properties

    let container: ModelContainer
    private let authSessionService: any AuthSessionServiceProtocol
    private var logoutObservationTask: Task<Void, Never>?

    // MARK: - Lifecycle

    init(
        container: ModelContainer,
        authSessionService: any AuthSessionServiceProtocol
    ) {
        self.container = container
        self.authSessionService = authSessionService

        Task { await setUpObservers() }
    }

    deinit {
        logoutObservationTask?.cancel()
    }

    // MARK: - Public

    @MainActor
    func storePictures(
        address: String,
        pictures: [StorablePicture]
    ) throws {
        try storePictures(address: address, pictures)
        try removeDeletedPictures(address: address, pictures)
    }

    @MainActor
    func deletePicture(
        address: String,
        pictureID: String
    ) throws {
        let predicate = #Predicate<SomePicture> { picture in
            picture.id == pictureID && picture.address == address
        }

        try container.mainContext.delete(
            model: SomePicture.self,
            where: predicate
        )

        try container.mainContext.save()
    }

    // MARK: - Private

    @MainActor
    private func storePictures(
        address: String,
        _ pictures: [StorablePicture]
    ) throws {
        try removeTags(address: address)

        for picture in pictures {
            try storePicture(address: address, picture: picture)
        }
    }

    @MainActor
    private func storePicture(
        address: String,
        picture: StorablePicture
    ) throws {
        let model = SomePicture.makePicture(storablePicture: picture)
        container.mainContext.insert(model)
        storeTags(address: address, picture.tags)
        try container.mainContext.save()
    }

    @MainActor
    private func removeTags(
        address: String
    ) throws {
        try container.mainContext.delete(
            model: SomeTag.self,
            where: #Predicate<SomeTag> { tag in
                tag.address == address
            }
        )
    }

    @MainActor
    private func removeDeletedPictures(
        address: String,
        _ pictures: [StorablePicture]
    ) throws {
        let predicate: Predicate<SomePicture>

        if pictures.isEmpty {
            predicate = #Predicate<SomePicture> { picture in
                picture.address == address
            }
        } else {
            let entryIDs = pictures.map(\.id)

            predicate = #Predicate<SomePicture> { picture in
                picture.address == address && !entryIDs.contains(picture.id)
            }
        }

        try container.mainContext.delete(
            model: SomePicture.self,
            where: predicate
        )

        try container.mainContext.save()
    }

    @MainActor
    private func storeTags(
        address: String,
        _ tags: [String]
    ) {
        for title in tags {
            container.mainContext.insert(
                SomeTag.makeTag(address: address, title: title)
            )
        }
    }

    private func setUpObservers() {
        logoutObservationTask = Task { [weak self, authSessionService] in
            for await _ in authSessionService.observeLogoutEvents() {
                Task { @MainActor [weak self] in
                    do {
                        try self?.container.mainContext.delete(model: SomePicture.self)
                        try self?.container.mainContext.delete(model: SomeTag.self)
                        try self?.container.mainContext.save()
                    } catch {
                        print("Failed to clear storage on logout: \(error)")
                    }
                }
            }
        }
    }
}
