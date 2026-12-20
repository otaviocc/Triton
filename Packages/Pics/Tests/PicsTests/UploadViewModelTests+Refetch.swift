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
@testable import Pics

extension UploadViewModelTests {

    @Test
    func `It should refetch the address it uploaded to when the session has another address selected`() async {
        // Given
        let repository = PicsRepositoryProtocolMock()
        let viewModel = makeViewModel(
            repository: repository,
            sessionService: makeSessionService(addresses: ["alice", "bob"], selectedAddress: "alice")
        )
        viewModel.imageData = Data([0x01])
        viewModel.caption = "Sunset"
        viewModel.selectedAddress = "bob"

        // When
        viewModel.uploadPicture()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // Then
        #expect(
            repository.calls == [
                .uploadPicture(
                    address: "bob",
                    data: Data([0x01]),
                    caption: "Sunset",
                    alt: "",
                    isHidden: false,
                    tags: []
                ),
                .fetchAddressPictures(address: "bob")
            ],
            "It should upload to bob and refetch bob, not the address in the session"
        )
    }

    @Test
    func `It should refetch the address it uploaded to when the session address changes during the upload`(
    ) async {
        // Given
        let repository = PicsRepositoryProtocolMock(suspendsCalls: true)
        let sessionService = makeSessionService(addresses: ["alice", "bob"], selectedAddress: "alice")
        let viewModel = makeViewModel(repository: repository, sessionService: sessionService)
        viewModel.imageData = Data([0x01])
        viewModel.caption = "Sunset"

        await wait { sessionService.sessionObserverCount == 1 }

        viewModel.uploadPicture()
        await wait { !repository.calls.isEmpty }

        // When
        await sessionService.setSelectedAddress("bob")
        await wait { viewModel.selectedAddress == "bob" }
        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // Then
        #expect(
            repository.calls == [
                .uploadPicture(
                    address: "alice",
                    data: Data([0x01]),
                    caption: "Sunset",
                    alt: "",
                    isHidden: false,
                    tags: []
                ),
                .fetchAddressPictures(address: "alice")
            ],
            "It should refetch alice, where the picture was uploaded, not the address selected since"
        )
    }
}

// swiftlint:enable identifier_name
