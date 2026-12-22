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

import DesignSystem
import Route
import SwiftUI

/// A SwiftUI view that displays the detail content for the selected application feature.
///
/// This view acts as the main content router in the application, switching between
/// different feature views based on the currently selected navigation item. It coordinates
/// with the app's dependency injection container to instantiate the appropriate feature
/// view through their respective app factories.
///
/// The view handles routing for all major application features including Statuslog,
/// PURLs, Account, Auth, Now page, Webpage, Pastebin, Wordwrap, Charms, Weblog, and some.pics.
struct DetailView: View {

    // MARK: - Properties

    let environment: any TritonEnvironmentProtocol

    @Binding var selectedFeature: RouteFeature?

    // MARK: - Public

    var body: some View {
        switch selectedFeature {
        case .statuslog:
            environment.statusAppFactory.makeAppView()
        case .purls:
            environment.purlsAppFactory.makeAppView()
        case .account:
            environment.accountAppFactory.makeAppView()
        case .auth:
            environment.authAppFactory.makeAppView()
        case .nowPage:
            environment.nowAppFactory.makeAppView()
        case .webpage:
            environment.webpageAppFactory.makeAppView()
        case .pastebin:
            environment.pastebinAppFactory.makeAppView()
        case .wordwrap:
            environment.wordwrapAppFactory.makeAppView()
        case .charms:
            environment.charmsAppFactory.makeAppView()
        case .weblog:
            environment.weblogAppFactory.makeAppView()
        case .somePics:
            environment.picsAppFactory.makeAppView()
        default:
            ContentUnavailableViewFactory.makeNotImplementedView()
        }
    }
}
