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

import AuthSessionServiceTestSupport
import Testing
@testable import Sidebar

@MainActor
struct SidebarViewModelTests {

    @Test(
        arguments: [true, false]
    )
    func `It should show the logout button from the login snapshot as soon as it is created`(
        isLoggedIn: Bool
    ) {
        // When
        let viewModel = makeViewModel(
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: isLoggedIn)
        )

        // Then
        #expect(
            viewModel.showLogoutButton == isLoggedIn,
            "It should read the login snapshot without waiting for the observation stream"
        )
    }

    @Test
    func `It should follow the login state`() async {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: true)
        let viewModel = makeViewModel(authSessionService: authSessionService)

        // When
        await authSessionService.setAccessToken(nil)
        await wait { !viewModel.showLogoutButton }

        // Then
        #expect(
            !viewModel.showLogoutButton,
            "It should hide the logout button after logging out"
        )

        // When
        await authSessionService.setAccessToken("token")
        await wait { viewModel.showLogoutButton }

        // Then
        #expect(
            viewModel.showLogoutButton,
            "It should show the logout button again after logging back in"
        )
    }

    @Test
    func `It should not be kept alive by its observation task`() async {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: true)
        weak var weakViewModel: SidebarViewModel?

        do {
            let viewModel = makeViewModel(authSessionService: authSessionService)
            weakViewModel = viewModel

            await wait { authSessionService.activeLoginStateObserverCount == 1 }

            #expect(
                authSessionService.activeLoginStateObserverCount == 1,
                "It should be observing the login state"
            )
        }

        // When
        await wait { weakViewModel == nil }

        // Then
        #expect(
            weakViewModel == nil,
            "It should deallocate while observing the login state"
        )

        await wait { authSessionService.activeLoginStateObserverCount == 0 }

        #expect(
            authSessionService.activeLoginStateObserverCount == 0,
            "It should stop observing the login state once deallocated"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        authSessionService: AuthSessionServiceProtocolMock
    ) -> SidebarViewModel {
        SidebarViewModel(
            authSessionService: authSessionService
        )
    }
}

// swiftlint:enable identifier_name
