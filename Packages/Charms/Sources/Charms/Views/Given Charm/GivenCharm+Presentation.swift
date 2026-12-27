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
import Foundation
import FoundationExtensions
import Route

extension GivenCharm {

    var givenDate: Date {
        Date(timeIntervalSince1970: given)
    }

    var charmodexURL: URL {
        URL(charmodexFor: charmodexSearchText)
    }

    var isReceived: Bool {
        direction == CharmDirection.received.rawValue
    }

    var personDescription: String? {
        if isReceived {
            isSenderFormerMember ? "from a former member" : sender.map { "from @\($0)" }
        } else {
            isRecipientFormerMember ? "to a former member" : recipient.map { "to @\($0)" }
        }
    }

    var visibleNote: String? {
        note.flatMap { $0.isEmpty ? nil : $0 }
    }

    var showsPrivateNoteIndicator: Bool {
        visibleNote != nil && isNotePrivate
    }

    var showsHiddenNoteIndicator: Bool {
        visibleNote != nil && isNoteHidden
    }

    var canToggleNoteVisibility: Bool {
        canDeleteNote && !isNotePrivate
    }

    var canDeleteNote: Bool {
        isReceived && visibleNote != nil
    }

    var giveBackRoute: GiveCharm? {
        guard isReceived, !isSenderFormerMember, let sender else { return nil }

        return GiveCharm(recipient: sender)
    }

    var statuslogMessage: String {
        "Check out this: \(charmodexURL.markdownFormatted(title: name))"
    }

    private var charmodexSearchText: String {
        let prefix = "The "
        let suffix = " Charm"
        var searchText = name[...]

        if searchText.hasPrefix(prefix) {
            searchText = searchText.dropFirst(prefix.count)
        }

        if searchText.hasSuffix(suffix) {
            searchText = searchText.dropLast(suffix.count)
        }

        return searchText.lowercased()
    }
}
