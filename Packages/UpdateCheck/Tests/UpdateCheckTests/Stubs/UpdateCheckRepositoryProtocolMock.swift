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

import Synchronization
import UpdateCheckRepository

final class UpdateCheckRepositoryProtocolMock: UpdateCheckRepositoryProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Method: Hashable {

        case checkForUpdate
    }

    enum Call: Equatable {

        case checkForUpdate

        var method: Method {
            switch self {
            case .checkForUpdate: .checkForUpdate
            }
        }
    }

    // MARK: - Properties

    private let availableUpdate: AvailableUpdate?
    private let failingMethods: Set<Method>
    private let recordedCalls = Mutex<[Call]>([])

    var calls: [Call] {
        recordedCalls.withLock { $0 }
    }

    // MARK: - Lifecycle

    init(
        availableUpdate: AvailableUpdate? = nil,
        failingMethods: Set<Method> = []
    ) {
        self.availableUpdate = availableUpdate
        self.failingMethods = failingMethods
    }

    // MARK: - Public

    func checkForUpdate() async throws -> AvailableUpdate? {
        try record(.checkForUpdate)

        return availableUpdate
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
