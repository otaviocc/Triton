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

import Foundation
import Testing
import UpdateCheckRepository
@testable import UpdateCheck

@MainActor
struct UpdateAvailableViewModelTests {

    @Test
    func `It should set the available update when a newer release exists`() async {
        // Given
        let update = AvailableUpdate(
            version: "1.9.0",
            url: .releaseURL
        )
        let repository = UpdateCheckRepositoryProtocolMock(availableUpdate: update)
        let viewModel = makeViewModel(repository: repository)

        // When
        await viewModel.checkForUpdate()

        // Then
        #expect(
            repository.calls == [.checkForUpdate],
            "It should ask the repository once"
        )
        #expect(
            viewModel.availableUpdate == update,
            "It should expose the update"
        )
    }

    @Test
    func `It should leave the available update empty when the app is up to date`() async {
        // Given
        let repository = UpdateCheckRepositoryProtocolMock(availableUpdate: nil)
        let viewModel = makeViewModel(repository: repository)

        // When
        await viewModel.checkForUpdate()

        // Then
        #expect(
            viewModel.availableUpdate == nil,
            "It should expose no update"
        )
    }

    @Test
    func `It should leave the available update empty when the check fails`() async {
        // Given
        let repository = UpdateCheckRepositoryProtocolMock(failingMethods: [.checkForUpdate])
        let viewModel = makeViewModel(repository: repository)

        // When
        await viewModel.checkForUpdate()

        // Then
        #expect(
            repository.calls == [.checkForUpdate],
            "It should ask the repository once"
        )
        #expect(
            viewModel.availableUpdate == nil,
            "It should swallow the error and expose no update"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        repository: UpdateCheckRepositoryProtocolMock = UpdateCheckRepositoryProtocolMock()
    ) -> UpdateAvailableViewModel {
        UpdateAvailableViewModel(
            repository: repository
        )
    }
}

// MARK: - Private

private extension URL {

    static let releaseURL = URL(string: "https://github.com/otaviocc/Triton/releases/tag/v1.9.0")!
}

// swiftlint:enable identifier_name
