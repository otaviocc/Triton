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

import Testing
@testable import Status

@MainActor
struct StatusSettingsViewModelTests {

    @Test
    func `It should mute the trimmed address and clear the field`() async {
        // Given
        let repository = StatusRepositoryProtocolMock()
        let viewModel = StatusSettingsViewModel(repository: repository)
        viewModel.newAddress = "  alice \n"

        // When
        viewModel.muteAddress()
        await wait { viewModel.newAddress.isEmpty }

        // Then
        #expect(
            repository.calls == [.muteAddress(address: "alice")],
            "It should mute the address without surrounding whitespace"
        )
    }

    @Test
    func `It should not mute a blank address`() async {
        // Given
        let repository = StatusRepositoryProtocolMock()
        let viewModel = StatusSettingsViewModel(repository: repository)
        viewModel.newAddress = "   "

        // When
        viewModel.muteAddress()

        viewModel.newAddress = "bob"
        viewModel.muteAddress()
        await wait { viewModel.newAddress.isEmpty }

        // Then
        #expect(
            repository.calls == [.muteAddress(address: "bob")],
            "It should skip the blank address and only mute the next valid one"
        )
    }

    @Test
    func `It should clear the address field even when muting fails`() async {
        // Given
        let repository = StatusRepositoryProtocolMock(failingMethods: [.muteAddress])
        let viewModel = StatusSettingsViewModel(repository: repository)
        viewModel.newAddress = "alice"

        // When
        viewModel.muteAddress()
        await wait { viewModel.newAddress.isEmpty }

        // Then
        #expect(
            repository.calls == [.muteAddress(address: "alice")] && viewModel.newAddress.isEmpty,
            "It should swallow the error and clear the field after the attempt"
        )
    }

    @Test
    func `It should unmute the given address as is`() async {
        // Given
        let repository = StatusRepositoryProtocolMock()
        let viewModel = StatusSettingsViewModel(repository: repository)

        // When
        viewModel.unmuteAddress(" alice ")
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.unmuteAddress(address: " alice ")],
            "It should forward the address without trimming it"
        )
    }

    @Test
    func `It should mute the trimmed keyword and clear the field`() async {
        // Given
        let repository = StatusRepositoryProtocolMock()
        let viewModel = StatusSettingsViewModel(repository: repository)
        viewModel.newKeyword = "\tspoiler  "

        // When
        viewModel.muteKeyword()
        await wait { viewModel.newKeyword.isEmpty }

        // Then
        #expect(
            repository.calls == [.muteKeyword(keyword: "spoiler")],
            "It should mute the keyword without surrounding whitespace"
        )
    }

    @Test
    func `It should not mute a blank keyword`() async {
        // Given
        let repository = StatusRepositoryProtocolMock()
        let viewModel = StatusSettingsViewModel(repository: repository)
        viewModel.newKeyword = " \n "

        // When
        viewModel.muteKeyword()

        viewModel.newKeyword = "crypto"
        viewModel.muteKeyword()
        await wait { viewModel.newKeyword.isEmpty }

        // Then
        #expect(
            repository.calls == [.muteKeyword(keyword: "crypto")],
            "It should skip the blank keyword and only mute the next valid one"
        )
    }

    @Test
    func `It should clear the keyword field even when muting fails`() async {
        // Given
        let repository = StatusRepositoryProtocolMock(failingMethods: [.muteKeyword])
        let viewModel = StatusSettingsViewModel(repository: repository)
        viewModel.newKeyword = "spoiler"

        // When
        viewModel.muteKeyword()
        await wait { viewModel.newKeyword.isEmpty }

        // Then
        #expect(
            repository.calls == [.muteKeyword(keyword: "spoiler")] && viewModel.newKeyword.isEmpty,
            "It should swallow the error and clear the field after the attempt"
        )
    }

    @Test
    func `It should unmute the given keyword as is`() async {
        // Given
        let repository = StatusRepositoryProtocolMock()
        let viewModel = StatusSettingsViewModel(repository: repository)

        // When
        viewModel.unmuteKeyword(" spoiler ")
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.unmuteKeyword(keyword: " spoiler ")],
            "It should forward the keyword without trimming it"
        )
    }
}

// swiftlint:enable identifier_name
