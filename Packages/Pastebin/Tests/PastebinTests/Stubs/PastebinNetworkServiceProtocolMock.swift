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

import PastebinNetworkService
import Synchronization

final class PastebinNetworkServiceProtocolMock: PastebinNetworkServiceProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Method: Hashable {

        case fetchPastes
        case createOrUpdatePaste
        case deletePaste
    }

    enum Call: Equatable {

        case fetchPastes(address: String)
        case createOrUpdatePaste(address: String, title: String, content: String, listed: Bool)
        case deletePaste(address: String, title: String)

        var method: Method {
            switch self {
            case .fetchPastes: .fetchPastes
            case .createOrUpdatePaste: .createOrUpdatePaste
            case .deletePaste: .deletePaste
            }
        }
    }

    // MARK: - Properties

    private let failingMethods: Set<Method>
    private let recordedCalls = Mutex<[Call]>([])
    private let pastes = AsyncStream<[PasteResponse]>.makeStream()

    var calls: [Call] {
        recordedCalls.withLock { $0 }
    }

    // MARK: - Lifecycle

    init(
        shouldFail: Bool = false,
        failingMethods: Set<Method> = []
    ) {
        self.failingMethods = shouldFail ? [.fetchPastes, .createOrUpdatePaste, .deletePaste] : failingMethods
    }

    // MARK: - Public

    func pastesStream() -> AsyncStream<[PasteResponse]> {
        pastes.stream
    }

    func fetchPastes(
        for address: String
    ) async throws {
        try record(.fetchPastes(address: address))
    }

    func createOrUpdatePaste(
        address: String,
        title: String,
        content: String,
        listed: Bool
    ) async throws {
        try record(.createOrUpdatePaste(address: address, title: title, content: content, listed: listed))
    }

    func deletePaste(
        address: String,
        title: String
    ) async throws {
        try record(.deletePaste(address: address, title: title))
    }

    func emit(
        _ pastes: [PasteResponse]
    ) {
        self.pastes.continuation.yield(pastes)
    }

    // MARK: - Private

    private func record(
        _ call: Call
    ) throws {
        recordedCalls.withLock { $0.append(call) }

        if failingMethods.contains(call.method) {
            throw Failure()
        }
    }
}
