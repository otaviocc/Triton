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
    extension GivenCharm {

        // MARK: - Public

        static func makeGivenCharm(
            direction: CharmDirection = .received,
            giftID: Int = 1,
            charmID: String = "coffee",
            name: String = "The Coffee Charm",
            person: String? = "alice",
            isFormerMember: Bool = false,
            note: String? = "Thank you for all the coffee chats!",
            isNotePrivate: Bool = false,
            isNoteHidden: Bool = false
        ) -> GivenCharm {
            GivenCharm(
                address: "otaviocc",
                direction: direction,
                giftID: giftID,
                charmID: charmID,
                name: name,
                sender: direction == .received ? person : "otaviocc",
                recipient: direction == .received ? "otaviocc" : person,
                isSenderFormerMember: direction == .received && isFormerMember,
                isRecipientFormerMember: direction == .sent && isFormerMember,
                given: 1_796_040_000 - Double(giftID) * 86400,
                note: note,
                isNotePrivate: isNotePrivate,
                isNoteHidden: isNoteHidden
            )
        }

        static func makeGivenCharms(
            in container: ModelContainer
        ) {
            for direction in CharmDirection.allCases {
                let charms = [
                    makeGivenCharm(direction: direction),
                    makeGivenCharm(
                        direction: direction,
                        giftID: 2,
                        charmID: "night-owl",
                        name: "The Night Owl Charm",
                        note: "Only for you.",
                        isNotePrivate: true
                    ),
                    makeGivenCharm(
                        direction: direction,
                        giftID: 3,
                        charmID: "brass-and-woodwind",
                        name: "The Brass & Woodwind Charm",
                        person: nil,
                        isFormerMember: true,
                        isNoteHidden: true
                    ),
                    makeGivenCharm(
                        direction: direction,
                        giftID: 4,
                        charmID: "old-web",
                        name: "The Old Web Charm",
                        person: nil,
                        note: nil
                    )
                ]

                for charm in charms {
                    container.mainContext.insert(charm)
                }
            }
        }
    }

#endif
