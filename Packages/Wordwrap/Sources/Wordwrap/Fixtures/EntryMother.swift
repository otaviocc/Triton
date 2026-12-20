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

#if DEBUG

    import Foundation
    import SwiftData
    import WordwrapPersistenceService

    @MainActor
    extension WordwrapEntry {

        // MARK: - Public

        static func makeEntry(
            published: Bool = true
        ) -> WordwrapEntry {
            WordwrapEntry(
                entry: "2026-11-26_093015",
                url: "https://wordwrap.lol/otaviocc/2026-11-26_093015",
                text: "Hello from the Wordwrap API!",
                created: 123_123_123,
                updatedAt: 123_123_123,
                address: "otaviocc",
                published: published,
                allowReplies: true,
                mastodonURL: nil
            )
        }

        static func makeEntry(
            count: Int,
            in container: ModelContainer
        ) {
            let texts = [
                "hello, world!",
                "Slow morning. Coffee, rain on the window, and nowhere to be until noon.",
                """
                Spent the afternoon rewriting the same paragraph. It is shorter now, \
                and I think it finally says what I meant the first time around. \
                Tomorrow I will probably disagree.
                """
            ]

            let now = Date.now

            for index in 0..<count {
                let day = Calendar.current.date(
                    byAdding: .day,
                    value: -(index / 2),
                    to: now
                ) ?? now
                let timestamp = day.timeIntervalSince1970 - Double(index % 2) * 60

                let entry = WordwrapEntry(
                    entry: "2026-11-26_09301\(index)",
                    url: "https://wordwrap.lol/otaviocc/2026-11-26_09301\(index)",
                    text: texts[index % texts.count],
                    created: timestamp,
                    updatedAt: timestamp,
                    address: "otaviocc",
                    published: index % 2 == 0,
                    allowReplies: index % 3 == 0,
                    mastodonURL: nil
                )

                container.mainContext.insert(
                    entry
                )
            }
        }
    }

#endif
