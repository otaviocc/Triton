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

    private let isPresented: Binding<Bool>
    private let binding: Binding<String>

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
                EmojiCategoryBar(proxy: proxy)
                    .disabled(viewModel.isSearching)

                ScrollView {
                    if viewModel.isSearching {
                        EmojiSearchResultsGrid(
                            viewModel: viewModel,
                            selection: binding,
                            isPresented: isPresented
                        )
                    } else {
                        EmojiSectionsGrid(
                            viewModel: viewModel,
                            selection: binding,
                            isPresented: isPresented
                        )
                    }
                }

                TextField("Search", text: $viewModel.searchTerm)
                    .search(searchTerm: $viewModel.searchTerm)
            }
        }
        .padding()
        .background()
        .task {
            await viewModel.loadEmojis()
        }
    }
}

// MARK: - EmojiCategoryBar

private struct EmojiCategoryBar: View {

    // MARK: - Properties

    let proxy: ScrollViewProxy

    // MARK: - Public

    var body: some View {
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
}

// MARK: - EmojiSectionsGrid

private struct EmojiSectionsGrid: View {

    // MARK: - Properties

    let viewModel: EmojiPickerViewModel
    let selection: Binding<String>
    let isPresented: Binding<Bool>

    // MARK: - Public

    var body: some View {
        EmojiGrid {
            ForEach(Emoji.Category.allCases) { category in
                EmojiSection(
                    category: category,
                    emojis: viewModel.emojisByCategory[category] ?? [],
                    selection: selection,
                    isPresented: isPresented
                )
            }
        }
    }
}

// MARK: - EmojiSection

private struct EmojiSection: View {

    // MARK: - Properties

    let category: Emoji.Category
    let emojis: [Emoji]
    let selection: Binding<String>
    let isPresented: Binding<Bool>

    // MARK: - Public

    var body: some View {
        Section {
            ForEach(emojis) { emoji in
                EmojiButton(
                    emoji: emoji,
                    selection: selection,
                    isPresented: isPresented
                )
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
}

// MARK: - EmojiSearchResultsGrid

private struct EmojiSearchResultsGrid: View {

    // MARK: - Properties

    let viewModel: EmojiPickerViewModel
    let selection: Binding<String>
    let isPresented: Binding<Bool>

    // MARK: - Public

    var body: some View {
        EmojiGrid {
            ForEach(viewModel.filteredEmojis) { emoji in
                EmojiButton(
                    emoji: emoji,
                    selection: selection,
                    isPresented: isPresented
                )
            }
        }
    }
}

// MARK: - EmojiGrid

private struct EmojiGrid<Content: View>: View {

    // MARK: - Properties

    @ViewBuilder let content: Content

    private let columns = Array(
        repeating: GridItem(.flexible()),
        count: 6
    )

    // MARK: - Public

    var body: some View {
        LazyVGrid(columns: columns, pinnedViews: .sectionHeaders) {
            content
        }
    }
}

// MARK: - EmojiButton

private struct EmojiButton: View {

    // MARK: - Properties

    let emoji: Emoji
    let selection: Binding<String>
    let isPresented: Binding<Bool>

    // MARK: - Public

    var body: some View {
        Button {
            withAnimation {
                selection.wrappedValue = emoji.emoji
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
