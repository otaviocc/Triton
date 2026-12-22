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

import SwiftData

/// The visibility settings of an address's Charm Case, stored in the local database.
@Model
public final class CharmCaseSettings {

    // MARK: - Properties

    public private(set) var address: String

    /// Whether anyone can see the Charm Case.
    public private(set) var isPublic: Bool

    /// Whether the Charm Case also shows the charms the address gave.
    public private(set) var showsSentCharms: Bool

    // MARK: - Unique constraints

    #Unique<CharmCaseSettings>([\.address])

    // MARK: - Lifecycle

    public init(
        address: String,
        isPublic: Bool,
        showsSentCharms: Bool
    ) {
        self.address = address
        self.isPublic = isPublic
        self.showsSentCharms = showsSentCharms
    }
}
