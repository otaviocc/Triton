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
import SwiftData

/// A SwiftData model representing a tag for categorizing and organizing pictures.
///
/// This model stores the tag titles used by the pictures of one address, so they can
/// be offered again when tagging that address's pictures. Each address keeps its own
/// tags: the same title can exist once per address.
///
/// The model uses SwiftData's `@Model` macro for automatic persistence capabilities
/// and includes a unique constraint on the address and title to prevent duplicate tags
/// within an address.
///
/// Usage example:
/// ```swift
/// let tag = SomeTag(address: "alice", title: "nature")
/// modelContext.insert(tag)
/// ```
@Model
public final class SomeTag {

    /// The OMG.LOL address whose pictures use the tag.
    ///
    /// The empty default lets a store written before tags were scoped per address open: its tag
    /// rows keep an empty address, so no real address's query returns them, and logout removes them.
    public private(set) var address = ""

    /// The title or label of the tag.
    ///
    /// This is the display text for the tag and, together with the address, its unique
    /// identifier within the local database. Tag titles are case-sensitive and should be
    /// user-friendly labels that describe the category or characteristic they represent.
    public private(set) var title: String

    // MARK: - Unique constraints

    #Unique<SomeTag>([\.address, \.title])

    /// Initializes a new tag with the specified address and title.
    ///
    /// - Parameters:
    ///   - address: The OMG.LOL address whose pictures use the tag.
    ///   - title: The display text for the tag, unique within the address.
    public init(
        address: String,
        title: String
    ) {
        self.address = address
        self.title = title
    }
}
