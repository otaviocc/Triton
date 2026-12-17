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

struct EntriesStatsTests {

    // MARK: - Properties

    private static let now: Double = 1_796_212_800
    private static let hour: Double = 3600
    private static let day: Double = 86400

    private static let today: Double = now
    private static let yesterday: Double = now - day
    private static let threeDaysAgo: Double = now - day * 3
    private static let weekAgo: Double = now - day * 7

    private static let orderings: [[Double]] = [
        [threeDaysAgo, today, weekAgo, yesterday],
        [weekAgo, threeDaysAgo, yesterday, today],
        [today, yesterday, threeDaysAgo, weekAgo]
    ]

    // MARK: - Tests

    @Test
    func `It should report zeros and an empty window when there are no entries`() throws {
        // Given
        let calendar = try Self.makeCalendar()
        let timestamps: [Double] = []

        // When
        let stats = EntriesStats(
            timestamps: timestamps,
            calendar: calendar,
            now: Date(timeIntervalSince1970: Self.now)
        )

        // Then
        #expect(stats.total == 0, "It should count no entries")
        #expect(stats.currentStreak == 0, "It should have no current streak")
        #expect(stats.longestStreak == 0, "It should have no longest streak")
        #expect(stats.days.count == 30, "It should still cover 30 days")
        #expect(stats.days.allSatisfy { $0.entries == 0 }, "It should zero-fill every day")
        #expect(stats.windowEntries == 0, "It should have no entries in the window")
        #expect(stats.windowActiveDays == 0, "It should have no active days in the window")
        #expect(stats.chartCeiling == 1, "It should keep the chart ceiling at least 1")
    }

    @Test
    func `It should count several entries on one day as one streak day`() throws {
        // Given
        let calendar = try Self.makeCalendar()
        let timestamps = [Self.now, Self.now - Self.hour, Self.now - Self.hour * 2]

        // When
        let stats = EntriesStats(
            timestamps: timestamps,
            calendar: calendar,
            now: Date(timeIntervalSince1970: Self.now)
        )

        // Then
        #expect(stats.total == 3, "It should count every entry")
        #expect(stats.currentStreak == 1, "It should count the day once")
        #expect(stats.longestStreak == 1, "It should count the day once")
        #expect(stats.days.last?.entries == 3, "It should put all three entries on today")
        #expect(stats.windowActiveDays == 1, "It should count one active day")
        #expect(stats.chartCeiling == 3, "It should use the busiest day as the chart ceiling")
    }

    @Test
    func `It should break a streak at a day without entries`() throws {
        // Given
        let calendar = try Self.makeCalendar()
        let timestamps = [
            Self.now,
            Self.now - Self.day,
            Self.now - Self.day * 3,
            Self.now - Self.day * 4,
            Self.now - Self.day * 5
        ]

        // When
        let stats = EntriesStats(
            timestamps: timestamps,
            calendar: calendar,
            now: Date(timeIntervalSince1970: Self.now)
        )

        // Then
        #expect(stats.currentStreak == 2, "It should stop the current streak at the gap")
        #expect(stats.longestStreak == 3, "It should find the longer run before the gap")
    }

    @Test
    func `It should keep the current streak when today is empty but yesterday is not`() throws {
        // Given
        let calendar = try Self.makeCalendar()
        let timestamps = [Self.now - Self.day, Self.now - Self.day * 2]

        // When
        let stats = EntriesStats(
            timestamps: timestamps,
            calendar: calendar,
            now: Date(timeIntervalSince1970: Self.now)
        )

        // Then
        #expect(stats.currentStreak == 2, "It should count the run ending yesterday")
        #expect(stats.days.last?.entries == 0, "It should show today as empty")
    }

    @Test
    func `It should reset the current streak when the last entry is older than yesterday`() throws {
        // Given
        let calendar = try Self.makeCalendar()
        let timestamps = [Self.now - Self.day * 2, Self.now - Self.day * 3]

        // When
        let stats = EntriesStats(
            timestamps: timestamps,
            calendar: calendar,
            now: Date(timeIntervalSince1970: Self.now)
        )

        // Then
        #expect(stats.currentStreak == 0, "It should have no current streak")
        #expect(stats.longestStreak == 2, "It should keep the longest streak")
    }

    @Test
    func `It should continue a streak across a month boundary`() throws {
        // Given
        let calendar = try Self.makeCalendar()
        let timestamps = [
            Self.now,
            Self.now - Self.day,
            Self.now - Self.day * 2,
            Self.now - Self.day * 3
        ]

        // When
        let stats = EntriesStats(
            timestamps: timestamps,
            calendar: calendar,
            now: Date(timeIntervalSince1970: Self.now)
        )

        // Then
        #expect(stats.currentStreak == 4, "It should join November 29 to December 2")
        #expect(stats.longestStreak == 4, "It should join November 29 to December 2")
    }

    @Test(arguments: orderings)
    func `It should not depend on the order of the entries`(
        timestamps: [Double]
    ) throws {
        // Given
        let calendar = try Self.makeCalendar()

        // When
        let stats = EntriesStats(
            timestamps: timestamps,
            calendar: calendar,
            now: Date(timeIntervalSince1970: Self.now)
        )

        // Then
        #expect(stats.total == 4, "It should count every entry")
        #expect(stats.currentStreak == 2, "It should find the run ending today")
        #expect(stats.longestStreak == 2, "It should find the longest run")
        #expect(
            stats.days.map(\.entries).filter { $0 > 0 } == [1, 1, 1, 1],
            "It should place each entry on its own day"
        )
    }

    @Test
    func `It should include an entry 29 days ago and exclude one 30 days ago`() throws {
        // Given
        let calendar = try Self.makeCalendar()
        let timestamps = [Self.now - Self.day * 29, Self.now - Self.day * 30]

        // When
        let stats = EntriesStats(
            timestamps: timestamps,
            calendar: calendar,
            now: Date(timeIntervalSince1970: Self.now)
        )

        // Then
        #expect(stats.days.count == 30, "It should cover 30 days")
        #expect(
            stats.days.first?.date == calendar.startOfDay(
                for: Date(timeIntervalSince1970: Self.now - Self.day * 29)
            ),
            "It should start the window 29 days ago"
        )
        #expect(
            stats.days.last?.date == calendar.startOfDay(
                for: Date(timeIntervalSince1970: Self.now)
            ),
            "It should end the window today"
        )
        #expect(stats.days.first?.entries == 1, "It should count the entry 29 days ago")
        #expect(stats.windowEntries == 1, "It should leave out the entry 30 days ago")
        #expect(stats.total == 2, "It should still count both entries in the total")
    }

    @Test
    func `It should summarize only the entries inside the window`() throws {
        // Given
        let calendar = try Self.makeCalendar()
        let timestamps = [
            Self.now,
            Self.now - Self.hour,
            Self.now - Self.day * 4,
            Self.now - Self.day * 10,
            Self.now - Self.day * 10 - Self.hour,
            Self.now - Self.day * 10 - Self.hour * 2,
            Self.now - Self.day * 45
        ]

        // When
        let stats = EntriesStats(
            timestamps: timestamps,
            calendar: calendar,
            now: Date(timeIntervalSince1970: Self.now)
        )

        // Then
        #expect(stats.windowEntries == 6, "It should sum the entries in the last 30 days")
        #expect(stats.windowActiveDays == 3, "It should count the days with entries in the window")
        #expect(stats.chartCeiling == 3, "It should use the busiest day as the chart ceiling")
    }

    @Test
    func `It should label every seventh day and leave the last days unlabeled`() throws {
        // Given
        let calendar = try Self.makeCalendar()
        let timestamps: [Double] = []

        // When
        let stats = EntriesStats(
            timestamps: timestamps,
            calendar: calendar,
            now: Date(timeIntervalSince1970: Self.now)
        )

        // Then
        #expect(
            stats.axisLabelDates == [0, 7, 14, 21].map { stats.days[$0].date },
            "It should label days 0, 7, 14 and 21 of the window"
        )
    }

    // MARK: - Private

    private static func makeCalendar() throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        return calendar
    }
}

// swiftlint:enable identifier_name
