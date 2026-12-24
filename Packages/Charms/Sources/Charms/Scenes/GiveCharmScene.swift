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
import SwiftUI

struct GiveCharmScene: Scene {

    // MARK: - Properties

    private let environment: CharmsEnvironment

    // MARK: - Lifecycle

    init(
        environment: CharmsEnvironment
    ) {
        self.environment = environment
    }

    // MARK: - Public

    var body: some Scene {
        WindowGroup(
            GiveCharmWindow.name,
            id: GiveCharmWindow.id,
            for: GiveCharm.self
        ) { $gift in
            GiveCharmView(
                viewModel: environment.viewModelFactory.makeGiveCharmViewModel(
                    charmID: gift?.charmID,
                    recipient: gift?.recipient ?? ""
                ),
                charmodexViewModel: environment.viewModelFactory.makeCharmodexViewModel()
            )
            .frame(minWidth: 560, idealWidth: 560, maxWidth: 800)
            .modelContainer(environment.modelContainer)
        }
        .windowResizability(.contentSize)
        #if os(macOS)
            .keyboardShortcut("g", modifiers: [.shift, .command])
            .defaultPosition(.center)
        #endif
    }
}
