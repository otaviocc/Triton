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
import ClipboardService
import MicroClient
import SessionServiceInterface
import SwiftUI

/// Factory responsible for creating the Wordwrap feature and its views.
///
/// `WordwrapAppFactory` manages the Wordwrap functionality including listing, creating,
/// and editing entries. It initializes the Wordwrap environment with required dependencies
/// and provides methods to create fully configured Wordwrap views.
///
/// ## Usage
///
/// ```swift
/// let factory = WordwrapAppFactory(
///     networkClient: client,
///     authSessionService: authSession,
///     sessionService: sessionService
/// )
///
/// let wordwrapView = factory.makeAppView()
/// ```
public final class WordwrapAppFactory {

    // MARK: - Properties

    private let environment: WordwrapEnvironment

    // MARK: - Lifecycle

    public init(
        networkClient: NetworkClientProtocol,
        authSessionService: any AuthSessionServiceProtocol,
        sessionService: any SessionServiceProtocol,
        clipboardService: any ClipboardServiceProtocol
    ) {
        environment = .init(
            networkClient: networkClient,
            authSessionService: authSessionService,
            sessionService: sessionService,
            clipboardService: clipboardService
        )
    }

    // MARK: - Public

    /// Creates the main Wordwrap feature view.
    ///
    /// This method constructs the Wordwrap feature's root view with all necessary
    /// dependencies injected. The view displays the list of entries and provides
    /// access to creation and editing functionality.
    ///
    /// - Returns: A configured Wordwrap view ready for presentation.
    @MainActor
    @ViewBuilder
    public func makeAppView() -> some View {
        let viewModelFactory = environment.viewModelFactory

        WordwrapApp(
            viewModel: viewModelFactory.makeWordwrapAppViewModel(),
            listViewModel: viewModelFactory.makeEntriesListViewModel()
        )
        .modelContainer(environment.modelContainer)
    }

    /// Creates the Wordwrap scenes.
    ///
    /// This method constructs both the create and edit entry scenes for the Wordwrap feature.
    /// The create scene provides keyboard shortcut support (Shift+Cmd+V) for quick access.
    ///
    /// - Returns: A configured group of scenes for entry management.
    @MainActor
    public func makeScene() -> some Scene {
        Group {
            CreateWordwrapEntryScene(environment: environment)
            EditWordwrapEntryScene(environment: environment)
        }
    }
}
