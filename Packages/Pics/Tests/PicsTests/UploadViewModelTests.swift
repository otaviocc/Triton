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

import PicsAltTextService
import SessionServiceInterface
import Testing
@testable import Pics

struct UploadViewModelTests {

    @Test
    @MainActor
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
    @MainActor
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
    @MainActor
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
    @MainActor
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
    @MainActor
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

    // MARK: - Private

    @MainActor
    private func makeViewModel(
        altTextService: any PicsAltTextServiceProtocol
    ) -> UploadViewModel {
        UploadViewModel(
            repository: PicsRepositoryMother.makePicsRepository(),
            sessionService: SessionServiceMother.makeSessionService(),
            altTextService: altTextService
        )
    }

    @MainActor
    private func selectImage(
        in viewModel: UploadViewModel
    ) async {
        viewModel.imageData = DataMother.makeSquareImageData()

        await wait { viewModel.previewImage != nil }
    }

    @MainActor
    private func wait(
        until condition: @MainActor () -> Bool
    ) async {
        for _ in 0..<2000 where !condition() {
            try? await Task.sleep(for: .milliseconds(1))
        }
    }
}

// swiftlint:enable identifier_name
