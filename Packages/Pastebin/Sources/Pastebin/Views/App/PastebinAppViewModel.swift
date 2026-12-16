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

import AuthSessionServiceInterface
import DesignSystem
import Foundation
import Observation
import PastebinRepository
import SessionServiceInterface

@MainActor
@Observable
final class PastebinAppViewModel {

    // MARK: - Properties

    private(set) var address: Address = .notSet
    private(set) var disableAddButton = true
    private(set) var isLoading = false

    private let authSessionService: any AuthSessionServiceProtocol
    private let sessionService: any SessionServiceProtocol
    private let repository: any PastebinRepositoryProtocol

    @ObservationIgnored private var observationTask: Task<Void, Never>?

    // MARK: - Lifecycle

    init(
        authSessionService: any AuthSessionServiceProtocol,
        sessionService: any SessionServiceProtocol,
        repository: any PastebinRepositoryProtocol
    ) {
        self.authSessionService = authSessionService
        self.sessionService = sessionService
        self.repository = repository

        address = sessionService.addressSnapshot
        disableAddButton = address == .notSet

        setUpObservers()
    }

    deinit {
        observationTask?.cancel()
    }

    // MARK: - Public

    func fetchPastes() {
        Task { [weak self] in
            guard let self else { return }

            isLoading = true

            defer {
                Task { [weak self] in
                    self?.isLoading = false
                }
            }

            try? await repository.fetchPastes()
        }
    }

    // MARK: - Private

    private func setUpObservers() {
        observationTask = Task { [weak self, sessionService] in
            for await address in sessionService.observeAddress() {
                guard let self else { return }

                await MainActor.run {
                    guard self.address != address else { return }

                    self.address = address
                    self.disableAddButton = address == .notSet
                }
            }
        }
    }
}

// MARK: - FeatureRefreshing

extension PastebinAppViewModel: FeatureRefreshing {

    func refresh() {
        fetchPastes()
    }
}
