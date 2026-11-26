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

public extension FetchDescriptor where T == WordwrapEntry {

    // MARK: - Nested types

    /// Sort options for entry lists.
    ///
    /// This enum provides sorting options for organizing entry collections,
    /// allowing the UI to display entries ordered by creation date
    /// in either descending or ascending order.
    enum SortOption {

        case createdNewest
        case createdOldest
    }

    // MARK: - Public

    /// Creates the default fetch descriptor sorted by creation date, newest first.
    ///
    /// - Returns: A `FetchDescriptor<WordwrapEntry>` configured for newest-first sort.
    static func makeDefault() -> FetchDescriptor<WordwrapEntry> {
        .init(sortBy: [.init(\.created, order: .reverse)])
    }

    /// Creates a fetch descriptor for a specific address with custom sorting.
    ///
    /// This method creates a descriptor that filters entries by address and applies
    /// the specified sorting order. The address filtering ensures that only entries
    /// belonging to the specified user address are returned.
    ///
    /// A secondary sort by entry identifier is applied to ensure consistent
    /// ordering when multiple entries have the same creation timestamp.
    ///
    /// - Parameters:
    ///   - address: The user address to filter entries by.
    ///   - sort: The sort option to apply to the entry results.
    /// - Returns: A `FetchDescriptor<WordwrapEntry>` configured with the address filter and sort order.
    static func make(
        for address: String,
        sortedBy sort: SortOption
    ) -> FetchDescriptor<WordwrapEntry> {
        let sortDescriptors: [SortDescriptor<WordwrapEntry>] = switch sort {
        case .createdNewest: [.init(\.created, order: .reverse), .init(\.entry, order: .reverse)]
        case .createdOldest: [.init(\.created, order: .forward), .init(\.entry, order: .forward)]
        }

        return .init(
            predicate: #Predicate<WordwrapEntry> { model in
                model.address == address
            },
            sortBy: sortDescriptors
        )
    }
}
