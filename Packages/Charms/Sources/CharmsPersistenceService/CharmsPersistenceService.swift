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

/// A protocol for storing Charms content locally; the whole store is cleared on logout.
public protocol CharmsPersistenceServiceProtocol: AnyObject, Sendable {

    /// The SwiftData container that holds the catalogue, artwork, given charms and settings.
    var container: ModelContainer { get }

    /// Replaces the stored catalogue with the given charms, leaving the stored artwork alone.
    @MainActor
    func storeCatalogue(
        _ charms: [StorableCharm]
    ) throws

    /// Stores the artwork of a charm, replacing the previous one.
    @MainActor
    func storeArtwork(
        _ artwork: StorableCharmArtwork
    ) throws

    /// Returns whether the artwork of the charm is already stored.
    @MainActor
    func hasArtwork(
        charmID: String
    ) throws -> Bool

    /// Replaces the stored charms of the address and direction with the given ones.
    @MainActor
    func storeGivenCharms(
        address: String,
        direction: CharmDirection,
        charms: [StorableGivenCharm]
    ) throws

    /// Stores the Charm Case settings of an address, replacing the previous ones.
    @MainActor
    func storeSettings(
        _ settings: StorableCharmCaseSettings
    ) throws
}

actor CharmsPersistenceService: CharmsPersistenceServiceProtocol {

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
    func storeCatalogue(
        _ charms: [StorableCharm]
    ) throws {
        let context = container.mainContext

        for charm in charms {
            context.insert(Charm.makeCharm(storableCharm: charm))
        }

        try context.save()

        let identifiers = charms.map(\.charmID)

        try context.delete(
            model: Charm.self,
            where: #Predicate { !identifiers.contains($0.charmID) }
        )

        try context.save()
    }

    @MainActor
    func storeArtwork(
        _ artwork: StorableCharmArtwork
    ) throws {
        container.mainContext.insert(CharmArtwork.makeArtwork(storableArtwork: artwork))
        try container.mainContext.save()
    }

    @MainActor
    func hasArtwork(
        charmID: String
    ) throws -> Bool {
        let descriptor = FetchDescriptor<CharmArtwork>(
            predicate: #Predicate { $0.charmID == charmID }
        )

        return try container.mainContext.fetchCount(descriptor) > 0
    }

    @MainActor
    func storeGivenCharms(
        address: String,
        direction: CharmDirection,
        charms: [StorableGivenCharm]
    ) throws {
        let context = container.mainContext

        for charm in charms {
            context.insert(
                GivenCharm.makeGivenCharm(
                    address: address,
                    direction: direction,
                    storableCharm: charm
                )
            )
        }

        try context.save()

        let rawDirection = direction.rawValue
        let identifiers = charms.map(\.giftID)

        try context.delete(
            model: GivenCharm.self,
            where: #Predicate { model in
                model.address == address
                    && model.direction == rawDirection
                    && !identifiers.contains(model.giftID)
            }
        )

        try context.save()
    }

    @MainActor
    func storeSettings(
        _ settings: StorableCharmCaseSettings
    ) throws {
        container.mainContext.insert(CharmCaseSettings.makeSettings(storableSettings: settings))
        try container.mainContext.save()
    }

    // MARK: - Private

    private func setUpObservers() {
        logoutObservationTask = Task { [weak self, authSessionService] in
            for await _ in authSessionService.observeLogoutEvents() {
                await self?.clearStore()
            }
        }
    }

    @MainActor
    private func clearStore() {
        let context = container.mainContext

        do {
            try context.delete(model: Charm.self)
            try context.delete(model: CharmArtwork.self)
            try context.delete(model: GivenCharm.self)
            try context.delete(model: CharmCaseSettings.self)
            try context.save()
        } catch {
            print("Failed to clear storage on logout: \(error)")
        }
    }
}
