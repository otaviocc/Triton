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

    import PastebinPersistenceService
    import SwiftData

    @MainActor
    extension Paste {

        // MARK: - Public

        static func makePaste(
            listed: Bool = true
        ) -> Paste {
            Paste(
                title: "hello.swift",
                content: """
                func hello() -> String {
                    "Hello"
                }
                """,
                timestamp: 123_123_123,
                address: "otaviocc",
                listed: listed
            )
        }

        static func makePaste(
            count: Int,
            in container: ModelContainer
        ) {
            for index in 0..<count {
                let paste = Paste(
                    title: "paste\(index).md",
                    content: "hello, world!",
                    timestamp: 123_123_123,
                    address: "otaviocc",
                    listed: index % 2 == 0
                )

                container.mainContext.insert(
                    paste
                )
            }
        }
    }

#endif
