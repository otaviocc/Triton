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

struct CharmsSection: Equatable, Identifiable {

    // MARK: - Properties

    let title: String
    let charms: [CharmItem]

    var id: String {
        title
    }

    // MARK: - Public

    static func makeSections(
        of charms: [CharmItem],
        matching searchText: String = ""
    ) -> [CharmsSection] {
        let searchTerm = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let matches = searchTerm.isEmpty
            ? charms
            : charms.filter { charm in
                charm.name.localizedStandardContains(searchTerm)
                    || charm.visibleDetails.localizedStandardContains(searchTerm)
            }

        return Dictionary(grouping: matches, by: \.categoryName)
            .map(CharmsSection.init)
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }
}
