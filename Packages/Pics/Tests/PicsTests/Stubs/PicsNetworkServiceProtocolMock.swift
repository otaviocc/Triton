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
import PicsNetworkService
import Synchronization

final class PicsNetworkServiceProtocolMock: PicsNetworkServiceProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Call: Equatable {

        case fetchPictures(address: String)
        case uploadPicture(address: String, data: Data, caption: String, alt: String, isHidden: Bool, tags: [String])
        case updatePicture(address: String, pictureID: String, caption: String, alt: String, tags: [String])
        case deletePicture(address: String, pictureID: String)
    }

    // MARK: - Properties

    private let pictures: [PictureResponse]
    private let shouldFail: Bool
    private let recordedCalls = Mutex<[Call]>([])

    var calls: [Call] {
        recordedCalls.withLock { $0 }
    }

    // MARK: - Lifecycle

    init(
        pictures: [PictureResponse] = [],
        shouldFail: Bool = false
    ) {
        self.pictures = pictures
        self.shouldFail = shouldFail
    }

    // MARK: - Public

    func fetchPictures(
        for address: String
    ) async throws -> [PictureResponse] {
        try record(.fetchPictures(address: address))

        return pictures
    }

    func uploadPicture(
        address: String,
        data: Data,
        caption: String,
        alt: String,
        isHidden: Bool,
        tags: [String]
    ) async throws {
        try record(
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
        try record(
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
        try record(.deletePicture(address: address, pictureID: pictureID))
    }

    // MARK: - Private

    private func record(
        _ call: Call
    ) throws {
        recordedCalls.withLock { $0.append(call) }

        if shouldFail {
            throw Failure()
        }
    }
}
