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

// swiftlint:disable identifier_name

import MicroClient
import Testing
@testable import OMGAPI

@MainActor
struct ActivityTrackingNetworkClientTests {

    // MARK: - Properties

    private let monitor = NetworkActivityMonitor()
    private let request = NetworkRequest<VoidRequest, VoidResponse>(method: .get)

    // MARK: - Tests

    @Test
    func `It should be active only while a request is in flight`() async throws {
        // Given
        let gate = GatedNetworkClient()
        let client = ActivityTrackingNetworkClient(client: gate, monitor: monitor)

        // When
        let task = Task { try await client.run(request) }
        await waitForPendingRequests(1, in: gate)

        // Then
        #expect(
            monitor.isActive,
            "It should be active while the request is in flight"
        )

        // When
        await gate.releaseOne()
        _ = try await task.value

        // Then
        #expect(
            !monitor.isActive,
            "It should be idle once the request returns"
        )
    }

    @Test
    func `It should be idle after a request fails`() async {
        // Given
        let gate = GatedNetworkClient(shouldFail: true)
        let client = ActivityTrackingNetworkClient(client: gate, monitor: monitor)

        // When
        let task = Task { try await client.run(request) }
        await waitForPendingRequests(1, in: gate)
        await gate.releaseOne()

        // Then
        await #expect(throws: GatedNetworkClient.Failure.self) {
            try await task.value
        }
        #expect(
            !monitor.isActive,
            "It should be idle once the request throws"
        )
    }

    @Test
    func `It should stay active until every overlapping request finishes`() async throws {
        // Given
        let gate = GatedNetworkClient()
        let client = ActivityTrackingNetworkClient(client: gate, monitor: monitor)

        let firstTask = Task { try await client.run(request) }
        let secondTask = Task { try await client.run(request) }
        await waitForPendingRequests(2, in: gate)

        // When
        await gate.releaseOne()
        await waitForPendingRequests(1, in: gate)
        await waitForActiveRequests(1)

        // Then
        #expect(
            monitor.isActive,
            "It should stay active while one request is still in flight"
        )

        // When
        await gate.releaseOne()
        _ = try await firstTask.value
        _ = try await secondTask.value

        // Then
        #expect(
            !monitor.isActive,
            "It should be idle once both requests return"
        )
    }

    @Test
    func `It should wrap the receiver when built with trackingActivity`() async throws {
        // Given
        let gate = GatedNetworkClient()
        let client = gate.trackingActivity(in: monitor)

        // When
        let task = Task { try await client.run(request) }
        await waitForPendingRequests(1, in: gate)

        // Then
        #expect(
            monitor.isActive,
            "It should be active while the receiver's request is in flight"
        )

        // When
        await gate.releaseOne()
        _ = try await task.value

        // Then
        #expect(
            !monitor.isActive,
            "It should be idle once the receiver's request returns"
        )
    }

    // MARK: - Private

    private func waitForPendingRequests(
        _ count: Int,
        in gate: GatedNetworkClient
    ) async {
        for _ in 0..<1000 where await gate.pendingRequests != count {
            await Task.yield()
        }
    }

    private func waitForActiveRequests(
        _ count: Int
    ) async {
        for _ in 0..<1000 where monitor.activeRequests != count {
            await Task.yield()
        }
    }
}
