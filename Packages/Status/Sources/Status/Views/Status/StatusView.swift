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
import StatusPersistenceService
import SwiftUI

struct StatusView: View {

    // MARK: - Properties

    let status: Status
    let viewModel: StatusListViewModel

    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        HStack(alignment: .top) {
            Text(status.icon)
                .font(.system(size: 56))
                .frame(width: 60, height: 60)

            VStack(alignment: .leading, spacing: 4) {
                AddressView(address: status.username)

                StatusMessage(
                    message: viewModel.attributedMessage(for: status)
                )

                StatusFooter(
                    date: Date(timeIntervalSince1970: status.timestamp),
                    hasReply: status.externalURL != nil
                )
            }
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .card(Int(status.timestamp))
        .contextMenu {
            makeContextualMenu()
        }
    }

    // MARK: - Private

    @ViewBuilder
    private func makeContextualMenu() -> some View {
        makeCopyStatusURLToClipboard()
        if status.externalURL != nil {
            makeCopyReplyURLToClipboard()
        }
        Divider()
        makeOpenInBrowserItem()
        if status.externalURL != nil {
            makeOpenReplyInBrowserItem()
        }
        Divider()
        makeMuteAddressItem()
    }

    private func makeOpenInBrowserItem() -> some View {
        Button {
            openURL(status.statusURL)
        } label: {
            Label("Open in Browser", systemImage: "safari")
        }
    }

    @ViewBuilder
    private func makeOpenReplyInBrowserItem() -> some View {
        if let replyURL = status.externalURL {
            Button {
                openURL(replyURL)
            } label: {
                Label("Open Reply in Browser", systemImage: "message")
            }
        }
    }

    private func makeMuteAddressItem() -> some View {
        Button {
            viewModel.muteAddress(of: status)
        } label: {
            Label(
                "Mute All @\(status.username)'s Posts",
                systemImage: "speaker.slash.fill"
            )
        }
    }

    private func makeCopyStatusURLToClipboard() -> some View {
        Button {
            viewModel.copyStatusURLToClipboard(of: status)
        } label: {
            Label("Copy Status URL", systemImage: "link")
        }
    }

    private func makeCopyReplyURLToClipboard() -> some View {
        Button {
            viewModel.copyReplyURLToClipboard(of: status)
        } label: {
            Label("Copy Reply URL", systemImage: "link")
        }
    }
}

// MARK: - StatusMessage

private struct StatusMessage: View {

    // MARK: - Properties

    let message: AttributedString

    // MARK: - Public

    var body: some View {
        Text(message)
            .font(.body)
            .foregroundStyle(.black)
    }
}

// MARK: - StatusFooter

private struct StatusFooter: View {

    // MARK: - Properties

    let date: Date
    let hasReply: Bool

    // MARK: - Public

    var body: some View {
        HStack {
            HStack(spacing: 4) {
                Image(systemName: "clock")
                    .foregroundStyle(.black)
                    .font(.subheadline)
                    .accessibilityHidden(true)

                Text(
                    .currentDate,
                    format: .reference(
                        to: date,
                        maxFieldCount: 1,
                        thresholdField: .year
                    )
                )
                .font(.subheadline)
                .foregroundStyle(.black)
            }

            Spacer()

            if hasReply {
                Image(systemName: "message")
                    .foregroundStyle(.black)
                    .font(.subheadline)
                    .accessibilityLabel("Has reply")
            }
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        StatusView(
            status: Status.makeStatus(),
            viewModel: StatusListViewModelMother.makeStatusListViewModel()
        )
        .frame(width: 420)
    }

#endif
