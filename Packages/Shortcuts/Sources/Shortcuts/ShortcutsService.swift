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

import Foundation
import Route
import SwiftUI

/// Service responsible for observing App Intent notifications and coordinating window actions.
///
/// This service bridges the gap between App Intents (which run in a separate process) and
/// the main application's UI layer. When App Intents are triggered from Spotlight, Siri, or
/// Shortcuts, they post notifications which this service observes and translates into
/// window opening actions.
///
/// ## Architecture
///
/// ```
/// User Trigger → App Intent → Notification → ShortcutsService → openWindow
/// (Spotlight)     (separate      (IPC)        (main app)      (SwiftUI)
///                  process)
/// ```
///
/// The service is thread-safe and conforms to `Sendable`.
public protocol ShortcutsServiceProtocol: Sendable {

    /// Sets up notification observers for all App Intent actions.
    ///
    /// This method registers observers for notifications posted by App Intents and translates
    /// them into window opening actions using the provided `OpenWindowAction`. Each observer
    /// executes on the main queue and uses `MainActor.assumeIsolated` to safely call the
    /// main actor-isolated `openWindow` function.
    ///
    /// ## Observed Intents
    ///
    /// - **Post Status**: Opens compose window with optional message and emoji
    /// - **Create PURL**: Opens PURL creation window
    /// - **Upload Picture**: Opens picture upload window
    /// - **Create Paste**: Opens paste creation window
    /// - **Create Wordwrap Entry**: Opens Wordwrap entry creation window
    ///
    /// - Parameter openWindow: SwiftUI's OpenWindowAction for creating new windows
    ///
    /// - Note: This method should be called once when the main scene appears. Multiple calls
    ///         will register duplicate observers.
    @MainActor
    func setUpObservers(openWindow: OpenWindowAction)
}

final class ShortcutsService: ShortcutsServiceProtocol {

    // MARK: - Properties

    private let notificationCenter: NotificationCenterProtocol

    @MainActor private var observers: [any NSObjectProtocol] = []

    // MARK: - Lifecycle

    init(
        notificationCenter: NotificationCenterProtocol
    ) {
        self.notificationCenter = notificationCenter
    }

    // MARK: - Public

    @MainActor
    func setUpObservers(openWindow: OpenWindowAction) {
        // The observers are replaced rather than accumulated, so that
        // calling this again (e.g. when the main window is reopened)
        // doesn't open a window more than once per intent.
        removeObservers()

        observe(.openComposeWindow) { notification in
            let message = notification.userInfo?[Notification.IntentKeys.message] as? String ?? ""
            let emoji = notification.userInfo?[Notification.IntentKeys.emoji] as? String ?? "💬"

            MainActor.assumeIsolated {
                openWindow(
                    id: ComposeWindow.id,
                    value: ComposeStatus(message: message, emoji: emoji)
                )
            }
        }

        observe(.openAddPURLWindow) { _ in
            MainActor.assumeIsolated {
                openWindow(id: AddPURLWindow.id)
            }
        }

        observe(.openUploadPictureWindow) { _ in
            MainActor.assumeIsolated {
                openWindow(id: UploadPictureWindow.id)
            }
        }

        observe(.openCreatePasteWindow) { _ in
            MainActor.assumeIsolated {
                openWindow(id: CreatePasteWindow.id)
            }
        }

        observe(.openCreateWordwrapEntryWindow) { _ in
            MainActor.assumeIsolated {
                openWindow(id: CreateWordwrapEntryWindow.id)
            }
        }
    }

    // MARK: - Private

    @MainActor
    private func observe(
        _ name: Notification.Name,
        using block: @escaping @Sendable (Notification) -> Void
    ) {
        let observer = notificationCenter
            .addObserver(
                forName: name,
                object: nil,
                queue: .main,
                using: block
            )

        observers.append(observer)
    }

    @MainActor
    private func removeObservers() {
        observers.forEach(notificationCenter.removeObserver)
        observers.removeAll()
    }
}
