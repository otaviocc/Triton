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

import FoundationExtensions
import SwiftUI

/// A SwiftUI view that provides an emoji picker interface with category browsing and search functionality.
public struct EmojiPickerView: View {

    // MARK: - Properties

    @State private var viewModel = EmojiPickerViewModel()

    private var isPresented: Binding<Bool>
    private let binding: Binding<String>
    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    // MARK: - Lifecycle

    /// Initializes the emoji picker view.
    ///
    /// - Parameters:
    ///   - biding: A binding to the string that will receive the selected emoji.
    ///   - isPresented: A binding to control the presentation state of the picker.
    public init(
        binding: Binding<String>,
        isPresented: Binding<Bool>
    ) {
        self.binding = binding
        self.isPresented = isPresented
    }

    // MARK: - Public

    public var body: some View {
        VStack {
            ScrollViewReader { proxy in
                makeCategoriesView(proxy: proxy)
                    .disabled(viewModel.isSearching)

                ScrollView {
                    if viewModel.isSearching {
                        makeEmojiSearchResultsView()
                    } else {
                        makeEmojiSectionsView()
                    }
                }

                makeSearchView()
            }
        }
        .padding()
        .background()
    }

    // MARK: - Private

    private func makeCategoriesView(
        proxy: ScrollViewProxy
    ) -> some View {
        HStack(spacing: 12) {
            ForEach(Emoji.Category.allCases) { section in
                Button {
                    withAnimation(.easeInOut) {
                        proxy.scrollTo(section.id, anchor: .top)
                    }
                } label: {
                    Image(systemName: section.iconName)
                }
                .background()
                .buttonStyle(.borderless)
                .help(section.description)
                .accessibilityLabel(section.description)
            }
        }
    }

    private func makeEmojiSectionsView() -> some View {
        LazyVGrid(columns: columns, pinnedViews: .sectionHeaders) {
            ForEach(Emoji.Category.allCases) { section in
                makeEmojiSectionView(category: section)
            }
        }
    }

    @ViewBuilder
    private func makeEmojiSectionView(
        category: Emoji.Category
    ) -> some View {
        let emojis = viewModel.emojisByCategory[category] ?? []

        Section {
            ForEach(emojis, id: \.id) { emoji in
                makeEmojiIcon(emoji: emoji)
            }
        } header: {
            HStack {
                Text(category.rawValue)
                    .textCase(.uppercase)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .id(category.id)
                Spacer()
            }
            .padding([.top, .bottom], 2)
            .background()
        }
    }

    private func makeEmojiSearchResultsView() -> some View {
        LazyVGrid(columns: columns, pinnedViews: .sectionHeaders) {
            ForEach(viewModel.filteredEmojis, id: \.id) { emoji in
                makeEmojiIcon(emoji: emoji)
            }
        }
    }

    private func makeSearchView() -> some View {
        TextField("Search", text: $viewModel.searchTerm)
            .search(searchTerm: $viewModel.searchTerm)
    }

    private func makeEmojiIcon(
        emoji: Emoji
    ) -> some View {
        Button {
            withAnimation {
                binding.wrappedValue = emoji.emoji
            }
            isPresented.wrappedValue = false
        } label: {
            Text(emoji.emoji)
                .font(.largeTitle)
        }
        .buttonStyle(.plain)
        .help(emoji.description)
        .accessibilityLabel(emoji.description)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        EmojiPickerView(
            binding: .constant(""),
            isPresented: .constant(true)
        )
        .frame(width: 300)
    }

#endif
