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

import Charts
import DesignSystem
import SwiftUI

struct EntriesStatsHeader: View {

    // MARK: - Properties

    let stats: EntriesStats

    // MARK: - Public

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                StatWidget(
                    title: "Entries",
                    value: stats.total,
                    unit: nil
                )

                StatWidget(
                    title: "Current Streak",
                    value: stats.currentStreak,
                    unit: stats.currentStreak == 1 ? "day" : "days"
                )

                StatWidget(
                    title: "Longest Streak",
                    value: stats.longestStreak,
                    unit: stats.longestStreak == 1 ? "day" : "days"
                )
            }

            EntriesChart(
                days: stats.days,
                entries: stats.windowEntries,
                activeDays: stats.windowActiveDays,
                ceiling: stats.chartCeiling,
                labelDates: stats.axisLabelDates
            )
        }
    }
}

// MARK: - StatWidget

private struct StatWidget: View {

    // MARK: - Properties

    let title: String
    let value: Int
    let unit: String?

    // MARK: - Public

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value, format: .number)
                    .font(.title2)
                    .fontWeight(.bold)
                    .monospacedDigit()
                    .foregroundStyle(.primary)

                if let unit {
                    Text(unit)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(.omgBackground)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(unit.map { "\(value) \($0)" } ?? "\(value)")
    }
}

// MARK: - EntriesChart

private struct EntriesChart: View {

    // MARK: - Properties

    let days: [EntriesStats.Day]
    let entries: Int
    let activeDays: Int
    let ceiling: Int
    let labelDates: [Date]

    // MARK: - Public

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Last \(days.count) Days")
                .font(.caption)
                .textCase(.uppercase)
                .foregroundStyle(.secondary)

            Chart(days) { day in
                BarMark(
                    x: .value("Day", day.date, unit: .day),
                    y: .value("Entries", day.entries)
                )
                .foregroundStyle(.tint)
                .clipShape(RoundedRectangle(cornerRadius: 2))
            }
            .chartYScale(domain: 0...ceiling)
            .chartYAxis {
                AxisMarks(values: [0, ceiling]) {
                    AxisGridLine()
                    AxisValueLabel()
                }
            }
            .chartXAxis {
                AxisMarks(values: labelDates) {
                    AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                }
            }
            .frame(height: 72)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(.omgBackground)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Entries in the last \(days.count) days")
        .accessibilityValue("\(entries) entries on \(activeDays) of \(days.count) days")
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("With Content") {
        EntriesStatsHeader(
            stats: EntriesStatsMother.makeStats()
        )
        .padding(8)
        .frame(width: 420)
    }

    #Preview("Single Entry") {
        EntriesStatsHeader(
            stats: EntriesStatsMother.makeStats(daysAgo: [0])
        )
        .padding(8)
        .frame(width: 420)
    }

    #Preview("iPhone Width") {
        EntriesStatsHeader(
            stats: EntriesStatsMother.makeStats()
        )
        .padding(8)
        .frame(width: 375)
    }

#endif
