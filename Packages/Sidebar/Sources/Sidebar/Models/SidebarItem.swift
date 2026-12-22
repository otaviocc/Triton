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

import Route

enum SidebarItem: CaseIterable {

    case statuslog
    case purls
    case webpage
    case nowPage
    case weblog
    case somePics
    case pastebin
    case wordwrap
    case charms
    case account
    case logIn
    case logOut

    // MARK: - Public

    static let features: [SidebarItem] = [
        .statuslog,
        .purls,
        .webpage,
        .nowPage,
        .weblog,
        .somePics,
        .pastebin,
        .wordwrap,
        .charms
    ]

    static func management(
        isLoggedIn: Bool
    ) -> [SidebarItem] {
        guard isLoggedIn else {
            return [.logIn]
        }

        return [.account, .logOut]
    }

    var label: String {
        switch self {
        case .statuslog: "Statuslog"
        case .purls: "PURLs"
        case .webpage: "Web Page"
        case .nowPage: "Now Page"
        case .weblog: "Weblog"
        case .somePics: "Pics"
        case .pastebin: "Pastebin"
        case .wordwrap: "Wordwrap"
        case .charms: "Charms"
        case .account: "Account"
        case .logIn: "Sign In"
        case .logOut: "Sign Out"
        }
    }

    var destination: RouteFeature {
        switch self {
        case .statuslog: .statuslog
        case .purls: .purls
        case .webpage: .webpage
        case .nowPage: .nowPage
        case .weblog: .weblog
        case .somePics: .somePics
        case .pastebin: .pastebin
        case .wordwrap: .wordwrap
        case .charms: .charms
        case .account: .account
        case .logIn: .auth
        case .logOut: .auth
        }
    }

    var systemImageName: String {
        switch self {
        case .statuslog: "message"
        case .purls: "link"
        case .webpage: "safari"
        case .nowPage: "clock"
        case .weblog: "text.below.photo"
        case .somePics: "photo"
        case .pastebin: "clipboard"
        case .wordwrap: "text.word.spacing"
        case .charms: "gift"
        case .account: "person.fill"
        case .logIn: "person.fill"
        case .logOut: "rectangle.portrait.and.arrow.right"
        }
    }
}
