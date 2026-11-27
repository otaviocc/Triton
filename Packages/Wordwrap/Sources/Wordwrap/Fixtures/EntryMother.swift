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

    import SwiftData
    import WordwrapPersistenceService

    extension WordwrapEntry {

        // MARK: - Public

        @MainActor
        static func makeEntry(
            count: Int,
            in container: ModelContainer
        ) {
            for index in 0..<count {
                let entry = WordwrapEntry(
                    entry: "2026-11-26_09301\(index)",
                    url: "https://wordwrap.lol/otaviocc/2026-11-26_09301\(index)",
                    text: "hello, world!",
                    created: 123_123_123 + Double(index),
                    updated: 123_123_123 + Double(index),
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
