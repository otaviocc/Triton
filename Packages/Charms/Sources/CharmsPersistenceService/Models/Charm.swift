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

import Foundation
import SwiftData

/// A catalogue charm stored in the local database.
@Model
public final class Charm {

    // MARK: - Properties

    /// The catalogue identifier, such as `coffee`.
    public private(set) var charmID: String

    public private(set) var name: String
    public private(set) var details: String
    public private(set) var category: String
    public private(set) var categoryName: String

    /// Whether members can give the charm.
    public private(set) var isGiveable: Bool

    /// Whether omg.lol gives the charm by itself.
    public private(set) var isAutomatic: Bool

    public private(set) var timesGiven: Int
    public private(set) var url: URL

    // MARK: - Unique constraints

    #Unique<Charm>([\.charmID])

    // MARK: - Lifecycle

    public init(
        charmID: String,
        name: String,
        details: String,
        category: String,
        categoryName: String,
        isGiveable: Bool,
        isAutomatic: Bool,
        timesGiven: Int,
        url: URL
    ) {
        self.charmID = charmID
        self.name = name
        self.details = details
        self.category = category
        self.categoryName = categoryName
        self.isGiveable = isGiveable
        self.isAutomatic = isAutomatic
        self.timesGiven = timesGiven
        self.url = url
    }
}
