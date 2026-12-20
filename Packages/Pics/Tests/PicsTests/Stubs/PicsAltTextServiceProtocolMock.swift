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

import CoreGraphics
import PicsAltTextService
import Synchronization

final class PicsAltTextServiceProtocolMock: PicsAltTextServiceProtocol {

    // MARK: - Nested types

    private struct State {

        var requestCount = 0
        var completedCount = 0
        var cancellationCount = 0
        var isSuspendingCalls: Bool
        var suspendedCalls: [CheckedContinuation<Void, Never>] = []
    }

    // MARK: - Properties

    let isAvailable: Bool

    private let altText: String
    private let state: Mutex<State>

    var requestCount: Int {
        state.withLock { $0.requestCount }
    }

    var completedCount: Int {
        state.withLock { $0.completedCount }
    }

    var cancellationCount: Int {
        state.withLock { $0.cancellationCount }
    }

    // MARK: - Lifecycle

    init(
        isAvailable: Bool = true,
        altText: String = "A pink square.",
        suspendsCalls: Bool = false
    ) {
        self.isAvailable = isAvailable
        self.altText = altText
        state = Mutex(State(isSuspendingCalls: suspendsCalls))
    }

    // MARK: - Public

    func makeAltText(
        for image: CGImage
    ) async throws -> String {
        await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                let shouldResume = state.withLock { state in
                    state.requestCount += 1

                    guard state.isSuspendingCalls else { return true }

                    state.suspendedCalls.append(continuation)
                    return false
                }

                if shouldResume {
                    continuation.resume()
                }
            }
        } onCancel: {
            state.withLock { $0.cancellationCount += 1 }
        }

        state.withLock { $0.completedCount += 1 }

        return altText
    }

    func resumeSuspendedCalls() {
        let continuations = state.withLock { state in
            state.isSuspendingCalls = false
            defer { state.suspendedCalls = [] }
            return state.suspendedCalls
        }

        continuations.forEach { $0.resume() }
    }
}
