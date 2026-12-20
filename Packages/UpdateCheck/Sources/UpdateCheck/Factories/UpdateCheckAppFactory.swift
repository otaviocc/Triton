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

import MicroClient
import SwiftUI

/// Creates the notice that tells the user a newer version of Triton is available.
public final class UpdateCheckAppFactory {

    // MARK: - Properties

    private let environment: UpdateCheckEnvironment

    // MARK: - Lifecycle

    /// Creates the factory with a GitHub API client and the running app version.
    public init(
        networkClient: NetworkClientProtocol,
        currentVersion: String
    ) {
        environment = .init(
            networkClient: networkClient,
            currentVersion: currentVersion
        )
    }

    // MARK: - Public

    /// Creates a view that checks for a newer release and shows a link to it, or nothing when up to date.
    @MainActor
    public func makeAppView() -> some View {
        UpdateAvailableView(
            viewModel: environment.viewModelFactory.makeUpdateAvailableViewModel()
        )
    }
}
