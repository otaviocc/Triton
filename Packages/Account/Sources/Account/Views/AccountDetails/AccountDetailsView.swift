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
import SessionServiceInterface
import SwiftUI

struct AccountDetailsView: View {

    // MARK: - Properties

    let currentAccount: CurrentAccount
    let viewModel: AccountDetailsViewModel

    // MARK: - Public

    var body: some View {
        Form {
            AccountHeaderSection(
                name: currentAccount.name,
                email: currentAccount.email,
                creation: currentAccount.creation
            )

            AccountAddressesSection(
                addresses: currentAccount.addresses,
                viewModel: viewModel
            )
        }
        .scrollContentBackground(.hidden)
        .padding(8)
        .formStyle(.columns)
    }
}

// MARK: - AccountHeaderSection

private struct AccountHeaderSection: View {

    // MARK: - Properties

    let name: String
    let email: String
    let creation: Date

    // MARK: - Public

    var body: some View {
        let registrationDate = creation
            .formatted(
                date: .long,
                time: .omitted
            )

        Section("Account") {
            HStack {
                VStack(alignment: .leading) {
                    Text(name)
                        .bold()
                        .foregroundStyle(.primary)

                    Text(email)
                        .foregroundStyle(.secondary)

                    Text("Registered \(registrationDate)")
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(.omgBackground)
        }
    }
}

// MARK: - AccountAddressesSection

private struct AccountAddressesSection: View {

    // MARK: - Properties

    let addresses: [CurrentAccount.Address]
    let viewModel: AccountDetailsViewModel

    // MARK: - Public

    var body: some View {
        Section("Addresses") {
            List {
                ForEach(addresses, id: \.address) { address in
                    AccountAddressRow(
                        address: address,
                        isSelected: address.address == viewModel.selectedAddress,
                        viewModel: viewModel
                    )
                }
            }
        }
    }
}

// MARK: - AccountAddressRow

private struct AccountAddressRow: View {

    // MARK: - Properties

    let address: CurrentAccount.Address
    let isSelected: Bool
    let viewModel: AccountDetailsViewModel

    // MARK: - Public

    var body: some View {
        let registrationDate = address
            .creation
            .formatted(
                .relative(
                    presentation: .named,
                    unitsStyle: .wide
                )
            )

        let expirationDate = address
            .expire?
            .formatted(
                .relative(
                    presentation: .named,
                    unitsStyle: .wide
                )
            )

        let formattedExpire = if let expirationDate {
            address.hasExpired() ? "Expired \(expirationDate)" : "Expires \(expirationDate)"
        } else {
            "🌟 Lifetime address"
        }

        HStack {
            AvatarView(address: address.address)

            VStack(alignment: .leading) {
                Text(address.address)
                    .bold()
                    .foregroundStyle(.primary)

                Text("Registered \(registrationDate)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(formattedExpire)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if isSelected {
                Text("Current")
                    .textCase(.uppercase)
                    .font(.subheadline)
            } else {
                Button {
                    viewModel.selectAddress(address.address)
                } label: {
                    Text("Use This")
                        .textCase(.uppercase)
                        .font(.subheadline)
                }
                .help("Switch to this address")
                .buttonStyle(.borderedProminent)
            }
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        AccountDetailsView(
            currentAccount: CurrentAccountMother.makeCurrent(),
            viewModel: AccountDetailsViewModelMother.makeAccountDetailsViewModel()
        )
        .frame(width: 420)
    }

#endif
