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

import CharmsPersistenceService
import CharmsRepository
import DesignSystem
import Observation
import SessionServiceInterface

@MainActor
@Observable
final class CharmsAppViewModel {

    // MARK: - Properties

    private(set) var address: Address
    private(set) var isLoading = false
    private(set) var refreshCount = 0

    private let sessionService: any SessionServiceProtocol
    private let repository: any CharmsRepositoryProtocol

    @ObservationIgnored private var observationTask: Task<Void, Never>?

    // MARK: - Computed Properties

    var disableAddButton: Bool {
        address == .notSet
    }

    // MARK: - Lifecycle

    init(
        sessionService: any SessionServiceProtocol,
        repository: any CharmsRepositoryProtocol
    ) {
        self.sessionService = sessionService
        self.repository = repository

        address = sessionService.addressSnapshot

        setUpObservers()
    }

    deinit {
        observationTask?.cancel()
    }

    // MARK: - Public

    subscript(
        isPublicIn settings: CharmCaseSettings?
    ) -> Bool {
        get { settings?.isPublic ?? false }
        set { update(settings, isPublic: newValue) }
    }

    subscript(
        showsSentCharmsIn settings: CharmCaseSettings?
    ) -> Bool {
        get { settings?.showsSentCharms ?? false }
        set { update(settings, showsSentCharms: newValue) }
    }

    func fetchCharmCase() async {
        try? await repository.fetchCharmCase()
    }

    // MARK: - Private

    private func update(
        _ settings: CharmCaseSettings?,
        isPublic: Bool? = nil,
        showsSentCharms: Bool? = nil
    ) {
        guard let address = settings?.address else { return }

        Task { [repository] in
            try? await repository.updateSettings(
                address: address,
                isPublic: isPublic,
                showsSentCharms: showsSentCharms
            )
        }
    }

    private func setUpObservers() {
        observationTask = Task { [weak self, sessionService] in
            for await address in sessionService.observeAddress() {
                guard let self else { return }

                self.address = address
            }
        }
    }
}

// MARK: - FeatureRefreshing

extension CharmsAppViewModel: FeatureRefreshing {

    func refresh() {
        guard !isLoading else { return }

        isLoading = true

        Task { [weak self, repository] in
            async let charmCase: Void? = try? repository.fetchCharmCase()
            async let catalogue: Void? = try? repository.fetchCatalogue()

            _ = await (charmCase, catalogue)

            self?.refreshCount += 1
            self?.isLoading = false
        }
    }
}
