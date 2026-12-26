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
import PicsAltTextService
import SessionServiceInterface
import SessionServiceTestSupport
import Testing
@testable import Pics

@MainActor
struct UploadViewModelTests {

    @Test
    func `It should fill the alt text with the generated description`() async {
        // Given
        let viewModel = makeViewModel(
            altTextService: PicsAltTextServiceMother.makePicsAltTextService(altText: "A pink square.")
        )
        await selectImage(in: viewModel)

        // When
        viewModel.generateAltText()
        await wait { !viewModel.isGeneratingAltText }

        // Then
        #expect(
            viewModel.altText == "A pink square.",
            "It should use the text returned by the service"
        )
    }

    @Test
    func `It should replace the alt text that was already there`() async {
        // Given
        let viewModel = makeViewModel(
            altTextService: PicsAltTextServiceMother.makePicsAltTextService(altText: "A pink square.")
        )
        viewModel.altText = "Something I typed"
        await selectImage(in: viewModel)

        // When
        viewModel.generateAltText()
        await wait { !viewModel.isGeneratingAltText }

        // Then
        #expect(
            viewModel.altText == "A pink square.",
            "It should overwrite the previous alt text"
        )
    }

    @Test
    func `It should not generate alt text without a picture`() {
        // Given
        let viewModel = makeViewModel(
            altTextService: PicsAltTextServiceMother.makePicsAltTextService()
        )

        // When
        viewModel.generateAltText()

        // Then
        #expect(
            viewModel.isGenerateAltTextDisabled,
            "It should disable the button while there is no picture"
        )
        #expect(
            !viewModel.isGeneratingAltText,
            "It should not start generating"
        )
    }

    @Test
    func `It should keep the alt text when generating fails`() async {
        // Given
        let viewModel = makeViewModel(
            altTextService: PicsAltTextServiceMother.makePicsAltTextService(altText: nil)
        )
        viewModel.altText = "Something I typed"
        await selectImage(in: viewModel)

        // When
        viewModel.generateAltText()
        await wait { !viewModel.isGeneratingAltText }

        // Then
        #expect(
            viewModel.altText == "Something I typed",
            "It should leave the alt text untouched"
        )
    }

    @Test
    func `It should not offer alt text generation when the service is unavailable`() {
        // When
        let viewModel = makeViewModel(
            altTextService: PicsAltTextServiceMother.makePicsAltTextService(isAvailable: false)
        )

        // Then
        #expect(
            !viewModel.canGenerateAltText,
            "It should report that alt text can't be generated"
        )
    }

    @Test
    func `It should offer alt text generation when the service is available`() {
        // When
        let viewModel = makeViewModel(
            altTextService: PicsAltTextServiceProtocolMock(isAvailable: true)
        )

        // Then
        #expect(
            viewModel.canGenerateAltText,
            "It should report that alt text can be generated"
        )
    }

    @Test
    func `It should keep the alt text when the generated text is empty`() async {
        // Given
        let altTextService = PicsAltTextServiceProtocolMock(altText: "")
        let viewModel = makeViewModel(altTextService: altTextService)
        viewModel.altText = "Something I typed"
        await selectImage(in: viewModel)

        // When
        viewModel.generateAltText()
        await wait { !viewModel.isGeneratingAltText }

        // Then
        #expect(
            altTextService.requestCount == 1,
            "It should have asked the service for alt text"
        )
        #expect(
            viewModel.altText == "Something I typed",
            "It should not replace the alt text with an empty one"
        )
    }

    @Test
    func `It should enable generating alt text once the preview is ready and disable it when the image is removed`(
    ) async {
        // Given
        let viewModel = makeViewModel()

        await selectImage(in: viewModel)

        #expect(
            !viewModel.isGenerateAltTextDisabled,
            "It should enable generating alt text once the preview is decoded"
        )

        // When
        viewModel.imageData = nil

        // Then
        #expect(
            viewModel.previewImage == nil,
            "It should drop the preview right away"
        )
        #expect(
            viewModel.isGenerateAltTextDisabled,
            "It should disable generating alt text without an image"
        )
    }

    @Test
    func `It should cancel the alt text generation when the image changes and ignore its result`() async {
        // Given
        let altTextService = PicsAltTextServiceProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(altTextService: altTextService)
        viewModel.altText = "Something I typed"
        await selectImage(in: viewModel)

        viewModel.generateAltText()
        await wait { altTextService.requestCount == 1 }

        weak let previousImage = viewModel.previewImage

        #expect(
            viewModel.isGeneratingAltText,
            "It should be generating while the service is working"
        )

        // When
        viewModel.imageData = nil

        // Then
        #expect(
            !viewModel.isGeneratingAltText,
            "It should stop generating as soon as the image changes"
        )

        await wait { altTextService.cancellationCount == 1 }

        #expect(
            altTextService.cancellationCount == 1,
            "It should cancel the work it started for the previous image"
        )

        altTextService.resumeSuspendedCalls()
        await wait { altTextService.completedCount == 1 && previousImage == nil }

        #expect(
            viewModel.altText == "Something I typed",
            "It should ignore the text generated for the previous image once its generation has finished"
        )
        #expect(
            !viewModel.isGeneratingAltText,
            "It should not be generating after the cancelled generation finishes"
        )
    }

    @Test
    func `It should not start a second generation while one is running`() async {
        // Given
        let altTextService = PicsAltTextServiceProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(altTextService: altTextService)
        await selectImage(in: viewModel)

        viewModel.generateAltText()
        await wait { altTextService.requestCount == 1 }

        weak let image = viewModel.previewImage

        // When
        viewModel.generateAltText()

        altTextService.resumeSuspendedCalls()
        viewModel.imageData = nil
        await wait { image == nil }

        // Then
        #expect(
            altTextService.requestCount == 1,
            "It should ignore the second request once every generation that held the image has finished"
        )
    }

    // MARK: - Private

    private func selectImage(
        in viewModel: UploadViewModel
    ) async {
        viewModel.imageData = DataMother.makeSquareImageData()

        await wait { viewModel.previewImage != nil }
    }
}

// MARK: - Builders

extension UploadViewModelTests {

    func makeViewModel(
        repository: PicsRepositoryProtocolMock = PicsRepositoryProtocolMock(),
        sessionService: SessionServiceProtocolMock? = nil,
        altTextService: any PicsAltTextServiceProtocol = PicsAltTextServiceProtocolMock()
    ) -> UploadViewModel {
        UploadViewModel(
            repository: repository,
            sessionService: sessionService ?? makeSessionService(addresses: ["alice"], selectedAddress: "alice"),
            altTextService: altTextService
        )
    }

    func makeSessionService(
        addresses: [String],
        selectedAddress: String
    ) -> SessionServiceProtocolMock {
        SessionServiceProtocolMock(
            account: .account(current: makeAccount(addresses: addresses)),
            address: .address(current: selectedAddress)
        )
    }

    func makeAccount(
        addresses: [String]
    ) -> CurrentAccount {
        CurrentAccount(
            name: "Alice",
            email: "alice@example.com",
            creation: Date(timeIntervalSince1970: 0),
            addresses: addresses.map { address in
                CurrentAccount.Address(
                    address: address,
                    creation: Date(timeIntervalSince1970: 0),
                    expire: nil
                )
            }
        )
    }
}

// swiftlint:enable identifier_name
