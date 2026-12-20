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
import PicsPersistenceService
import PicsRepository
import SwiftData
import Synchronization

final class PicsRepositoryProtocolMock: PicsRepositoryProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Method: Hashable {

        case fetchPictures
        case fetchAddressPictures
        case uploadPicture
        case updatePicture
        case deletePicture
    }

    enum Call: Equatable {

        case fetchPictures
        case fetchAddressPictures(address: String)
        case uploadPicture(address: String, data: Data, caption: String, alt: String, isHidden: Bool, tags: [String])
        case updatePicture(address: String, pictureID: String, caption: String, alt: String, tags: [String])
        case deletePicture(address: String, pictureID: String)

        var method: Method {
            switch self {
            case .fetchPictures: .fetchPictures
            case .fetchAddressPictures: .fetchAddressPictures
            case .uploadPicture: .uploadPicture
            case .updatePicture: .updatePicture
            case .deletePicture: .deletePicture
            }
        }
    }

    private struct State {

        var calls: [Call] = []
        var isSuspendingCalls: Bool
        var suspendedCalls: [CheckedContinuation<Void, Never>] = []
    }

    // MARK: - Properties

    let picturesContainer: ModelContainer

    private let failingMethods: Set<Method>
    private let state: Mutex<State>

    var calls: [Call] {
        state.withLock { $0.calls }
    }

    // MARK: - Lifecycle

    init(
        failingMethods: Set<Method> = [],
        suspendsCalls: Bool = false
    ) {
        self.failingMethods = failingMethods
        state = Mutex(State(isSuspendingCalls: suspendsCalls))

        guard let container = try? ModelContainer(
            for: SomePicture.self, SomeTag.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        ) else {
            fatalError("Failed to create the in-memory pictures container")
        }

        picturesContainer = container
    }

    // MARK: - Public

    func fetchPictures() async throws {
        try await perform(.fetchPictures)
    }

    func fetchPictures(
        for address: String
    ) async throws {
        try await perform(.fetchAddressPictures(address: address))
    }

    func uploadPicture(
        address: String,
        data: Data,
        caption: String,
        alt: String,
        isHidden: Bool,
        tags: [String]
    ) async throws {
        try await perform(
            .uploadPicture(
                address: address,
                data: data,
                caption: caption,
                alt: alt,
                isHidden: isHidden,
                tags: tags
            )
        )
    }

    func updatePicture(
        address: String,
        pictureID: String,
        caption: String,
        alt: String,
        tags: [String]
    ) async throws {
        try await perform(
            .updatePicture(
                address: address,
                pictureID: pictureID,
                caption: caption,
                alt: alt,
                tags: tags
            )
        )
    }

    func deletePicture(
        address: String,
        pictureID: String
    ) async throws {
        try await perform(.deletePicture(address: address, pictureID: pictureID))
    }

    func resumeSuspendedCalls() {
        let continuations = state.withLock { state in
            state.isSuspendingCalls = false
            defer { state.suspendedCalls = [] }
            return state.suspendedCalls
        }

        continuations.forEach { $0.resume() }
    }

    // MARK: - Private

    private func perform(
        _ call: Call
    ) async throws {
        await withCheckedContinuation { continuation in
            let shouldResume = state.withLock { state in
                state.calls.append(call)

                guard state.isSuspendingCalls else { return true }

                state.suspendedCalls.append(continuation)
                return false
            }

            if shouldResume {
                continuation.resume()
            }
        }

        if failingMethods.contains(call.method) {
            throw Failure()
        }
    }
}
