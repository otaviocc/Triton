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

    import CharmsPersistenceService
    import Foundation
    import SwiftData

    @MainActor
    extension Charm {

        // MARK: - Public

        static func makeCharm(
            charmID: String = "coffee",
            name: String = "The Coffee Charm",
            details: String = "For those who run on caffeine.",
            category: String = "character",
            categoryName: String = "Character",
            isGiveable: Bool = true,
            timesGiven: Int = 12
        ) -> Charm {
            Charm(
                charmID: charmID,
                name: name,
                details: details,
                category: category,
                categoryName: categoryName,
                isGiveable: isGiveable,
                isAutomatic: false,
                timesGiven: timesGiven,
                url: URL(string: "https://charms.lol/charmodex#\(charmID)")!
            )
        }

        static func makeCharms(
            in container: ModelContainer
        ) {
            let charms = [
                makeCharm(),
                makeCharm(
                    charmID: "night-owl",
                    name: "The Night Owl Charm",
                    details: "For those who do their best work after midnight."
                ),
                makeCharm(
                    charmID: "brass-and-woodwind",
                    name: "The Brass & Woodwind Charm",
                    details: "For those who play with a lot of breath.",
                    category: "music-audio",
                    categoryName: "Music & Audio",
                    timesGiven: 1
                ),
                makeCharm(
                    charmID: "old-web",
                    name: "The Old Web Charm",
                    details: "For those who still miss guestbooks.",
                    category: "web",
                    categoryName: "The Web",
                    timesGiven: 0
                )
            ]

            for charm in charms {
                container.mainContext.insert(charm)
            }
        }
    }

#endif
