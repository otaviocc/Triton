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

import AuthRepository
import Foundation
import Observation
import OMGAPI

@MainActor
@Observable
final class LoginViewModel {

    // MARK: - Properties

    private let repository: AuthRepositoryProtocol
    private let requestFactory: AuthRequestFactory

    // MARK: - Computed Properties

    var codeRequestURL: URL {
        requestFactory.makeOAuthCodeRequestURL()!
    }

    // MARK: - Lifecycle

    init(
        repository: AuthRepositoryProtocol,
        requestFactory: AuthRequestFactory
    ) {
        self.repository = repository
        self.requestFactory = requestFactory
    }

    // MARK: - Public

    func handleDeeplinkURL(
        _ url: URL
    ) {
        Task { [weak self] in
            guard let self else { return }
            try? await repository.handleDeepLinkURL(url)
        }
    }
}
