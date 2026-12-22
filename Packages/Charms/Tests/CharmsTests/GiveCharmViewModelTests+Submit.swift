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

import CharmsRepository
import Testing
@testable import Charms

extension GiveCharmViewModelTests {

    @Test
    func `It should give the charm and dismiss`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeReadyViewModel(repository: repository)

        viewModel.note = "Thanks!"
        viewModel.isNotePrivate = true

        // When
        viewModel.giveCharm()

        // Then
        #expect(
            viewModel.isSubmitting && viewModel.isSubmitDisabled,
            "It should be submitting, with submitting disabled, while the charm is being given"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [makeGiveCall(note: "Thanks!", isNotePrivate: true)],
            "It should send the address, charm, recipient and private note"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the charm is given"
        )

        // When
        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        // Then
        #expect(
            viewModel.shouldDismiss && viewModel.errorMessage == nil,
            "It should dismiss without an error"
        )
    }

    @Test(
        arguments: [
            ("bob", "bob"),
            (" bob\n", "bob"),
            ("@bob", "bob"),
            (" @ bob ", "bob"),
            ("b@b", "b@b")
        ]
    )
    func `It should normalize the recipient`(
        recipient: String,
        expected: String
    ) async {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let viewModel = makeReadyViewModel(recipient: recipient, repository: repository)

        // When
        viewModel.giveCharm()
        await wait { viewModel.shouldDismiss }

        // Then
        #expect(
            repository.calls == [makeGiveCall(recipient: expected)],
            "It should trim the recipient and drop only a leading at sign"
        )
    }

    @Test(arguments: ["", "  \n\t"])
    func `It should send no note when it is blank`(
        note: String
    ) async {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let viewModel = makeReadyViewModel(repository: repository)

        viewModel.note = note
        viewModel.isNotePrivate = true

        // When
        viewModel.giveCharm()
        await wait { viewModel.shouldDismiss }

        // Then
        #expect(
            repository.calls == [makeGiveCall(note: nil, isNotePrivate: false)],
            "It should not mark a missing note as private"
        )
    }

    @Test
    func `It should not give anything without a charm`() {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let viewModel = makeReadyViewModel(repository: repository)

        viewModel.chooseCharm(id: "early")

        // When
        viewModel.giveCharm()

        // Then
        #expect(
            !viewModel.isSubmitting,
            "It should not start submitting"
        )
    }

    @Test(
        arguments: [
            (CharmsRepositoryError.rejected(message: "Bob already has it."), "Bob already has it."),
            (CharmsRepositoryError.notLoggedIn, "The charm couldn't be given. Try again."),
            (CharmsRepositoryProtocolMock.Failure(), "The charm couldn't be given. Try again.")
        ] as [(any Error, String)]
    )
    func `It should keep the input and show why giving failed, then allow a retry`(
        error: any Error,
        expected: String
    ) async {
        // Given
        let repository = CharmsRepositoryProtocolMock(shouldFail: true, error: error)
        let viewModel = makeReadyViewModel(recipient: "@bob", repository: repository)

        viewModel.note = "Thanks!"
        viewModel.isNotePrivate = true

        // When
        viewModel.giveCharm()
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            viewModel.errorMessage == expected,
            "It should show the text of the server, or a generic message"
        )
        #expect(
            viewModel.charm?.id == "coffee" && viewModel.recipient == "@bob",
            "It should keep the charm and the recipient"
        )
        #expect(
            viewModel.note == "Thanks!" && viewModel.isNotePrivate && viewModel.selectedAddress == "alice",
            "It should keep the note and the address"
        )
        #expect(
            !viewModel.shouldDismiss && !viewModel.isSubmitDisabled,
            "It should stay open and enable submitting again"
        )

        // When
        repository.stopFailing()
        viewModel.giveCharm()

        // Then
        #expect(
            viewModel.isSubmitting && viewModel.errorMessage == nil,
            "It should clear the message on the next submit"
        )

        // When
        await wait { viewModel.shouldDismiss }

        // Then
        #expect(
            repository.calls == Array(repeating: makeGiveCall(note: "Thanks!", isNotePrivate: true), count: 2),
            "It should send the same input again"
        )
    }

    @Test
    func `It should give what was entered when submitting`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let viewModel = makeReadyViewModel(
            repository: repository,
            sessionService: makeSessionService(addresses: ["alice", "carol"], selectedAddress: "alice")
        )

        viewModel.note = "Thanks!"
        viewModel.isNotePrivate = true

        // When
        viewModel.giveCharm()

        viewModel.selectedAddress = "carol"
        viewModel.chooseCharm(id: "tea")
        viewModel.recipient = "dave"
        viewModel.note = "Changed"
        viewModel.isNotePrivate = false

        await wait { viewModel.shouldDismiss }

        // Then
        #expect(
            repository.calls == [makeGiveCall(note: "Thanks!", isNotePrivate: true)],
            "It should ignore changes made after submitting"
        )
    }

    @Test
    func `It should ignore a second submit while the charm is being given`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock(shouldFail: true, suspendsCalls: true)
        let viewModel = makeReadyViewModel(repository: repository)

        viewModel.giveCharm()
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.giveCharm()
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        viewModel.recipient = "carol"
        viewModel.giveCharm()

        let isRetrying = viewModel.isSubmitting

        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            isRetrying,
            "It should accept a retry once the first submit has failed"
        )
        #expect(
            repository.calls == [makeGiveCall(), makeGiveCall(recipient: "carol")],
            "It should give the charm once while it is in flight"
        )
    }

    @Test
    func `It should ignore a submit once the charm has been given`() async {
        // Given
        let repository = CharmsRepositoryProtocolMock()
        let viewModel = makeReadyViewModel(repository: repository)

        viewModel.giveCharm()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // When
        viewModel.giveCharm()

        let isSubmittingAgain = viewModel.isSubmitting

        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            !isSubmittingAgain,
            "It should not start submitting again"
        )
        #expect(
            repository.calls == [makeGiveCall()],
            "It should give the charm only once"
        )
    }
}

// swiftlint:enable identifier_name
