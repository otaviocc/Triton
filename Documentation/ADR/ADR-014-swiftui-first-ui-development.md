# ADR-014: SwiftUI-First UI Development

**Status:** Accepted

**Date:** 2025-01-11

**Context:**

When building the macOS application UI, I needed to decide on the UI framework approach. The options were:

1. **AppKit:** Traditional macOS framework with mature APIs
2. **Mixed approach:** SwiftUI with AppKit for specific features
3. **Pure SwiftUI:** SwiftUI exclusively, no AppKit/UIKit

Key considerations:
- **Modern development:** SwiftUI represents Apple's future direction
- **Cross-platform potential:** SwiftUI code could be reused for iOS/iPadOS
- **Declarative UI:** Simpler state management with SwiftUI
- **Consistency:** Single framework approach throughout
- **Learning investment:** SwiftUI is the better long-term investment

**Decision:**

I adopted a SwiftUI-only approach for the UI:

1. **All UI is SwiftUI** - Views, scenes, navigation, everything
2. **No AppKit or UIKit views** - No `NSViewRepresentable`, `UIViewRepresentable`, view controllers or storyboards
3. **DesignSystem package** - Shared SwiftUI components and styling
4. **View composition over inheritance** - SwiftUI patterns throughout
5. **SwiftUI-native solutions** - Work within SwiftUI's capabilities

The one place a platform framework is imported is outside the UI layer: `ClipboardService` in the `Utilities` package wraps the system pasteboard, with an AppKit implementation for macOS and a UIKit one for iOS behind `ClipboardServiceProtocol`. `UploadView` in Pics uses `PhotosUI` for the SwiftUI photo picker.

Charm artwork arrives from omg.lol as SVG source, which SwiftUI has no API to draw. `CharmArtworkView` in DesignSystem parses it and draws it in a `Canvas`, instead of going through AppKit's `NSImage`. The parser supports only what the artwork uses: nested `svg` elements and filled `path` elements. An SVG it cannot parse shows a placeholder.

**SwiftUI Usage:**

- **Views:** All feature views built with SwiftUI
- **Navigation:** `NavigationSplitView` in `TritonScene`, with the sidebar on one side and the selected feature on the other
- **Scenes:** `WindowGroup` for the main window and for the compose and edit windows, `Settings` for preferences
- **Modifiers:** Custom view modifiers in DesignSystem
- **State management:** @Observable view models (not Combine)
- **Data:** SwiftData `@Query` in list views
- **Layout:** SwiftUI layout system (VStack, HStack, LazyVStack, LazyVGrid, etc.)

**DesignSystem Package:**

Central package for reusable UI components:

```swift
// View modifiers
- card(_:)                    // CardViewModifier
- textFieldCard()             // TextFieldCardModifier
- deleteConfirmation(...)     // DeleteConfirmationModifier
- composerOptionsBar(...)     // ComposerOptionsBarModifier
- roundedIcon()               // RoundIconModifier
- toolbarButton()             // ToolbarButtonModifier
- RoundFaviconModifier, SearchTextModifier

// Toolbar items
- ProgressToolbarItem
- AddressPickerToolbarItem
- SelectionToolbarItem        // with Sort and Filter styles

// Views
- AvatarView, FaviconView
- CharmArtworkView
- TagView, TagListView
- DropdownMenuView
- EmojiPickerView
- ActivityBar
- CelebrationEffectView
- TipJarView

// Composer
- ComposerRow, ComposerTextEditor, ComposerCountView
- ComposerTagsRow, ComposerTagsViewModel

// Styles, colors and helpers
- ChipToggleStyle, DistancedLabelStyle
- Color palette and ShapeStyle definitions
- ContentUnavailableViewFactory
- FeatureRefreshAction focused value
```

**View Architecture:**

Each section or row of a view is its own `View` struct with narrow inputs. The parent's `body` only composes these structs.

```swift
struct PURLsListView: View {

    @Query private var purls: [PURL]

    private let viewModel: PURLsListViewModel

    init(
        address: SelectedAddress,
        sort: PURLsListSort,
        viewModel: PURLsListViewModel
    ) {
        self.viewModel = viewModel

        _purls = .init(.make(for: address, sortedBy: sort.sortOption))
    }

    var body: some View {
        Group {
            if purls.isEmpty {
                ContentUnavailableViewFactory.makeEmptyFeature(.purls)
            } else {
                PURLsList(
                    purls: purls,
                    viewModel: viewModel
                )
            }
        }
        .scrollContentBackground(.hidden)
        .task {
            try? await viewModel.fetchPURLs()
        }
    }
}

private struct PURLsList: View {

    let purls: [PURL]
    let viewModel: PURLsListViewModel

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(purls) { purl in
                    PURLView(
                        purl: purl,
                        viewModel: viewModel
                    )
                }
            }
            .padding(8)
        }
    }
}
```

**Composition Patterns:**

- **View structs, not `make…` methods:** A private `make…()` method that returns a section is inlined into the parent's `body` and re-runs with it. A struct re-runs only when its own inputs change. No feature view or app-target view uses `make…` view methods. The seven edit and compose scenes still have one `make…View(...)` helper each, which builds the window's view and its view model.
- **Private structs in the same file:** A section struct is `private` next to its parent. It moves to its own file only when a second view needs it, or when keeping it would push the parent's file over SwiftLint's 400-line `file_length` limit, as with `GiveCharmSidebar` in Charms.
- **Narrow inputs:** Pass the values a struct renders (`name: String`), not a whole model, when it only needs a few fields.
- **Actions through the view model:** A struct takes the view model and calls its method. It does not take a closure, because a closure cannot be compared and forces a re-run.
- **One list view model per feature:** A row takes its SwiftData model and the feature's shared list view model. There is no view model per row.
- **Derived values on the model:** Values a row shows or shares, such as `PURL.permanentURL`, live in an extension on the model in the feature target.
- **No filtering or sorting in `body`:** A filtered list is cached in `@State` and recomputed with `onChange` when an input changes, as `StatusListView` does for muted statuses. A cheap `map` over an already prepared array, such as the tag titles passed to `ComposerTagsRow`, stays inline.
- **View models are built once:** The feature's `AppFactory` builds them and the root view holds them in `@State` (see ADR-010).
- **Spinner replaces the address picker:** While a composer is submitting, `ProgressToolbarItem` takes the place of `AddressPickerToolbarItem` in its toolbar, because the address is fixed once the user sends, so there is nothing to pick, and the toolbar stays narrow, as in `AddPURLView`. A composer shows the picker only when there is an address other than the selected one, as `showAddressesPicker` does in `AddPURLViewModel`.
- **Modifiers:** Chain modifiers from DesignSystem

**Consequences:**

### Positive

- **Modern codebase:** Using Apple's recommended UI framework exclusively
- **Declarative syntax:** Easier to understand and maintain than imperative frameworks
- **Live previews:** Fast iteration with SwiftUI Previews
- **State management:** Natural integration with @Observable
- **Code reuse:** DesignSystem components shared across features
- **Future-proof:** Aligned with Apple's platform direction
- **Cross-platform potential:** Could port to iOS/iPadOS with minimal changes
- **No framework mixing in the UI:** Single mental model for every view
- **Consistency:** All UI follows SwiftUI patterns

### Negative

- **SwiftUI limitations:** Must work within framework capabilities
- **Evolving APIs:** SwiftUI changes across OS versions
- **Learning curve:** Some features require creative SwiftUI solutions

### Neutral

- **API changes:** Need to stay current with SwiftUI evolution
- **Testing:** SwiftUI testing approaches still maturing
- **Performance:** Understanding SwiftUI's performance characteristics

**Design System Benefits:**

- **Consistency:** Shared components ensure uniform UI
- **Maintainability:** Update once, apply everywhere
- **Productivity:** Reusable components speed development
- **Isolation:** Design system can be developed/tested independently

**Related Decisions:**

- [ADR-003: Feature-Based Package Organization](ADR-003-feature-based-package-organization.md) - Each feature contains SwiftUI views
- [ADR-005: Adoption of Swift Observation Framework](ADR-005-adoption-of-swift-observation-framework.md) - @Observable works naturally with SwiftUI
- [ADR-016: SwiftUI Previews with Mother Objects](ADR-016-swiftui-previews-with-mother-objects.md) - Previews enable rapid SwiftUI development

**Notes:**

SwiftUI-only UI development provides a consistent, modern approach. By building every view in SwiftUI and keeping the one platform-specific dependency (the pasteboard) behind a service protocol, the codebase maintains simplicity and aligns with Apple's platform direction. The DesignSystem package ensures consistency across features.
