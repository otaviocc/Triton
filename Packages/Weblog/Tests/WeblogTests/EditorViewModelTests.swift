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

import AuthSessionServiceTestSupport
import Foundation
import SessionServiceTestSupport
import Testing
import WeblogPersistenceService
import WeblogRepository
@testable import Weblog

@MainActor
struct EditorViewModelTests {

    @Test
    func `It should take its initial state from its arguments`() {
        // Given
        let date = Date(timeIntervalSince1970: 1_700_000_000)

        // When
        let viewModel = makeViewModel(
            body: "Hello",
            date: date,
            entryID: "abc",
            status: .draft,
            tags: ["swift", "ios"]
        )

        // Then
        #expect(
            viewModel.body == "Hello" && viewModel.date == date && viewModel.entryID == "abc",
            "It should keep the body, date and entry ID"
        )
        #expect(
            viewModel.status == .draft,
            "It should keep the status"
        )
        #expect(
            viewModel.tagsViewModel.tags == ["swift", "ios"],
            "It should hand the tags to the tags view model"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting a body with text"
        )
        #expect(
            !viewModel.isTextEditorDisabled && !viewModel.shouldShowProgress && !viewModel.shouldDismiss,
            "It should be idle"
        )
    }

    @Test(arguments: ["", "   ", "\n\t "])
    func `It should disable submitting a blank body`(
        body: String
    ) {
        // When
        let viewModel = makeViewModel(body: body)

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should require a body with text"
        )
    }

    @Test
    func `It should update the submit state as the body changes`() {
        // Given
        let viewModel = makeViewModel(body: "")

        // When
        viewModel.body = "Hello"

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting once the body has text"
        )

        // When
        viewModel.body = "  "

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting once the body is blank again"
        )
    }
}

// MARK: - Builders

extension EditorViewModelTests {

    func makeViewModel(
        body: String = "Hello",
        date: Date = Date(timeIntervalSince1970: 0),
        entryID: String? = nil,
        status: WeblogEntryStatus = .live,
        tags: [String] = [],
        repository: any WeblogRepositoryProtocol = WeblogRepositoryProtocolMock()
    ) -> EditorViewModel {
        EditorViewModel(
            address: "alice",
            body: body,
            date: date,
            entryID: entryID,
            status: status,
            tags: tags,
            repository: repository
        )
    }

    func makeRepository(
        networkService: WeblogNetworkServiceProtocolMock
    ) -> any WeblogRepositoryProtocol {
        WeblogRepositoryFactory().makeWeblogRepository(
            networkService: networkService,
            persistenceService: WeblogPersistenceServiceFactory().makeWeblogPersistenceService(
                inMemory: true,
                authSessionService: AuthSessionServiceProtocolMock()
            ),
            authSessionService: AuthSessionServiceProtocolMock(),
            sessionService: SessionServiceProtocolMock(address: .address(current: "alice"))
        )
    }
}

// swiftlint:enable identifier_name
