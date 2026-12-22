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

import CharmsNetworkService
import Foundation
import MicroClient
import MicroClientTestSupport
import Testing

extension CharmsNetworkServiceTests {

    // MARK: - Tests

    @Test(arguments: Operation.allCases)
    func `It should rethrow the client error`(
        operation: Operation
    ) async {
        // Given
        let networkService = makeNetworkService(
            networkClient: NetworkClientProtocolMock(failingEndpoints: [operation.endpoint])
        )

        // When
        let request = { try await operation.perform(on: networkService) }

        // Then
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should let an error without a response body through"
        ) {
            try await request()
        }
    }

    @Test
    func `It should report the message of a rejected gift`() async {
        // Given
        let networkService = makeNetworkService(
            networkClient: makeRejectingClient(
                body: #"{"request":{"status_code":422,"success":false},"response":{"message":"Not giveable."}}"#
            )
        )

        // When
        let give = { try await Operation.giveCharm.perform(on: networkService) }

        // Then
        await #expect(
            throws: CharmsNetworkServiceError.rejected(message: "Not giveable."),
            "It should decode the message of the response body"
        ) {
            try await give()
        }
    }

    @Test(arguments: [#"{"response":{}}"#, "<html></html>", "", nil])
    func `It should rethrow the client error when a rejected gift has no message`(
        body: String?
    ) async {
        // Given
        let networkService = makeNetworkService(networkClient: makeRejectingClient(body: body))

        // When
        let error = await #expect(
            throws: NetworkClientError.self,
            "It should rethrow the client error"
        ) {
            try await Operation.giveCharm.perform(on: networkService)
        }

        // Then
        guard case .unacceptableStatusCode(statusCode: 422, _, _) = error else {
            Issue.record("It should keep the status code of the client error")
            return
        }
    }

    // MARK: - Private

    private func makeRejectingClient(
        body: String?
    ) -> NetworkClientProtocolMock {
        NetworkClientProtocolMock(
            failures: [
                .give: NetworkClientError.unacceptableStatusCode(
                    statusCode: 422,
                    response: URLResponse(),
                    data: body.map { Data($0.utf8) }
                )
            ]
        )
    }
}

// swiftlint:enable identifier_name
