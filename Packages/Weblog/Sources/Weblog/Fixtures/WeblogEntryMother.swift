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
    import WeblogPersistenceService

    @MainActor
    extension WeblogEntry {

        // MARK: - Public

        static func makeWeblogEntry(
            isDraft: Bool
        ) -> WeblogEntry {
            WeblogEntry(
                id: "blogpostID",
                title: "This is a test",
                body: "This is just a test post. ",
                date: 12_312_312,
                status: isDraft ? "draft" : "live",
                location: "/2022/12/my-weblog-post",
                address: "otaviocc"
            )
        }

        static func makeWeblogEntry(
            count: Int,
            in container: ModelContainer
        ) {
            for index in 0..<count {
                let entry = WeblogEntry(
                    id: "entry-\(index)",
                    title: "Test Entry \(index)",
                    body: "This is the body for test entry \(index). Lorem ipsum dolor sit amet, consectetur adipiscing elit.",
                    date: Double(1_700_000_000 + (index * 86400)),
                    status: index % 3 == 0 ? "draft" : "published",
                    location: "test-entry-\(index)",
                    address: "otaviocc"
                )

                container.mainContext.insert(
                    entry
                )
            }
        }
    }

#endif
