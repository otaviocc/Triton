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

import CharmsNetworkService
import Synchronization

final class CharmsNetworkServiceProtocolMock: CharmsNetworkServiceProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Method: Hashable {

        case fetchCatalogue
        case fetchArtwork
        case fetchReceivedCharms
        case fetchSentCharms
        case fetchSettings
        case giveCharm
        case setNoteHidden
        case deleteNote
        case updateSettings
    }

    enum Call: Hashable {

        case fetchCatalogue
        case fetchArtwork(charmID: String)
        case fetchReceivedCharms(address: String)
        case fetchSentCharms(address: String)
        case fetchSettings(address: String)
        case giveCharm(address: String, charmID: String, recipient: String, note: String?, isNotePrivate: Bool)
        case setNoteHidden(address: String, giftID: Int, isHidden: Bool)
        case deleteNote(address: String, giftID: Int)
        case updateSettings(address: String, isPublic: Bool?, showsSentCharms: Bool?)

        var method: Method {
            switch self {
            case .fetchCatalogue: .fetchCatalogue
            case .fetchArtwork: .fetchArtwork
            case .fetchReceivedCharms: .fetchReceivedCharms
            case .fetchSentCharms: .fetchSentCharms
            case .fetchSettings: .fetchSettings
            case .giveCharm: .giveCharm
            case .setNoteHidden: .setNoteHidden
            case .deleteNote: .deleteNote
            case .updateSettings: .updateSettings
            }
        }
    }

    private struct State {

        var calls: [Call] = []
        var failures: [Method: any Error]
        var suspendsCalls: Bool
        var continuations: [CheckedContinuation<Void, Never>] = []
    }

    // MARK: - Properties

    private let state: Mutex<State>
    private let content = AsyncStream<FetchedCharmsContent>.makeStream()

    var calls: [Call] {
        state.withLock { $0.calls }
    }

    // MARK: - Lifecycle

    init(
        failures: [Method: any Error] = [:],
        suspendsCalls: Bool = false
    ) {
        state = Mutex(State(failures: failures, suspendsCalls: suspendsCalls))
    }

    convenience init(
        failingMethods: Set<Method>
    ) {
        self.init(
            failures: Dictionary(uniqueKeysWithValues: failingMethods.map { ($0, Failure()) })
        )
    }

    // MARK: - Public

    func contentStream() -> AsyncStream<FetchedCharmsContent> {
        content.stream
    }

    func fetchCatalogue() async throws {
        try await record(.fetchCatalogue)
    }

    func fetchArtwork(
        charmID: String
    ) async throws {
        try await record(.fetchArtwork(charmID: charmID))
    }

    func fetchReceivedCharms(
        for address: String
    ) async throws {
        try await record(.fetchReceivedCharms(address: address))
    }

    func fetchSentCharms(
        for address: String
    ) async throws {
        try await record(.fetchSentCharms(address: address))
    }

    func fetchSettings(
        for address: String
    ) async throws {
        try await record(.fetchSettings(address: address))
    }

    func giveCharm(
        address: String,
        charmID: String,
        recipient: String,
        note: String?,
        isNotePrivate: Bool
    ) async throws {
        try await record(
            .giveCharm(
                address: address,
                charmID: charmID,
                recipient: recipient,
                note: note,
                isNotePrivate: isNotePrivate
            )
        )
    }

    func setNoteHidden(
        address: String,
        giftID: Int,
        isHidden: Bool
    ) async throws {
        try await record(.setNoteHidden(address: address, giftID: giftID, isHidden: isHidden))
    }

    func deleteNote(
        address: String,
        giftID: Int
    ) async throws {
        try await record(.deleteNote(address: address, giftID: giftID))
    }

    func updateSettings(
        address: String,
        isPublic: Bool?,
        showsSentCharms: Bool?
    ) async throws {
        try await record(
            .updateSettings(address: address, isPublic: isPublic, showsSentCharms: showsSentCharms)
        )
    }

    func emit(
        _ fetched: FetchedCharmsContent
    ) {
        content.continuation.yield(fetched)
    }

    func stopFailing() {
        state.withLock { $0.failures = [:] }
    }

    func resume() {
        let continuations = state.withLock { state in
            defer { state.continuations = [] }
            state.suspendsCalls = false
            return state.continuations
        }

        continuations.forEach { $0.resume() }
    }

    // MARK: - Private

    private func record(
        _ call: Call
    ) async throws {
        state.withLock { $0.calls.append(call) }

        await withCheckedContinuation { continuation in
            let isSuspended = state.withLock { state in
                if state.suspendsCalls {
                    state.continuations.append(continuation)
                }

                return state.suspendsCalls
            }

            if !isSuspended {
                continuation.resume()
            }
        }

        try Task.checkCancellation()

        if let failure = state.withLock({ $0.failures[call.method] }) {
            throw failure
        }
    }
}
