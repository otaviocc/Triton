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

/// A network client that reports each request it runs to a `NetworkActivityMonitor`.
public struct ActivityTrackingNetworkClient: NetworkClientProtocol {

    // MARK: - Properties

    private let client: any NetworkClientProtocol
    private let monitor: NetworkActivityMonitor

    // MARK: - Lifecycle

    public init(
        client: any NetworkClientProtocol,
        monitor: NetworkActivityMonitor
    ) {
        self.client = client
        self.monitor = monitor
    }

    // MARK: - Public

    public func run<ResponseModel>(
        _ networkRequest: NetworkRequest<some Any, ResponseModel>
    ) async throws -> NetworkResponse<ResponseModel> {
        await monitor.requestStarted()

        do {
            let response = try await client.run(networkRequest)
            await monitor.requestFinished()

            return response
        } catch {
            await monitor.requestFinished()

            throw error
        }
    }
}

public extension NetworkClientProtocol {

    /// Wraps this client so each request it runs is reported to `monitor`.
    func trackingActivity(
        in monitor: NetworkActivityMonitor
    ) -> ActivityTrackingNetworkClient {
        .init(
            client: self,
            monitor: monitor
        )
    }
}
