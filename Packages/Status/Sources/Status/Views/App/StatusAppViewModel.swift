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
import Foundation
import Observation
import SessionServiceInterface

@MainActor
@Observable
final class StatusAppViewModel {

    // MARK: - Properties

    private(set) var disableComposeButton = true

    private let authSessionService: any AuthSessionServiceProtocol
    private let sessionService: any SessionServiceProtocol

    @ObservationIgnored private var observationTask: Task<Void, Never>?
    @ObservationIgnored private var hasAddresses = false

    // MARK: - Lifecycle

    init(
        authSessionService: any AuthSessionServiceProtocol,
        sessionService: any SessionServiceProtocol
    ) {
        self.authSessionService = authSessionService
        self.sessionService = sessionService

        if case let .account(current) = sessionService.accountSnapshot {
            hasAddresses = !current.addresses.isEmpty
        }
        updateComposeButton(isLoggedIn: authSessionService.isLoggedInSnapshot)

        observeSessionChanges()
    }

    deinit {
        observationTask?.cancel()
    }

    // MARK: - Private

    private func observeSessionChanges() {
        observationTask = Task { [weak self, authSessionService, sessionService] in
            let initialLoggedIn = await authSessionService.isLoggedIn

            let accountTask = Task { [weak self] in
                for await account in sessionService.observeAccount() {
                    let hasAddresses: Bool = switch account {
                    case .notSynchronized:
                        false
                    case let .account(current):
                        !current.addresses.isEmpty
                    }

                    let isLoggedIn = await authSessionService.isLoggedIn

                    guard let self else { return }

                    self.hasAddresses = hasAddresses
                    disableComposeButton = !isLoggedIn || !hasAddresses
                }
            }

            self?.updateComposeButton(isLoggedIn: initialLoggedIn)

            for await isLoggedIn in authSessionService.observeLoginState() {
                guard let self else { break }

                updateComposeButton(isLoggedIn: isLoggedIn)
            }

            accountTask.cancel()
        }
    }

    private func updateComposeButton(
        isLoggedIn: Bool
    ) {
        disableComposeButton = !isLoggedIn || !hasAddresses
    }
}
