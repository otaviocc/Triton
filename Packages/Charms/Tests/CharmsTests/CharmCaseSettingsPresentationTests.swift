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

// swiftlint:disable identifier_name

import CharmsPersistenceService
import Testing
@testable import Charms

@MainActor
struct CharmCaseSettingsPresentationTests {

    @Test
    func `It should allow no change until the settings are loaded`() {
        // Given
        let settings: CharmCaseSettings? = nil

        // Then
        #expect(
            !settings.canChangeVisibility && !settings.canShowSentCharms,
            "It should disable both toggles"
        )
    }

    @Test(arguments: [true, false], [true, false])
    func `It should allow showing sent charms only in a public charm case`(
        isPublic: Bool,
        showsSentCharms: Bool
    ) {
        // Given
        let settings: CharmCaseSettings? = CharmCaseSettings(
            address: "alice",
            isPublic: isPublic,
            showsSentCharms: showsSentCharms
        )

        // Then
        #expect(
            settings.canChangeVisibility,
            "It should always allow changing the visibility of a loaded charm case"
        )
        #expect(
            settings.canShowSentCharms == isPublic,
            "It should depend only on whether the charm case is public"
        )
    }
}

// swiftlint:enable identifier_name
