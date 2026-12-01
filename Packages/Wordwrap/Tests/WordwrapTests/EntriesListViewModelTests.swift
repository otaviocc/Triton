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

// swiftlint:disable identifier_name

import Foundation
import Testing
@testable import Wordwrap

struct EntriesListViewModelTests {

    private static let noon: Double = 1_796_040_000
    private static let hour: Double = 3600
    private static let day: Double = 86400

    private static let cases: [([Double], [Bool])] = [
        ([], []),
        ([noon], [true]),
        ([noon, noon + hour, noon + hour * 2], [true, false, false]),
        ([noon, noon + hour, noon + day, noon + day + hour], [true, false, true, false]),
        ([noon + day + hour, noon + day, noon + hour, noon], [true, false, true, false]),
        ([noon + hour * 11, noon + hour * 13], [true, true])
    ]

    @Test(arguments: cases)
    @MainActor
    func `It should mark only the first entry of each day`(
        timestamps: [Double],
        expected: [Bool]
    ) throws {
        // Given
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let viewModel = EntriesListViewModelMother.makeEntriesListViewModel()

        // When
        let dayStarts = viewModel.startsNewDay(
            for: timestamps,
            calendar: calendar
        )

        // Then
        #expect(
            dayStarts == expected,
            "It should compare each entry with the one before it"
        )
    }
}

// swiftlint:enable identifier_name
