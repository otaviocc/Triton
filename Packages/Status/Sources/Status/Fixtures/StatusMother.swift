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
    import StatusPersistenceService
    import SwiftData

    @MainActor
    extension Status {

        // MARK: - Public

        static func makeStatus() -> Status {
            Status(
                username: "otaviocc",
                statusID: "1",
                timestamp: 1.0,
                icon: "👨‍💻",
                content: "Coding.",
                externalURL: URL(string: "https://social.lol/@otaviocc")
            )
        }

        static func makeStatus(
            count: Int,
            in container: ModelContainer
        ) {
            for index in 0..<count {
                let status = Status(
                    username: "user\(index)",
                    statusID: "(index)",
                    timestamp: Double(index),
                    icon: "🤣",
                    content: "Nulla purus urna, bibendum nec purus."
                )

                container.mainContext.insert(
                    status
                )
            }
        }
    }

#endif
