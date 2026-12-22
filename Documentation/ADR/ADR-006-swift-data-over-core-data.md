# ADR-006: Swift Data over Core Data

**Status:** Accepted

**Date:** 2025-01-11

**Context:**

The OMG application initially used Core Data for persistence. However, as the application evolved, I realized that for a simple application with straightforward data models, Core Data's boilerplate was excessive:

- `.xcdatamodeld` files and data model editors
- `NSManagedObject` subclasses with Objective-C runtime requirements
- `NSFetchRequest` with string-based predicates
- Context management and merging complexities
- Boilerplate that outweighed the actual business logic

When Apple introduced Swift Data, it offered a modern alternative that matched the application's needs without the overhead.

**Decision:**

I migrated from Core Data to Swift Data for all persistence in the OMG application. The simpler API and reduced boilerplate were a better fit for this application's straightforward data models.

**Key Implementation Patterns:**

1. **@Model macro:** Persistence models marked with `@Model`, defined in each feature's PersistenceService target
2. **ModelContainer:** In the nine features that cache content (Status, PURLs, Now, Webpage, Pastebin, Wordwrap, Charms, Weblog, Pics), the PersistenceService factory creates its own named `ModelContainer`. The repository exposes it and the feature environment passes it to the views
3. **Main context:** PersistenceService implementations write through `container.mainContext` in `@MainActor` methods
4. **Value types in, models out:** Repositories hand the service `Storable…` structs. Only the service creates `@Model` instances
5. **Query patterns:** Views read with `@Query`, using `FetchDescriptor` factories that the PersistenceService target provides. Writes go through the PersistenceService protocol
6. **Schema changes stay lightweight:** There is no `VersionedSchema`, so every change to a `@Model` must let SwiftData's automatic migration open the store already on disk. If it cannot, `ModelContainer` creation fails, the PersistenceService factory hits its `fatalError("failed to create the storage container")`, and the app crashes at launch. So:
   - A new non-optional attribute gets a default value. `WeblogTag.address` and `SomeTag.address` are declared `= ""`. Rows stored before the change read back with an empty address, which no address queries, until the store is cleared on logout.
   - A renamed attribute keeps its stored name with `@Attribute(originalName:)`. `WordwrapEntry.updatedAt` is `@Attribute(originalName: "updated")`.
   - Each such change comes with a test that writes a store in the old shape to disk, using nested copies of the old `@Model`s, and then opens it with the current models: `WordwrapEntryTests`, `WeblogTagTests` and `PicsPersistenceServiceTests+Migration.swift`.

**Example Structure:**

```swift
// Model definition
@Model
public final class PURL {

    public private(set) var name: String
    public private(set) var url: URL
    public private(set) var hostname: String
    public private(set) var address: String

    #Unique<PURL>([\.address, \.name])

    public init(
        name: String,
        url: URL,
        address: String
    ) {
        self.name = name
        self.url = url
        self.address = address
        hostname = url.host ?? ""
    }
}

// PersistenceService usage
actor PURLsPersistenceService: PURLsPersistenceServiceProtocol {

    let container: ModelContainer

    @MainActor
    func deletePURL(
        address: String,
        name: String
    ) throws {
        let predicate = #Predicate<PURL> { purl in
            purl.name == name && purl.address == address
        }

        try container.mainContext.delete(
            model: PURL.self,
            where: predicate
        )

        try container.mainContext.save()
    }
}

// Query definition, used by the list view's @Query
public extension FetchDescriptor where T == PURL {

    static func make(
        for address: String,
        sortedBy sort: SortOption
    ) -> FetchDescriptor<PURL> { ... }
}
```

**Consequences:**

### Positive

- **Dramatically less boilerplate:** No .xcdatamodeld files, NSEntityDescription, or NSManagedObject subclasses
- **Type safety:** Compile-time checking instead of runtime string-based queries
- **Modern Swift:** Uses macros, property wrappers, and Swift's type system
- **Natural async:** Swift Data works seamlessly with async/await
- **Simpler relationships:** Relationships defined as regular Swift properties
- **Better fit for simple models:** Complexity matches actual needs
- **Predictable behavior:** Clearer mental model than Core Data's context management

### Negative

- **Migration effort:** Required rewriting persistence layer and data models
- **Data migration:** Had to handle Core Data to Swift Data data migration
- **Maturity:** Swift Data is newer with fewer resources than Core Data
- **Feature parity:** Some advanced Core Data features not available (not needed for this app)
- **Unforgiving schema changes:** A model change that automatic migration cannot handle crashes the app at launch on every machine with an existing store, so each change needs an on-disk test

### Neutral

- **Learning investment:** Different from Core Data, but simpler overall
- **Platform requirements:** Requires recent OS versions (acceptable tradeoff)

**Migration Strategy:**

The migration from Core Data to Swift Data involved:

1. Redefining models using @Model macro instead of NSManagedObject
2. Replacing NSFetchRequest with FetchDescriptor
3. Converting NSPredicate string-based queries to Swift-native predicates
4. Updating PersistenceService implementations to use ModelContext
5. Migrating existing Core Data stores to Swift Data (if needed)
6. Removing .xcdatamodeld files and Core Data stack setup

**Integration with Architecture:**

- **PersistenceService layer:** Each feature that caches content has a PersistenceService target that uses Swift Data
- **Repository coordination:** Repositories coordinate between NetworkService and PersistenceService
- **ModelContainer management:** Feature environments expose `modelContainer`, and the AppFactory injects it with `.modelContainer(_:)`
- **Isolation:** PersistenceService implementations are `actor` types whose SwiftData operations are `@MainActor` methods on the container's main context
- **Logout:** Each SwiftData PersistenceService observes logout events and clears its store
- **Not SwiftData:** `AuthPersistenceService` hands the access token to the auth session service, and `AccountUpdatePersistenceService` stores account data in the session service

**Related Decisions:**

- [ADR-002: Layered Architecture and Dependency Direction](ADR-002-layered-architecture-and-dependency-direction.md) - Swift Data lives in PersistenceService layer
- [ADR-004: Migration from Combine to Async/Await](ADR-004-migration-from-combine-to-async-await.md) - Swift Data naturally supports async/await
- [ADR-019: Unit Testing Conventions for Repositories, Services and View Models](ADR-019-unit-testing-conventions.md) - The on-disk migration tests are its exception to in-memory persistence

**Notes:**

For a simple application with straightforward data models, Swift Data's reduced boilerplate was a significant improvement. The migration was worthwhile to eliminate Core Data's complexity that wasn't justified by the application's actual needs.
