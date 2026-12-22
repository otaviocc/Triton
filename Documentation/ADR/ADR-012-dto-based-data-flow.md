# ADR-012: DTO-Based Data Flow

**Status:** Accepted

**Date:** 2025-01-11

**Context:**

When designing data flow through the application layers, I needed to decide how data should be represented and transformed as it moves from the network to the UI. Key considerations included:

1. **API coupling:** Keep API response formats separate from domain models
2. **Type safety:** Ensure compile-time safety at layer boundaries
3. **Mapping responsibility:** Clear ownership of data transformation
4. **Flexibility:** Enable API changes without affecting domain logic
5. **Testability:** Easy to create test fixtures at each layer

**Decision:**

I adopted a DTO (Data Transfer Object) based approach where data flows through distinct representations at each layer:

```
Network API
    ↓
DTOs (OMGAPI package) ← Decodable, API-shaped structures
    ↓
NetworkService ← Maps DTOs to its own response models
    ↓
Repository ← Maps response models to Storable values
    ↓
PersistenceService ← Creates SwiftData @Model objects from Storable values
    ↓
Views ← Read @Model objects with @Query
```

**Layer Responsibilities:**

1. **OMGAPI Package (DTOs)**
   - Contains all request and response models for the omg.lol API. The GitHubAPI package holds the GitHub ones (`LatestReleaseResponse`) under the same rules
   - Matches API structure exactly (Codable)
   - Marked `Sendable` for concurrency safety
   - Public. The response DTOs are used only by NetworkService targets

2. **NetworkService Layer**
   - Fetches data from API and decodes responses into DTOs
   - Maps each DTO to a response model the target defines itself, such as `PURLResponse`
   - Keeps OMGAPI types out of the layers above, so the repository does not depend on the API shape

3. **Repository Layer**
   - Maps response models to `Storable…` value types, adding what the response lacks: the address the data belongs to. That address is the one the fetch was for, never the session's address when the data arrives. In the stream features the network service yields it with the response models (`FetchedPURLs`, `FetchedPastes`, `FetchedWebpage`, `FetchedNowPage`, `FetchedWordwrapEntries`, and the received, sent and settings cases of `FetchedCharmsContent`; its catalogue and artwork cases belong to no address). In the direct-style features the repository keeps the address it fetched for and stores under it
   - UpdateCheck stores nothing: `UpdateCheckRepository` maps the `ReleaseResponse` to an `AvailableUpdate` and returns it to the view model ([ADR-021](ADR-021-launch-time-update-check-against-github-releases.md))
   - Coordinates between the network stream and local storage. The direct-style features of [ADR-013](ADR-013-repository-caching-and-streaming-patterns.md) (Pics, Weblog, Statuslog, AccountUpdate) are the exception: their network service returns the response models and the repository maps and stores them itself. In Weblog, for example, `WeblogNetworkService.fetchWeblogEntries(for:)` returns `[EntryResponse]` and `WeblogRepository.fetchEntries()` stores them

4. **PersistenceService Layer**
   - Defines the `Storable…` structs and the `@Model` types
   - Creates the `@Model` objects and saves them. No other layer creates one, apart from preview fixtures

**Example Flow:**

```swift
// 1. DTO in OMGAPI package
public struct PURLsResponse: Decodable, Sendable {
    public let request: RequestResponse
    public let response: Response
}

public extension PURLsResponse {
    struct Response: Decodable, Sendable {
        public let message: String
        public let purls: [PURLResponse]
    }
}

public extension PURLsResponse.Response {
    struct PURLResponse: Decodable, Sendable {
        public let name: String
        public let url: URL
        public let counter: Int?
    }
}

// 2. NetworkService maps the DTO to its own response model
public struct PURLResponse: Identifiable, Equatable, Sendable {
    public let name: String
    public let url: URL

    public var id: String {
        name
    }
}

// The stream pairs the response models with the address they were fetched for
public struct FetchedPURLs: Equatable, Sendable {
    public let address: String
    public let purls: [PURLResponse]
}

actor PURLsNetworkService: PURLsNetworkServiceProtocol {
    func fetchPURLs(for address: String) async throws {
        let request = PURLsRequestFactory.makeAllPURLsRequest(address: address)
        let response = try await networkClient.run(request)
        let purls = response.value.response.purls.map(PURLResponse.init)

        // Emit response models through the stream
        purlsStreamContinuation.yield(FetchedPURLs(address: address, purls: purls))
    }
}

// 3. Repository maps to a Storable value
extension StorablePURL {
    init(
        address: String,
        purlResponse: PURLResponse
    ) {
        self.init(
            name: purlResponse.name,
            url: purlResponse.url,
            address: address
        )
    }
}

// 4. PersistenceService creates the SwiftData model
@MainActor
private func storePURL(
    purl: StorablePURL
) throws {
    let model = PURL.makePURL(storablePURL: purl)
    container.mainContext.insert(model)
    try container.mainContext.save()
}

@Model
public final class PURL {
    public private(set) var name: String
    public private(set) var url: URL
    public private(set) var hostname: String
    public private(set) var address: String
}
```

**Mapping Patterns:**

- **DTO → response model:** A private initializer in the NetworkService target
- **Response model → Storable value:** An initializer in the Repository target
- **Storable value → @Model:** A factory method in the PersistenceService target
- **@Model → Views:** SwiftData queries provide models directly to views. Values a view derives from a model, such as a permanent URL, are extensions on the model in the feature target
- **No direct DTO to View:** Views never see DTOs

**Consequences:**

### Positive

- **Decoupling:** API changes don't ripple through all layers
- **Type safety:** Each layer has appropriate types for its purpose
- **Clear boundaries:** Transformation happens at well-defined points
- **Testability:** Easy to create fixtures at each layer
- **Sendable safety:** DTOs are Sendable, enabling actor isolation
- **Flexibility:** Can change domain models without affecting API contract

### Negative

- **Mapping boilerplate:** Three small mappings per entity
- **Multiple representations:** Same data exists in different forms
- **Memory overhead:** Temporary DTO objects during transformation

### Neutral

- **Mapping complexity:** Simple for straightforward cases, more complex for nested structures
- **Performance impact:** Mapping cost is generally negligible for typical data sizes

**Why Not Direct API Models:**

Alternatives considered:
- **Use DTOs everywhere:** Couples domain logic to API structure
- **Use domain models for network:** Forces Codable on domain types
- **Manual JSON parsing:** Error-prone and verbose

**Related Decisions:**

- [ADR-002: Layered Architecture and Dependency Direction](ADR-002-layered-architecture-and-dependency-direction.md) - DTOs flow through layers
- [ADR-006: Swift Data over Core Data](ADR-006-swift-data-over-core-data.md) - @Model types are mapping targets
- [ADR-007: MicroClient for HTTP Communication](ADR-007-microclient-for-http-communication.md) - NetworkRequest uses DTOs for response types
- [ADR-021: Launch-Time Update Check Against GitHub Releases](ADR-021-launch-time-update-check-against-github-releases.md) - A repository that returns its mapped result instead of storing it

**Notes:**

The DTO-based approach provides clean separation between API contracts and domain models. While it requires mapping code, the benefits of decoupling and type safety outweigh the boilerplate cost. The OMGAPI package serves as the single source of truth for omg.lol API data structures, and GitHubAPI for GitHub's, and only the NetworkService targets use their response types.
