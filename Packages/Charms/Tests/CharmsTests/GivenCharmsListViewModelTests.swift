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

import CharmsPersistenceService
import ClipboardServiceTestSupport
import Testing
@testable import Charms

@MainActor
struct GivenCharmsListViewModelTests {

    // MARK: - Tests

    @Test(arguments: [true, false])
    func `It should fetch the artwork of the charm, ignoring failures`(
        shouldFail: Bool
    ) async {
        // Given
        let repository = CharmsRepositoryProtocolMock(shouldFail: shouldFail)
        let viewModel = makeViewModel(repository: repository)

        // When
        await viewModel.fetchArtwork(of: GivenCharm.make())

        // Then
        #expect(
            repository.calls == [.fetchArtwork(charmID: "coffee")],
            "It should ask for the artwork by charm, not by gift"
        )
    }

    @Test
    func `It should copy links without the note`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)
        let charm = GivenCharm.make(note: "Thanks!")

        // When
        viewModel.copyCharmURLToClipboard(of: charm)
        viewModel.copyMarkdownLinkToClipboard(of: charm)

        // Then
        #expect(
            clipboardService.copiedStrings == [
                "https://charms.lol/charmodex?q=coffee",
                "[The Coffee Charm](https://charms.lol/charmodex?q=coffee)"
            ],
            "It should copy the Charmodex URL, plain and as a Markdown link"
        )
    }

    @Test(arguments: [true, false])
    func `It should toggle the visibility of the note`(
        isNoteHidden: Bool
    ) async {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.toggleNoteVisibility(of: GivenCharm.make(note: "Thanks!", isNoteHidden: isNoteHidden))
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.setNoteHidden(address: "alice", giftID: 117, isHidden: !isNoteHidden)],
            "It should send the opposite of the current visibility"
        )
    }

    @Test
    func `It should delete the note with the address and gift identifier`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.deleteNote(of: GivenCharm.make(note: "Thanks!"))
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.deleteNote(address: "alice", giftID: 117)],
            "It should delete the note of the gift"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        repository: CharmsRepositoryProtocolMock = CharmsRepositoryProtocolMock(),
        clipboardService: ClipboardServiceProtocolMock = ClipboardServiceProtocolMock()
    ) -> GivenCharmsListViewModel {
        GivenCharmsListViewModel(
            repository: repository,
            clipboardService: clipboardService
        )
    }
}

// swiftlint:enable identifier_name
