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

struct EntriesStats: Equatable {

    // MARK: - Nested types

    struct Day: Equatable, Identifiable {

        // MARK: - Properties

        let date: Date
        let entries: Int

        var id: Date {
            date
        }
    }

    // MARK: - Properties

    static let windowLength = 30
    static let axisLabelStride = 7

    let total: Int
    let currentStreak: Int
    let longestStreak: Int
    let days: [Day]
    let windowEntries: Int
    let windowActiveDays: Int
    let chartCeiling: Int
    let axisLabelDates: [Date]

    // MARK: - Lifecycle

    init(
        timestamps: [Double],
        calendar: Calendar = .current,
        now: Date = .now
    ) {
        let countsByDay = timestamps.reduce(into: [Date: Int]()) { counts, timestamp in
            let day = calendar.startOfDay(for: Date(timeIntervalSince1970: timestamp))
            counts[day, default: 0] += 1
        }

        let today = calendar.startOfDay(for: now)
        let activeDays = Set(countsByDay.keys)

        let windowDays = (0..<Self.windowLength).reversed().compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: today).map { date in
                Day(date: date, entries: countsByDay[date] ?? 0)
            }
        }

        total = timestamps.count
        currentStreak = Self.currentStreak(
            in: activeDays,
            today: today,
            calendar: calendar
        )
        longestStreak = Self.longestStreak(
            in: activeDays,
            calendar: calendar
        )
        days = windowDays
        windowEntries = windowDays.reduce(0) { $0 + $1.entries }
        windowActiveDays = windowDays.count { $0.entries > 0 }
        chartCeiling = max(windowDays.map(\.entries).max() ?? 0, 1)
        axisLabelDates = stride(
            from: 0,
            to: windowDays.count - Self.axisLabelStride / 2,
            by: Self.axisLabelStride
        ).map { windowDays[$0].date }
    }

    // MARK: - Private

    private static func currentStreak(
        in activeDays: Set<Date>,
        today: Date,
        calendar: Calendar
    ) -> Int {
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)
        let start = activeDays.contains(today) ? today : yesterday

        guard var day = start else { return 0 }

        var streak = 0

        while activeDays.contains(day) {
            streak += 1

            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }

            day = previous
        }

        return streak
    }

    private static func longestStreak(
        in activeDays: Set<Date>,
        calendar: Calendar
    ) -> Int {
        var longest = 0
        var streak = 0
        var previousDay: Date?

        for day in activeDays.sorted() {
            let followsPrevious = previousDay
                .flatMap { calendar.date(byAdding: .day, value: 1, to: $0) }
                .map { calendar.isDate($0, inSameDayAs: day) } ?? false

            streak = followsPrevious ? streak + 1 : 1
            longest = max(longest, streak)
            previousDay = day
        }

        return longest
    }
}
