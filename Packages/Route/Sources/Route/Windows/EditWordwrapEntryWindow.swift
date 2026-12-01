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

/// Window configuration for editing an existing Wordwrap entry.
///
/// `EditWordwrapEntryWindow` defines the window identifier and display name
/// for the Wordwrap entry editing interface.
public enum EditWordwrapEntryWindow {

    public static let name = "Wordwrap Entry Editor"
    public static let id = "edit-wordwrap-entry-window"
}

/// Parameters for opening a Wordwrap entry editor window.
///
/// `EditWordwrapEntry` contains all the information needed to populate the
/// entry editor with existing entry content for modification.
public struct EditWordwrapEntry: Codable, Hashable {

    // MARK: - Properties

    /// The user's OMG address where the entry is hosted.
    public let address: String

    /// The identifier of the entry.
    public let entry: String

    /// The date the entry was created.
    public let created: Date

    /// The text of the entry.
    public let text: String

    /// Whether the entry is published or a draft.
    public let isPublished: Bool

    /// Whether other users can reply to the entry.
    public let allowsReplies: Bool

    /// Whether the entry has been cross-posted to Mastodon.
    public let isCrossPostedToMastodon: Bool

    // MARK: - Lifecycle

    public init(
        address: String,
        entry: String,
        created: Date,
        text: String,
        isPublished: Bool,
        allowsReplies: Bool,
        isCrossPostedToMastodon: Bool
    ) {
        self.address = address
        self.entry = entry
        self.created = created
        self.text = text
        self.isPublished = isPublished
        self.allowsReplies = allowsReplies
        self.isCrossPostedToMastodon = isCrossPostedToMastodon
    }
}
