# ADR-016: SwiftUI Previews with Mother Objects

**Status:** Accepted

**Date:** 2025-01-11

**Context:**

SwiftUI Previews enable rapid UI development by providing live visual feedback without running the full application. However, previews require:

1. **Realistic data:** Views need properly configured view models and data
2. **Dependencies:** View models depend on services, repositories, etc.
3. **Multiple states:** Need to preview different UI states (empty, with content, logged in or out)
4. **Maintainability:** Fixture creation should be reusable and consistent
5. **Simplicity:** Previews should be easy to write

I needed a pattern for creating preview fixtures that would:
- Provide realistic preview data
- Be reusable across previews
- Keep preview code clean and readable
- Make it easy to create different scenarios

**Decision:**

I adopted the Mother Object pattern (https://martinfowler.com/bliki/ObjectMother.html) for creating the fixtures used in SwiftUI Previews. A Mother Object is a namespace of factory methods that return fully configured objects with realistic data.

**Implementation Pattern:**

### Mother Object Structure

```swift
#if DEBUG

    import AuthSessionServiceInterface

    enum SidebarViewModelMother {

        @MainActor
        static func makeSidebarViewModel(
            loggedIn: Bool = false
        ) -> SidebarViewModel {
            .init(
                authSessionService: AuthSessionServiceMother.makeAuthSessionService(
                    loggedIn: loggedIn
                )
            )
        }
    }

#endif
```

**Key Characteristics:**

1. **DEBUG-only:** Wrapped in `#if DEBUG` to exclude from release builds
2. **Enum (no cases):** Namespace for factory methods, cannot be instantiated
3. **Static methods:** All factory methods are static
4. **Sensible defaults:** Parameters have default values for common cases
5. **Composable:** Mother Objects call other Mother Objects
6. **@MainActor when needed:** For view models and SwiftData models

**Usage in Previews:**

```swift
#Preview("Logged in") {
    SidebarView(
        viewModel: SidebarViewModelMother.makeSidebarViewModel(
            loggedIn: true
        ),
        selection: .constant(.statuslog)
    )
    .frame(width: 180)
}

#Preview("Logged out") {
    SidebarView(
        viewModel: SidebarViewModelMother.makeSidebarViewModel(
            loggedIn: false
        ),
        selection: .constant(.weblog)
    )
    .frame(width: 180)
}
```

**Mother Object Patterns:**

### Services and Repositories

The Mother returns the protocol type. The fake that implements it is a private nested type, so nothing outside the Mother can name it.

```swift
enum PURLsRepositoryMother {

    private final class FakePURLsRepository: PURLsRepositoryProtocol {

        var purlsContainer: ModelContainer {
            persistenceService.container
        }

        private let persistenceService = PURLsPersistenceServiceFactory()
            .makePURLsPersistenceService(
                inMemory: true,
                authSessionService: AuthSessionServiceMother.makeAuthSessionService()
            )

        init(count: Int) {
            Task {
                await PURL.makePURL(
                    count: count,
                    in: purlsContainer
                )
            }
        }

        func fetchPURLs() {}
        func addPURL(address: String, name: String, url: String) {}
        func deletePURL(address: String, name: String) async throws {}
    }

    static func makePURLsRepository(
        count: Int = 5
    ) -> any PURLsRepositoryProtocol {
        FakePURLsRepository(count: count)
    }
}
```

A fake repository owns an in-memory SwiftData container and fills it with fixture models, so a preview can run a real `@Query` against it.

Services that several packages need publish their Mother from the interface target. `AuthSessionServiceMother` and `SessionServiceMother` are `public` and live in `AuthSessionServiceInterface` and `SessionServiceInterface`.

### View Models

```swift
enum PURLsListViewModelMother {

    @MainActor
    static func makePURLsListViewModel() -> PURLsListViewModel {
        .init(
            repository: PURLsRepositoryMother.makePURLsRepository(),
            clipboardService: ClipboardServiceMother.makeClipboardService()
        )
    }
}
```

### SwiftData Models

Model fixtures are static methods in an extension on the model, in a `{Model}Mother.swift` file. One variant returns a single model for a row preview. The other inserts a number of models into a container for a list preview.

```swift
@MainActor
extension PURL {

    static func makePURL() -> PURL {
        PURL(
            name: "omglol",
            url: URL(string: "https://home.omg.lol/referred-by/otaviocc")!,
            address: "otaviocc"
        )
    }

    static func makePURL(
        count: Int,
        in container: ModelContainer
    ) {
        for index in 0..<count {
            let purl = PURL(
                name: "purl\(index)",
                url: URL(string: "http://subdomain\(index).otavio.lol")!,
                address: "otaviocc"
            )

            container.mainContext.insert(purl)
        }
    }
}
```

**Previewing Rows and Lists:**

A row takes its model and the feature's shared list view model:

```swift
#Preview {
    PURLView(
        purl: PURL.makePURL(),
        viewModel: PURLsListViewModelMother.makePURLsListViewModel()
    )
    .frame(width: 420)
}
```

A list reads from SwiftData, so its preview injects the fake repository's container:

```swift
#Preview("With Content") {
    let repository = PURLsRepositoryMother.makePURLsRepository()

    PURLsListView(
        address: "otaviocc",
        sort: .nameAscending,
        viewModel: PURLsListViewModelMother.makePURLsListViewModel()
    )
    .modelContext(repository.purlsContainer.mainContext)
    .frame(width: 420)
}

#Preview("Without Content") {
    let repository = PURLsRepositoryMother.makePURLsRepository(count: 0)

    PURLsListView(
        address: "otaviocc",
        sort: .nameAscending,
        viewModel: PURLsListViewModelMother.makePURLsListViewModel()
    )
    .modelContext(repository.purlsContainer.mainContext)
    .frame(width: 420)
}
```

**Coverage:**

65 of the 85 files that declare a view have at least one preview. The ones without are most feature root views (`PURLsApp`, `StatusApp`, and so on), Charms's `SearchableCharmsGrid`, `CharmsGrid` and `CharmCaseMenu`, two of the app target's views, Status's `AddressView`, and a few small `DesignSystem` pieces.

**Benefits of Mother Object Pattern:**

1. **Reusability:** Same fixtures used across previews
2. **Consistency:** Uniform preview data across features
3. **Readability:** Preview code is clean and intention-revealing
4. **Maintainability:** Changes to object creation centralized
5. **Discoverability:** Easy to find existing fixtures
6. **Composition:** Mother Objects build on each other

**File Organization:**

```
PackageName/
├── Sources/
│   ├── PackageName/
│   │   └── Fixtures/
│   │       ├── PURLsListViewModelMother.swift   # View model
│   │       ├── PURLsRepositoryMother.swift      # Fake repository
│   │       ├── ClipboardServiceMother.swift     # Fake service
│   │       └── PURLMother.swift                 # Model extension
```

Every Mother lives in a `Fixtures/` folder of the target that uses it. A fixture that no preview or test uses is deleted, not kept for later.

**Naming Convention:**

- **File:** `{Type}Mother.swift` (e.g., `PURLsListViewModelMother.swift`)
- **Enum:** `{Type}Mother` (e.g., `PURLsListViewModelMother`)
- **Methods:** `make{Type}()` with parameters for variation
- **Model fixtures:** `extension {Model}` with `make{Model}()` methods, in `{Model}Mother.swift`
- **Fakes:** `Fake{Type}`, private and nested in the Mother

**Consequences:**

### Positive

- **Rapid development:** Fast UI iteration with live previews
- **Visual testing:** Catch UI issues immediately
- **Multiple states:** Easy to preview edge cases
- **Reduced boilerplate:** Clean, readable preview code
- **Reusable fixtures:** Same code for every preview of a type
- **Documentation:** Previews serve as living documentation
- **No release bloat:** DEBUG-only code excluded from builds

### Negative

- **Maintenance:** Mother Objects need updates when APIs change
- **Discovery:** Need to know Mother Objects exist
- **Duplication:** Similar patterns across features

### Neutral

- **Pattern consistency:** Team must understand and follow pattern
- **Fixture realism:** Balance between simple and realistic data

**Integration with Testing:**

Unit tests do not use Mothers. A Mother's fakes do nothing and record nothing, so tests use `<Protocol>Mock` doubles instead, from the test target's `Stubs/` folder or, when several targets share one, from a TestSupport target ([ADR-019](ADR-019-unit-testing-conventions.md), [ADR-022](ADR-022-shared-test-doubles-in-test-support-targets.md)). Some tests written before that decision still use Mothers: `UploadViewModelTests` (`PicsAltTextServiceMother`, `DataMother`), `CreateEntryViewModelTests`, `WordwrapAppViewModelTests` and `EntriesListViewModelTests` (`WordwrapRepositoryMother`, `AuthSessionServiceMother`, `EntriesListViewModelMother`), and `AuthSessionServiceTests` (`KeychainStoreMother`).

**Related Decisions:**

- [ADR-014: SwiftUI-First UI Development](ADR-014-swiftui-first-ui-development.md) - Previews are key to SwiftUI development
- [ADR-005: Adoption of Swift Observation Framework](ADR-005-adoption-of-swift-observation-framework.md) - @Observable view models work naturally in previews
- [ADR-019: Unit Testing Conventions for Repositories, Services and View Models](ADR-019-unit-testing-conventions.md) - Tests use Mocks, not Mothers

**Notes:**

The Mother Object pattern provides a clean, reusable approach to creating fixtures for SwiftUI Previews. Automated tests use their own Mocks, which can record calls and fail on demand, so the Mothers stay simple.
