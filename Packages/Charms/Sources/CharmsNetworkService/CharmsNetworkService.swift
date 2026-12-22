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

import Foundation
import MicroClient
import OMGAPI

/// A protocol for fetching and changing Charms content on omg.lol.
public protocol CharmsNetworkServiceProtocol: AnyObject, Sendable {

    /// Provides the single stream every fetch emits its content through.
    func contentStream() -> AsyncStream<FetchedCharmsContent>

    /// Fetches every charm in the catalogue and emits them through the stream.
    func fetchCatalogue() async throws

    /// Fetches the artwork of a charm and emits it through the stream.
    func fetchArtwork(
        charmID: String
    ) async throws

    /// Fetches the charms the address received and emits them through the stream.
    func fetchReceivedCharms(
        for address: String
    ) async throws

    /// Fetches the charms the address gave and emits them through the stream.
    func fetchSentCharms(
        for address: String
    ) async throws

    /// Fetches the Charm Case settings of the address and emits them through the stream.
    func fetchSettings(
        for address: String
    ) async throws

    /// Gives a charm to another address.
    ///
    /// - Throws: `CharmsNetworkServiceError.rejected(message:)` when the server explains its refusal,
    ///   or the client's error otherwise.
    func giveCharm(
        address: String,
        charmID: String,
        recipient: String,
        note: String?,
        isNotePrivate: Bool
    ) async throws

    /// Hides or shows the note of a charm the address received.
    func setNoteHidden(
        address: String,
        giftID: Int,
        isHidden: Bool
    ) async throws

    /// Irreversibly deletes the note of a charm the address received, keeping the charm.
    func deleteNote(
        address: String,
        giftID: Int
    ) async throws

    /// Updates the Charm Case settings, leaving each `nil` one unchanged, and emits the result through the stream.
    func updateSettings(
        address: String,
        isPublic: Bool?,
        showsSentCharms: Bool?
    ) async throws
}

actor CharmsNetworkService: CharmsNetworkServiceProtocol {

    // MARK: - Properties

    private let networkClient: NetworkClientProtocol
    private let contentStreamContinuation: AsyncStream<FetchedCharmsContent>.Continuation
    private let contentAsyncStream: AsyncStream<FetchedCharmsContent>

    // MARK: - Lifecycle

    init(
        networkClient: NetworkClientProtocol
    ) {
        self.networkClient = networkClient

        let (stream, continuation) = AsyncStream<FetchedCharmsContent>.makeStream()
        contentAsyncStream = stream
        contentStreamContinuation = continuation
    }

    // MARK: - Public

    nonisolated func contentStream() -> AsyncStream<FetchedCharmsContent> {
        contentAsyncStream
    }

    func fetchCatalogue() async throws {
        let response = try await networkClient.run(
            CharmsRequestFactory.makeCharmsRequest()
        )

        contentStreamContinuation.yield(
            .catalogue(response.value.response.charms.map(CharmResponse.init))
        )
    }

    func fetchArtwork(
        charmID: String
    ) async throws {
        let response = try await networkClient.run(
            CharmsRequestFactory.makeCharmRequest(
                charm: charmID
            )
        )

        contentStreamContinuation.yield(
            .artwork(
                CharmArtworkResponse(
                    charmID: charmID,
                    svg: response.value.response.charm.svg
                )
            )
        )
    }

    func fetchReceivedCharms(
        for address: String
    ) async throws {
        let response = try await networkClient.run(
            CharmsRequestFactory.makeReceivedCharmsRequest(
                address: address
            )
        )

        contentStreamContinuation.yield(
            .receivedCharms(
                address: address,
                charms: response.value.response.charms.map(GivenCharmResponse.init)
            )
        )
    }

    func fetchSentCharms(
        for address: String
    ) async throws {
        let response = try await networkClient.run(
            CharmsRequestFactory.makeSentCharmsRequest(
                address: address
            )
        )

        contentStreamContinuation.yield(
            .sentCharms(
                address: address,
                charms: response.value.response.charms.map(GivenCharmResponse.init)
            )
        )
    }

    func fetchSettings(
        for address: String
    ) async throws {
        let response = try await networkClient.run(
            CharmsRequestFactory.makeSettingsRequest(
                address: address
            )
        )

        yieldSettings(
            response.value,
            for: address
        )
    }

    func giveCharm(
        address: String,
        charmID: String,
        recipient: String,
        note: String?,
        isNotePrivate: Bool
    ) async throws {
        do {
            _ = try await networkClient.run(
                CharmsRequestFactory.makeGiveCharmRequest(
                    address: address,
                    charm: charmID,
                    recipient: recipient,
                    note: note,
                    isNotePrivate: isNotePrivate
                )
            )
        } catch {
            throw Self.makeRejection(from: error) ?? error
        }
    }

    func setNoteHidden(
        address: String,
        giftID: Int,
        isHidden: Bool
    ) async throws {
        _ = try await networkClient.run(
            CharmsRequestFactory.makeUpdateNoteRequest(
                address: address,
                id: giftID,
                isHidden: isHidden
            )
        )
    }

    func deleteNote(
        address: String,
        giftID: Int
    ) async throws {
        _ = try await networkClient.run(
            CharmsRequestFactory.makeDeleteNoteRequest(
                address: address,
                id: giftID
            )
        )
    }

    func updateSettings(
        address: String,
        isPublic: Bool?,
        showsSentCharms: Bool?
    ) async throws {
        let response = try await networkClient.run(
            CharmsRequestFactory.makeUpdateSettingsRequest(
                address: address,
                isPublic: isPublic,
                showsSent: showsSentCharms
            )
        )

        yieldSettings(
            response.value,
            for: address
        )
    }

    // MARK: - Private

    private static func makeRejection(
        from error: any Error
    ) -> CharmsNetworkServiceError? {
        guard
            case let NetworkClientError.unacceptableStatusCode(_, _, data?) = error,
            let rejection = try? JSONDecoder().decode(RejectionResponse.self, from: data)
        else {
            return nil
        }

        return .rejected(message: rejection.response.message)
    }

    private func yieldSettings(
        _ response: CharmSettingsResponse,
        for address: String
    ) {
        contentStreamContinuation.yield(
            .settings(
                address: address,
                settings: CharmCaseSettingsResponse(
                    settingsResponse: response.response.settings
                )
            )
        )
    }
}

// MARK: - Private

private extension CharmResponse {

    init(
        charmResponse: CharmsResponse.Response.CharmResponse
    ) {
        id = charmResponse.id
        name = charmResponse.name
        details = charmResponse.description
        category = charmResponse.category
        categoryName = charmResponse.categoryName
        isGiveable = charmResponse.giveable
        isAutomatic = charmResponse.automatic
        timesGiven = charmResponse.timesGiven
        url = charmResponse.url
    }
}

private extension GivenCharmResponse {

    init(
        charmResponse: CharmCaseResponse.Response.CharmResponse
    ) {
        id = charmResponse.id
        charmID = charmResponse.charm
        name = charmResponse.name
        sender = charmResponse.sender
        recipient = charmResponse.recipient
        isSenderFormerMember = charmResponse.fromFormerMember
        isRecipientFormerMember = charmResponse.toFormerMember
        given = Double(charmResponse.timestamp)
        note = charmResponse.note
        isNotePrivate = charmResponse.notePrivate
        isNoteHidden = charmResponse.noteHidden
    }
}

private extension CharmCaseSettingsResponse {

    init(
        settingsResponse: CharmSettingsResponse.Response.SettingsResponse
    ) {
        isPublic = settingsResponse.isPublic
        showsSentCharms = settingsResponse.showSent
    }
}
