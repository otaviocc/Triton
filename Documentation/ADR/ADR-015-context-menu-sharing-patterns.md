# ADR-015: Context Menu Sharing Patterns

**Status:** Accepted

**Date:** 2025-01-11

**Context:**

Content items throughout the application (PURLs, pictures, weblog entries, pastes, Wordwrap entries, charms, statuses) need consistent sharing capabilities. Users should be able to:

1. **Copy URLs** in various formats (plain URL, Markdown)
2. **Share externally** using system share sheet
3. **Share internally** to Statuslog
4. **Manage items** with edit/delete actions

I needed to establish a consistent pattern for context menus that would:
- Provide intuitive sharing options
- Maintain consistency across features
- Use native macOS patterns
- Be easy to implement in new features

**Decision:**

I adopted a standardized context menu structure using SwiftUI's native `ShareLink` for external sharing, combined with custom copy and internal sharing actions.

**Context Menu Structure:**

Content item views build their menu from the same four groups, in this order, separated by `Divider()`:

1. **Edit** (e.g., Edit Paste, Edit Entry)
2. **Copy options** (URL first, then Markdown formats)
3. **Open in Browser, native `ShareLink`, Share on Statuslog**
4. **Delete** (always last)

A group whose actions need a public URL is hidden when the item has none. A view with no edit action starts at group 2. Statuses, Now pages and web pages cannot be deleted from the app, so their menus have no delete group.

**Views with Context Menus:**

| Row view | Menu struct | Notes |
|---|---|---|
| `PURLView` | `PURLContextMenu` | No edit action, starts at the copy group |
| `PictureView` | `PictureContextMenu` | Open in Browser and Share need `picture.pageURL` |
| `WeblogEntryView` | `WeblogEntryContextMenu` | Groups 2 and 3 are hidden for drafts |
| `PasteView` | `PasteContextMenu` | Groups 2 and 3 are hidden for unlisted pastes |
| `EntryView` (Wordwrap) | `EntryContextMenu` | Copy Text is always shown, URL actions only for public entries |
| `GivenCharmView` | `GivenCharmContextMenu` | Group 1 holds Give One Back, which opens the Give a Charm window, and Hide or Show Note. It is hidden when neither applies. Copy and share use the charm's Charmodex URL. Delete Note removes only the note, and is hidden unless the charm was received with one |
| `StatusView` | `StatusContextMenu` | Copy, open, quote and mute actions, no edit or delete |
| `NowView`, `WebpageView` | `NowContextMenu`, `WebpageContextMenu` | Edit, plus Open in Browser for the current version |

**Implementation:**

Each menu is a private `View` struct in the row's file, with the items inline in its `body`, and reads `openWindow` and `openURL` from the environment itself as needed.

- The menus with a delete group (`PURLContextMenu`, `PictureContextMenu`, `WeblogEntryContextMenu`, `PasteContextMenu`, `EntryContextMenu`, `GivenCharmContextMenu`) take the SwiftData model, the feature's shared list view model and a binding to the row's delete confirmation flag.
- `StatusContextMenu` takes the model and the list view model.
- `NowContextMenu` and `WebpageContextMenu` take the model and `isCurrent`.

```swift
struct PURLView: View {

    let purl: PURL
    let viewModel: PURLsListViewModel

    @State private var showDeleteConfirmation = false

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            // ... row content ...
        }
        .contextMenu {
            PURLContextMenu(
                purl: purl,
                viewModel: viewModel,
                showDeleteConfirmation: $showDeleteConfirmation
            )
        }
        .deleteConfirmation(isPresented: $showDeleteConfirmation) {
            viewModel.delete(purl)
        }
    }
}

private struct PURLContextMenu: View {

    let purl: PURL
    let viewModel: PURLsListViewModel

    @Binding var showDeleteConfirmation: Bool
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL

    var body: some View {
        // 2. Copy options
        Button {
            viewModel.copyPURLToClipboard(of: purl)
        } label: {
            Label("Copy PURL", systemImage: "link")
        }

        Button {
            viewModel.copyMarkdownToClipboard(of: purl)
        } label: {
            Label("Copy as Markdown URL", systemImage: "link")
        }

        Divider()

        // 3. Open, share, share on Statuslog
        Button {
            openURL(purl.permanentURL)
        } label: {
            Label("Open in Browser", systemImage: "safari")
        }

        ShareLink(item: purl.permanentURL) {
            Label("Share", systemImage: "square.and.arrow.up")
        }

        Button {
            let url = purl.permanentURL.absoluteString

            openWindow(
                id: ComposeWindow.id,
                value: ComposeStatus(
                    message: "Check out this: [\(url)](\(url))",
                    emoji: "🔗"
                )
            )
        } label: {
            Label("Share on Statuslog", systemImage: "message")
        }

        Divider()

        // 4. Delete
        Button {
            showDeleteConfirmation = true
        } label: {
            Label("Delete PURL", systemImage: "trash")
        }
    }
}
```

**Where the Logic Lives:**

- **Copy and delete:** methods on the shared list view model that take the model, such as `PURLsListViewModel.copyPURLToClipboard(of:)` and `delete(_:)`. The view holds no clipboard or deletion logic.
- **Derived URLs:** an extension on the model in the feature target, such as `PURL.permanentURL`, `Paste.permanentURL` and `SomePicture.pageURL`.
- **Edit:** the row's double-tap and the menu's Edit item both open the editor window with the model's `editRoute` (for example `Paste.editRoute`), defined in the same extension.
- **Delete:** the menu item only sets the row's `showDeleteConfirmation` flag. The `deleteConfirmation` modifier from `DesignSystem` shows the dialog, whose Delete button has the destructive role, and the row then calls the view model.
- **Share on Statuslog:** the menu builds a Markdown message from the item's URL and opens the compose window with `openWindow(id: ComposeWindow.id, value: ComposeStatus(...))`.
- **Quote:** `StatusContextMenu` adds Quote on Statuslog and Quote on Wordwrap to group 3. Both pass `Status.quoteMarkdown`, defined in `Status+Quote.swift`, to `ComposeStatus(message:)` or `CreateWordwrapEntry(text:)` respectively.

**Copy Format Conventions:**

- **Copy URL:** Plain URL string for pasting anywhere
- **Copy as Markdown Link:** `[Title](URL)` format for documentation
- **Feature-specific formats:** Markdown image for pictures, Markdown code block for pastes, plain text for Wordwrap entries

**ShareLink Benefits:**

1. **Native integration:** Uses macOS share sheet
2. **System services:** Access to Mail, Messages, AirDrop, etc.
3. **User familiarity:** Standard macOS sharing experience
4. **No custom code:** SwiftUI provides implementation
5. **Consistent icon:** `square.and.arrow.up` system symbol, where the system shows menu icons

**Internal Sharing Pattern:**

"Share on Statuslog" creates a status update with the item's URL:
- Provides cross-feature integration
- Encourages content discovery
- Maintains context within the application

**Consequences:**

### Positive

- **Consistency:** All content items share similar interaction patterns
- **Discoverability:** Context menus make sharing obvious
- **Native feel:** ShareLink provides standard macOS experience
- **Flexibility:** Multiple copy formats serve different use cases
- **Maintenance:** Pattern is easy to replicate in new features
- **Narrow invalidation:** The menu is its own view, so it does not re-run with the row's content

### Negative

- **Repetition:** Similar menu structs across features (the actions themselves live in the list view models)
- **Menu length:** Full menu can be lengthy with all options

### Neutral

- **Menu order:** Established order must be maintained for consistency
- **Feature parity:** New content types should follow same pattern

**Implementation Guidelines:**

1. **Always include ShareLink** - Provide native system sharing
2. **Maintain consistent ordering** - Follow the four-group structure
3. **Use dividers** - Separate logical groups of actions
4. **Delete last** - Always at the bottom, confirmed through `deleteConfirmation`
5. **View model methods** - Keep clipboard and deletion logic in the list view model, not the view
6. **One struct per menu** - A private `View` struct in the row's file, not `make…MenuItem()` methods

**Accessibility:**

- Every item is a `Label` with a system image and follows the system's choice to show or hide it, so the title alone must describe the action
- System icons provide visual recognition where the system shows them. Apple's macOS 27 release notes say most menu item symbol images are hidden by default. `DropdownMenuView` keeps its checkmark visible with `.labelStyle(.titleAndIcon)`, because the checkmark shows state
- VoiceOver reads the label text

**Related Decisions:**

- [ADR-014: SwiftUI-First UI Development](ADR-014-swiftui-first-ui-development.md) - ShareLink is SwiftUI-native, and menus follow the view-struct rule
- [ADR-003: Feature-Based Package Organization](ADR-003-feature-based-package-organization.md) - Pattern implemented across features

**Notes:**

The standardized context menu pattern with ShareLink provides a consistent, native sharing experience across all content types. By establishing clear conventions for menu structure and actions, new features can easily maintain consistency with existing patterns.
