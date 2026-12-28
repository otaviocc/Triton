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

import Accessibility
import DesignSystem
import Foundation
import ImageIO
import Observation
import PicsAltTextService
import PicsRepository
import SessionServiceInterface
import UniformTypeIdentifiers

@MainActor
@Observable
final class UploadViewModel {

    // MARK: - Properties

    let tagsViewModel = ComposerTagsViewModel()

    var caption = "" {
        didSet { updateSubmitDisabled() }
    }

    var altText = ""
    var isHidden = false
    var imageData: Data? {
        didSet {
            cancelAltTextGeneration()
            updatePreviewImage()
            updateSubmitDisabled()
        }
    }

    private(set) var previewImage: CGImage?
    var isDragging = false
    var shouldDismiss = false
    private(set) var addresses: [String] = []
    private(set) var isSubmitDisabled = true
    private(set) var isGeneratingAltText = false

    private(set) var isSubmitting = false {
        didSet { updateSubmitDisabled() }
    }

    private var sessionAddress = "" {
        didSet { updateSubmitDisabled() }
    }

    private var pickedAddress: String?
    private let repository: any PicsRepositoryProtocol
    private let sessionService: any SessionServiceProtocol
    private let altTextService: any PicsAltTextServiceProtocol

    @ObservationIgnored private var observationTask: Task<Void, Never>?
    @ObservationIgnored private var previewTask: Task<Void, Never>?
    @ObservationIgnored private var altTextTask: Task<Void, Never>?

    var selectedAddress: String {
        get { pickedAddress ?? sessionAddress }
        set { pickedAddress = newValue }
    }

    var canGenerateAltText: Bool {
        altTextService.isAvailable
    }

    var isGenerateAltTextDisabled: Bool {
        previewImage == nil
    }

    var showAddressesPicker: Bool {
        !selectedAddress.isEmpty && addresses.contains { $0 != selectedAddress }
    }

    var shouldShowProgress: Bool {
        isSubmitting
    }

    var dropZoneImageName: String {
        isDragging ? "photo.badge.plus.fill" : "photo.badge.plus"
    }

    // MARK: - Lifecycle

    init(
        repository: any PicsRepositoryProtocol,
        sessionService: any SessionServiceProtocol,
        altTextService: any PicsAltTextServiceProtocol
    ) {
        self.repository = repository
        self.sessionService = sessionService
        self.altTextService = altTextService

        if case let .session(currentAccount, selectedAddress) = sessionService.sessionSnapshot {
            handleAddresses(from: currentAccount, with: selectedAddress)
        }

        setUpObservers()
    }

    deinit {
        observationTask?.cancel()
        previewTask?.cancel()
        altTextTask?.cancel()
    }

    // MARK: - Public

    func generateAltText() {
        guard let previewImage, !isGeneratingAltText else { return }

        isGeneratingAltText = true

        altTextTask = Task { [weak self, altTextService] in
            let generatedAltText = try? await altTextService.makeAltText(for: previewImage)

            guard let self, !Task.isCancelled else { return }

            isGeneratingAltText = false

            if let generatedAltText, !generatedAltText.isEmpty {
                altText = generatedAltText
                AccessibilityNotification.Announcement("Alt text generated").post()
            } else {
                AccessibilityNotification.Announcement("Couldn't generate alt text").post()
            }
        }
    }

    func uploadPicture() {
        guard !isSubmitting, !shouldDismiss, let data = imageData else { return }

        let address = selectedAddress

        isSubmitting = true

        Task {
            defer { isSubmitting = false }

            do {
                try await repository.uploadPicture(
                    address: address,
                    data: data,
                    caption: caption,
                    alt: altText,
                    isHidden: isHidden,
                    tags: tagsViewModel.tags
                )
                try? await repository.fetchPictures(for: address)
                shouldDismiss = true
            } catch {}
        }
    }

    func handleImageDrop(
        providers: [NSItemProvider]
    ) async -> Bool {
        guard let provider = providers.first else { return false }

        let imageTypes = provider.registeredTypeIdentifiers
            .compactMap(UTType.init)
            .filter { $0.conforms(to: .image) }

        guard let imageType = imageTypes.first else { return false }

        imageData = try? await withCheckedThrowingContinuation { continuation in
            provider.loadDataRepresentation(forTypeIdentifier: imageType.identifier) { data, _ in
                continuation.resume(returning: data)
            }
        }

        return imageData != nil
    }

    // MARK: - Private

    private func updateSubmitDisabled() {
        isSubmitDisabled = isSubmitting
            || imageData == nil
            || caption.allSatisfy(\.isWhitespace)
            || selectedAddress.isEmpty
    }

    private func cancelAltTextGeneration() {
        altTextTask?.cancel()
        isGeneratingAltText = false
    }

    /// Decodes a downsampled preview of the selected image once, off the
    /// main actor, so that the view doesn't decode the full image on every
    /// update.
    private func updatePreviewImage() {
        previewTask?.cancel()

        guard let imageData else {
            previewImage = nil
            return
        }

        previewTask = Task { [weak self] in
            let image = await Self.makePreviewImage(from: imageData)

            guard !Task.isCancelled else { return }

            self?.previewImage = image
        }
    }

    @concurrent
    private nonisolated static func makePreviewImage(
        from data: Data
    ) async -> CGImage? {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary

        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions) else {
            return nil
        }

        let thumbnailOptions = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1280
        ] as CFDictionary

        return CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions)
    }

    private func setUpObservers() {
        observationTask = Task { [weak self, sessionService] in
            for await session in sessionService.observeSession() {
                guard let self else { return }

                await MainActor.run {
                    switch session {
                    case let .session(currentAccount, selectedAddress):
                        self.handleAddresses(
                            from: currentAccount,
                            with: selectedAddress
                        )
                    default:
                        self.handleMissingAddresses()
                    }
                }
            }
        }
    }

    private func handleMissingAddresses() {
        addresses = []
        pickedAddress = nil
        sessionAddress = ""
    }

    private func handleAddresses(
        from account: CurrentAccount,
        with selection: SelectedAddress
    ) {
        guard !account.addresses.isEmpty else {
            return handleMissingAddresses()
        }

        addresses = account.addresses.map(\.address)
        sessionAddress = selection

        if let pickedAddress, !addresses.contains(pickedAddress) {
            self.pickedAddress = nil
        }
    }
}
