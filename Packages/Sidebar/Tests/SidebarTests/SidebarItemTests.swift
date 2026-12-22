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

import Testing
@testable import Sidebar

struct SidebarItemTests {

    @Test
    func `It should list Charms after Wordwrap`() {
        #expect(
            SidebarItem.features.suffix(2) == [.wordwrap, .charms],
            "It should be the last feature"
        )
    }

    @Test
    func `It should present Charms as a feature`() {
        // Given
        let item = SidebarItem.charms

        // Then
        #expect(
            item.label == "Charms",
            "It should be labelled with the name of the feature"
        )
        #expect(
            item.systemImageName == "gift",
            "It should use the symbol of the feature"
        )
        #expect(
            item.destination == .charms,
            "It should navigate to Charms"
        )
    }
}

// swiftlint:enable identifier_name
