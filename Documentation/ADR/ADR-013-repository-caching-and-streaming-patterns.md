# ADR-013: Repository Caching and Streaming Patterns

**Status:** Accepted

**Date:** 2025-01-11

**Context:**

Repositories coordinate between NetworkService and PersistenceService layers, managing how data flows between remote APIs and local storage. I needed to establish patterns for:

1. **Data freshness:** When to fetch from network vs local cache
2. **Real-time updates:** How to keep UI synchronized with data changes
3. **Offline support:** Enable viewing cached data without network
4. **Conflict resolution:** Handle discrepancies between local and remote data
5. **User experience:** Minimize loading states and perceived latency

**Decision:**

Every repository writes what it fetches from the network into SwiftData, and views read only from SwiftData. Repositories do this in one of two ways:

- **Stream-based (PURLs, Now, Webpage, Pastebin, Wordwrap):** The network service emits every fetched collection through an `AsyncStream`. The repository listens to the stream and persists what arrives. This is the pattern described below.
- **Direct (Pics, Weblog, Statuslog, AccountUpdate):** The repository's fetch method awaits the network service's result and stores it itself. Statuslog and AccountUpdate also fetch on a timer, every 30 seconds and every hour.

In both styles the cache, the queries and the refresh triggers are the same.

**Key Patterns:**

### 1. Stream-Based Synchronization

Repositories set up AsyncStream listeners that automatically persist incoming data:

```swift
actor PURLsRepository: PURLsRepositoryProtocol {
    private var streamTask: Task<Void, Never>?

    init(...) {
        Task {
            await startPURLsSync()
        }
    }

    deinit {
        streamTask?.cancel()
    }

    private func startPURLsSync() {
        streamTask = Task { [weak self, networkService] in
            // Listen to network service stream
            for await purls in networkService.purlsStream() {
                guard !Task.isCancelled, let self else { break }

                guard
                    await authSessionService.isLoggedIn,
                    case let .address(current) = await sessionService.address
                else { continue }

                // Automatically persist incoming data
                do {
                    let storablePurls = purls.map { purlResponse in
                        StorablePURL(
                            address: current,
                            purlResponse: purlResponse
                        )
                    }
                    try await persistenceService.storePURLs(address: current, purls: storablePurls)
                } catch {
                    print("Failed to persist PURLs: \(error)")
                }
            }
        }
    }
}
```

### 2. Network Service Streams

NetworkServices emit data through AsyncStream, enabling reactive updates:

```swift
actor PURLsNetworkService: PURLsNetworkServiceProtocol {
    private let purlsStreamContinuation: AsyncStream<[PURLResponse]>.Continuation
    private let purlsAsyncStream: AsyncStream<[PURLResponse]>

    nonisolated func purlsStream() -> AsyncStream<[PURLResponse]> {
        purlsAsyncStream
    }

    func fetchPURLs(for address: String) async throws {
        let purls = try await fetchPURLs(address: address)

        // Emit through stream for automatic caching
        purlsStreamContinuation.yield(purls)
    }

    func addPURL(address: String, name: String, url: String) async throws {
        _ = try await createPURL(address: address, name: name, url: url)

        // Fetch again and emit, so the new PURL reaches the cache
        let purls = try await fetchPURLs(address: address)
        purlsStreamContinuation.yield(purls)
    }
}
```

### 3. SwiftData as Cache

PersistenceServices own a SwiftData `ModelContainer`. The repository exposes it, the AppFactory injects it, and views query it directly:

```swift
public protocol PURLsRepositoryProtocol: Sendable {
    var purlsContainer: ModelContainer { get }
    // ...
}

// The list view builds its query from the address and sort order it is given
struct PURLsListView: View {

    @Query private var purls: [PURL]

    init(
        address: SelectedAddress,
        sort: PURLsListSort,
        viewModel: PURLsListViewModel
    ) {
        self.viewModel = viewModel

        _purls = .init(.make(for: address, sortedBy: sort.sortOption))
    }
}
```

Storing a fetched collection inserts or updates every item and then deletes the cached items of that address that the server no longer returned. The repository passes the address it fetched for, so an empty collection clears that address's cached items and leaves other addresses alone.

**Caching Strategy:**

- **Write-through:** Every network fetch is persisted to Swift Data, via the stream or by the repository directly
- **Read from cache:** Views use SwiftData @Query to read local data
- **Explicit refresh:** A list fetches when it appears, and the Refresh command fetches on demand
- **Polling:** `StatusRepository` fetches when it starts and then every 30 seconds. `AccountUpdateRepository` refreshes the account every hour
- **No complex merge:** Network data is source of truth, overwrites local
- **No optimistic updates:** A change reaches the cache only after the server accepted it
- **Cleared on logout:** Each SwiftData PersistenceService deletes its models when the user signs out

**Benefits of Stream-Based Approach:**

1. **Automatic synchronization:** Data flows continuously from network to storage
2. **Decoupled coordination:** Repository doesn't manually call persistence after each network call
3. **Real-time updates:** UI stays synchronized via SwiftData observation
4. **Task management:** Stream tasks are managed in repository lifecycle
5. **Cancellation support:** The repository cancels its stream task in `deinit`

**Conflict Resolution:**

Current approach: **Server wins** (last-write-wins)
- Network data always overwrites local cache
- No complex merge logic
- Suitable for single-user, single-device scenarios
- Conflicts rare due to API design

**Cache Invalidation:**

- **Explicit fetch:** Repository `fetchPURLs()` method triggers network call. It returns without fetching when the user is signed out or no address is selected
- **Create:** The network service fetches the collection again and emits it through the stream
- **Delete:** The repository deletes the item from the cache directly, after the server confirmed the deletion
- **No TTL:** Data remains valid until explicitly refreshed

**Consequences:**

### Positive

- **Reactive UI:** SwiftData observation keeps views updated automatically
- **Offline viewing:** Local cache available without network
- **Clean coordination:** Streaming pattern reduces manual orchestration
- **Type safety:** @Model types provide compile-time safety
- **Performance:** Views read from local SwiftData, not waiting for network

### Negative

- **Memory:** Stream tasks run continuously during repository lifetime
- **Complexity:** Async stream coordination requires understanding async patterns
- **Limited offline:** Can't create/modify data offline (server is source of truth)

### Neutral

- **Conflict resolution:** Simple strategy works for current use case
- **Cache size:** No automatic cleanup, relies on periodic full refreshes

**When to Fetch:**

1. **Initial load:** The list view's `.task` fetches when the list appears. `StatusListView` has none and relies on the repository's own fetches
2. **On a timer:** The Statuslog timeline every 30 seconds, account data every hour
3. **User-initiated:** The Refresh command (⌘R) calls the focused feature's `FeatureRefreshAction`
4. **After mutations:** Create operations fetch again, delete operations update the cache directly

**Related Decisions:**

- [ADR-006: Swift Data over Core Data](ADR-006-swift-data-over-core-data.md) - SwiftData as cache layer
- [ADR-011: Actor Isolation for Repository and Service Concurrency](ADR-011-actor-isolation-for-repository-concurrency.md) - Stream task management in actors
- [ADR-012: DTO-Based Data Flow](ADR-012-dto-based-data-flow.md) - DTOs flow through streams to persistence

**Notes:**

Writing every fetch into SwiftData and reading only from SwiftData keeps the UI reactive with little coordination. Where the streaming style is used, it requires understanding async streams, and in return a mutation in the network service reaches the cache without the repository calling persistence after each call.
