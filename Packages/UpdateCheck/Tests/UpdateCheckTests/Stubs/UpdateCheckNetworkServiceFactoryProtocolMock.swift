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

import MicroClient
import Synchronization
import UpdateCheckNetworkService

final class UpdateCheckNetworkServiceFactoryProtocolMock: UpdateCheckNetworkServiceFactoryProtocol, Sendable {

    // MARK: - Nested types

    enum Call: Equatable {

        case makeUpdateCheckNetworkService
    }

    // MARK: - Properties

    private let networkService: any UpdateCheckNetworkServiceProtocol
    private let recordedCalls = Mutex<[Call]>([])

    var calls: [Call] {
        recordedCalls.withLock { $0 }
    }

    // MARK: - Lifecycle

    init(
        networkService: any UpdateCheckNetworkServiceProtocol
    ) {
        self.networkService = networkService
    }

    // MARK: - Public

    func makeUpdateCheckNetworkService(
        networkClient: NetworkClientProtocol
    ) -> any UpdateCheckNetworkServiceProtocol {
        recordedCalls.withLock { $0.append(.makeUpdateCheckNetworkService) }

        return networkService
    }
}
