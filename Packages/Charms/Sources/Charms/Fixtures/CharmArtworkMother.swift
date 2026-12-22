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
    import SwiftData

    @MainActor
    extension CharmArtwork {

        // MARK: - Public

        static func makeSVG(
            fill: String = "#faa2c1"
        ) -> String {
            """
            <svg viewBox="0 0 512 512" xmlns="http://www.w3.org/2000/svg">\
            <path d="M64 0L448 0L512 64L512 448L448 512L64 512L0 448L0 64Z" fill="\(fill)"/>\
            <path d="M256 96L416 256L256 416L96 256Z" fill="#ffffff"/>\
            </svg>
            """
        }

        static func makeArtworks(
            in container: ModelContainer
        ) {
            let fills = [
                "coffee": "#faa2c1",
                "night-owl": "#748ffc",
                "brass-and-woodwind": "#ffd43b"
            ]

            for (charmID, fill) in fills {
                container.mainContext.insert(
                    CharmArtwork(
                        charmID: charmID,
                        svg: makeSVG(fill: fill)
                    )
                )
            }
        }
    }

#endif
