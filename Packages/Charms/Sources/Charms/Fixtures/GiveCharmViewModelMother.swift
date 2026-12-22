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

    import Foundation
    import SessionServiceInterface

    enum GiveCharmViewModelMother {

        // MARK: - Public

        @MainActor
        static func makeGiveCharmViewModel(
            charmID: String? = nil,
            recipient: String = "",
            rejectionMessage: String? = nil
        ) -> GiveCharmViewModel {
            .init(
                charmID: charmID,
                recipient: recipient,
                repository: CharmsRepositoryMother.makeCharmsRepository(
                    rejectionMessage: rejectionMessage
                ),
                sessionService: SessionServiceMother.makeSessionService(
                    account: .account(current: makeAccount()),
                    address: .address(current: "otaviocc")
                )
            )
        }

        // MARK: - Private

        private static func makeAccount() -> CurrentAccount {
            CurrentAccount(
                name: "Otávio",
                email: "otavio@example.com",
                creation: Date(timeIntervalSince1970: 0),
                addresses: ["otaviocc", "triton"].map { address in
                    CurrentAccount.Address(
                        address: address,
                        creation: Date(timeIntervalSince1970: 0),
                        expire: nil
                    )
                }
            )
        }
    }

#endif
