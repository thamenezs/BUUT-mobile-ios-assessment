# Architecture

Versions, architecture, technical decisions, and automated tests for the Locations app (the `required/` project; the `improved/` project is described in the [README](README.md#improved-version-improved)). To run the app and test it by hand, start with the [README](README.md).

## Contents

- [Requirements and versions](#requirements-and-versions)
- [Architecture overview](#architecture-overview)
- [Technical decisions](#technical-decisions)
- [Automated tests](#automated-tests)

---

## Requirements and versions

| Item | Value |
| --- | --- |
| Xcode | 26.3 (17C529) |
| Swift compiler | 6.2 |
| Swift language mode | 5 (`SWIFT_VERSION = 5.0`) |
| Minimum iOS | 17.0 |
| Devices | iPhone only (`TARGETED_DEVICE_FAMILY = 1`), portrait |
| Third-party dependencies | None |
| Project generator | XcodeGen (`project.yml`), optional |
| Bundle ID | `com.locations.LocationsApp` |

## Architecture overview

The app has one screen. VIPER splits it into five layers. The infrastructure each layer needs is behind a protocol in `Core/`.

```
required/LocationsApp/
├── App/                      AppDelegate, SceneDelegate (builds the root via the Router)
├── Core/
│   ├── Network/              HTTPClient protocol, URLSessionHTTPClient, Endpoint, APIError
│   ├── Cache/                LocationCacheStore protocol, FileLocationCacheStore
│   └── Location/             UserLocationProviding protocol, CoreLocationUserLocationProvider
├── Features/LocationsList/
│   ├── Entity/               Location, LocationsResponse (Codable)
│   ├── Repository/           LocationRepository protocol, DefaultLocationRepository (network + cache policy)
│   ├── Interactor/           Full-list load and nearest-place logic
│   ├── Presenter/            View models, view/presenter/interactor contracts, state orchestration
│   ├── View/                 LocationsListViewController (UIKit), LocationRow (SwiftUI)
│   └── Router/               Assembles the module and its dependencies
└── Resources/                Assets (icon, brand colors), LaunchScreen.storyboard
```

```mermaid
flowchart LR
    V[View<br/>LocationsListViewController] -- user events --> P[Presenter]
    P -- view models --> V
    P --> I[Interactor<br/>list + nearest]
    P --> UL[UserLocationProviding<br/>Core Location]
    I --> R[LocationRepository]
    R --> H[HTTPClient<br/>URLSession]
    R --> C[LocationCacheStore<br/>JSON file]
    RT[Router] -. builds .-> V & P & I & R
```

**Loading the list**

1. `viewDidLoad` tells the Presenter to show the loading state.
2. The Interactor asks the Repository for data. The Repository tries the network first.
   - If the request succeeds, it saves the cache and returns the data.
   - If the request fails, it returns the cache.
   - If there is no cache either, it throws.
3. The Interactor returns the full list. The View shows every place.
4. The Presenter then asks for the user's position. If a coordinate arrives, the Interactor moves the nearest place to the top and returns the full reordered list. The Presenter re-renders with the **Near you** badge.

## Technical decisions

Each decision lists why it was made, the alternative considered, and the trade-off.

### Versions and toolchain

#### iOS 17 as the minimum version

- **Why:** The app relies on modern APIs: `UIHostingConfiguration` (SwiftUI inside a `UITableViewCell`), `Duration` with `Task.sleep(for:)`, `UIButton.Configuration`, and `CLLocationManager.authorizationStatus` as an instance property with `locationManagerDidChangeAuthorization`. iOS 17 also still covers almost all active iPhones.
- **Alternative:** iOS 15 or 16, which reaches more older devices.
- **Trade-off:** Devices stuck on iOS 16 or older can't install the app. In exchange, there are no `#available` branches and no fallback code paths.

#### Swift 5 language mode on the Swift 6 compiler

- **Why:** The project builds with Swift 6.2 in Swift 5 language mode. The code still uses `@MainActor`, async/await, `Task` cancellation, and `CheckedContinuation`. The project doesn't adopt Swift 6's full data-race checking, which would require auditing every type for `Sendable` under a time box.
- **Alternative:** Swift 6 language mode with complete strict concurrency.
- **Trade-off:** The compiler doesn't prove data-race safety. The risk is low because UI-facing types (Presenter, Interactor, location provider) are already isolated to `@MainActor`. Moving to Swift 6 mode is the first item in [next steps](README.md#known-limitations-and-next-steps).

#### Xcode 26

- **Why:** It's the current stable toolchain. It ships the iOS 26 SDK and the simulators used to check the app.
- **Alternative:** Pin an older Xcode for wider compatibility.
- **Trade-off:** You need Xcode 26 to open the project with its current settings (`LastUpgradeCheck = 2630`).

#### iPhone only, portrait only

- **Why:** The app is a single list screen built for phones. Locking the layout keeps the scope small and the UI predictable.
- **Alternative:** Universal app with iPad and landscape layouts.
- **Trade-off:** It doesn't run natively on iPad. Supporting it later only means updating the device family and testing the layouts.

#### No third-party dependencies

- **Why:** Foundation, UIKit, SwiftUI, Core Location, and XCTest cover everything here. Without dependencies there is no package resolution step, no supply-chain risk, and faster clean builds.
- **Alternative:** Alamofire for networking, or a mocking library for tests.
- **Trade-off:** A little more hand-written code, such as test stubs and spies.

#### XcodeGen, with the generated project committed

- **Why:** `project.yml` is the readable source of truth for targets, settings, and schemes. The generated `.xcodeproj` is committed so a reviewer can open it without installing anything.
- **Alternative:** Hand-maintained `.xcodeproj` only, or a generated project kept out of git.
- **Trade-off:** You must run `xcodegen generate` in `required/` after editing `project.yml` and commit both files.

### UI

#### UIKit as the base, with one SwiftUI component

- **Why:** The screen is a `UITableView` (`.insetGrouped`) driven by UIKit. That shows control over the lifecycle, data source, and refresh control. Each row is a small SwiftUI view (`LocationRow`) hosted with `UIHostingConfiguration`, which shows the UIKit ↔ SwiftUI bridge without moving logic into SwiftUI.
- **Alternative:** A pure SwiftUI `List`, or fully custom UIKit cells.
- **Trade-off:** It mixes two UI frameworks. To contain that, SwiftUI is limited to one presentational view that holds no state.

#### Accessibility

- **Why:** Each row is one VoiceOver element with a combined label ("Amsterdam, Near you, 52.35, 4.83"), and decorative icons are hidden. Text uses Dynamic Type styles, and colors come from semantic or asset-catalog values that adapt to dark mode.
- **Alternative:** Rely on the default accessibility behavior.
- **Trade-off:** Labels have to be kept in sync with the visible content.

### Architecture and code

#### VIPER

- **Why:** Clear contracts between View, Interactor, Presenter, Entity, and Router make every layer testable with fakes. The View only renders. The Presenter owns screen state. The Interactor owns business rules (full list, nearest place). The Router owns assembly.
- **Alternative:** MVVM with async/await, or MVC.
- **Trade-off:** More files and boilerplate for a single screen, in exchange for strict boundaries and tests that don't touch the UI.

#### Protocol-based dependency injection

- **Why:** `HTTPClient`, `LocationCacheStore`, `LocationRepository`, `UserLocationProviding`, and the VIPER contracts are protocols, injected through initializers by `LocationsListRouter`. Nothing above the Repository knows `URLSession`, `FileManager`, or `CLLocationManager` exist.
- **Alternative:** Call `URLSession.shared` or `CLLocationManager` straight from the Interactor or Presenter.
- **Trade-off:** More types. The gain is tests with no network, disk, or GPS, and implementations that can be swapped without touching the UI.

#### async/await with explicit cancellation

- **Why:** All loading uses structured concurrency. The Presenter keeps a handle to `loadTask`. It cancels that task on refresh and in `viewDidDisappear`. `CancellationError` and `URLError.cancelled` pass through every layer untouched. `URLSession` reports a cancelled request as `URLError.cancelled`, so the Presenter also checks `Task.isCancelled` before showing an error, and a cancelled request never shows the error screen.
- **Alternative:** Completion handlers or Combine.
- **Trade-off:** Cancellation must be checked after every `await`. The Presenter ignores cancelled work instead of mapping it to an error state.

#### Typed network errors

- **Why:** `APIError` has three cases: `transport` (no connection or forced offline), `invalidResponse` (non-2xx), and `decoding`. The Repository can then decide what may fall back to the cache.
- **Alternative:** Pass the raw `Error` through.
- **Trade-off:** Mapping code in `URLSessionHTTPClient`.

#### 10-second request timeout

- **Why:** `URLSession.shared` waits up to 60 s for a stalled request. On a poor network (a lossy connection or captive Wi-Fi) the user would stare at the spinner for a minute while a valid cache sat on disk. `URLSessionHTTPClient.defaultSession` sets `timeoutIntervalForRequest = 10` and `waitsForConnectivity = false`, so a stalled request fails as `transport` and the Repository serves the cache.
- **Alternative:** Keep the 60 s default, or show the cache first and refresh in the background.
- **Trade-off:** A very slow but working connection that needs more than 10 s fails over to the cache (or the error state on first run). Showing the cache first is listed under next steps.

#### On-disk cache and offline policy

- **Why:** The endpoint is a small static file, so the last successful payload is stored as JSON in the Caches directory (`locations-cache.json`) by `FileLocationCacheStore`. The policy lives in `DefaultLocationRepository`:
  1. Try the network.
  2. On success, decode, save the cache, and return the data.
  3. On a network or HTTP failure, return the cache if one exists, or throw otherwise.
  4. On a **decoding** failure, throw without falling back. A broken payload is a bug to surface, not hide.
- **Alternative:** `URLCache`, Core Data, or SwiftData.
- **Trade-off:** There is no expiry or size management, which is fine for four items. `URLCache` would depend on HTTP cache headers that GitHub raw doesn't control well, and a database would be overkill.

#### Why there is no client-side pagination

- **Why:** The endpoint does not page. The payload has four places, which fit on a phone screen. An earlier client-side `pageSize = 2` slice existed only to show the technique. On current tall simulators the second page loaded as soon as the list appeared, so the demo of scrolling for the next page never happened. An iPhone SE simulator was not available in this Xcode install to demonstrate that scroll. The fake pages also hid items after the nearby re-order and raced with GPS enrichment, which produced duplicate cells and a refresh that stuck at two cities. The list now comes back whole from the repository; nearby only reorders it.
- **Alternative:** Keep artificial slices for a paging demo, or block rendering until GPS finishes.
- **Trade-off:** There is no end-of-list prefetch to show. When the backend gains a cursor API, real pagination belongs in `LocationRepository`, without rewriting the View.

#### Deliberate 2-second loading delay

- **Why:** The real request takes milliseconds, so the loading state would never be visible. The Router injects `loadingDelay: .seconds(2)` so the reviewer can see it. Tests inject `.zero`.
- **Alternative:** No delay.
- **Trade-off:** The app is slower on purpose. To remove the delay, change one argument in `LocationsListRouter`.

#### Location as optional enrichment

- **Why:** The list never waits for GPS. It renders first, and then `CoreLocationUserLocationProvider` makes one `requestLocation()` call. The request uses When-In-Use permission and kilometer accuracy, which is enough to compare cities, faster, and better for the battery. A 5-second timeout on the GPS fix and a `nil` result on denied, restricted, or error mean the list stays as it was. The timeout starts only once permission is granted, never while the system prompt is on screen, so a user who takes a while to answer still gets the badge. The Interactor picks the nearest place with `CLLocation.distance(from:)`.
- **Alternative:** Block the first render until a location arrives, or ask for Always permission.
- **Trade-off:** The list can re-order once a second or two after it appears. Denying permission never shows an error, because the feature is a bonus.

#### `-forceOffline` launch argument

- **Why:** To test offline behavior in the Simulator without changing the Mac's network, `URLSessionHTTPClient` checks for the `-forceOffline` launch argument and fails with `APIError.transport` before touching the network. The shared **LocationsApp Offline** scheme passes that argument.
- **Alternative:** Turn off Wi-Fi on the Mac, use Network Link Conditioner, or add a separate build configuration.
- **Trade-off:** The check ships in the binary. It's a single argument lookup that the closure parameter can disable, and tests inject the closure directly.

#### XCTest with hand-written fakes

- **Why:** XCTest is still the standard in most iOS codebases. Fakes such as `HTTPClientStub`, `CacheStoreSpy`, `URLProtocolStub`, `ViewSpy`, and `UserLocationStub` are small, readable, and need no dependencies.
- **Alternative:** Swift Testing, or a mocking framework.
- **Trade-off:** There is more test boilerplate. Swift Testing is listed under next steps.

## Automated tests

The suite has **32 unit tests** in `LocationsAppTests`, all with XCTest. No test hits the real network, disk location, or GPS.

Run them:

- **Xcode:** press **⌘U** with the **LocationsApp** scheme.
- **All tests from the terminal:**

  ```bash
  xcodebuild -project required/LocationsApp.xcodeproj -scheme LocationsApp -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
  ```
- **One test class:**

  ```bash
  xcodebuild -project required/LocationsApp.xcodeproj -scheme LocationsApp -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test -only-testing:LocationsAppTests/LocationsListPresenterTests
  ```

| File | Layer | What it covers |
| --- | --- | --- |
| `LocationDecodingTests` | Entity | Decoding the real payload; `lat`/`long` mapping; a missing `name` becomes `nil` |
| `FileLocationCacheStoreTests` | Cache | Load with no file returns `nil`; save then load round-trips; save overwrites; an item without a name survives the cache |
| `URLSessionHTTPClientTests` | Network | 200 returns data; non-2xx throws `invalidResponse`; transport failure throws `transport`; `-forceOffline` throws `transport`; a timeout throws `transport`; the default session uses a 10 s request timeout (uses `URLProtocolStub`) |
| `DefaultLocationRepositoryTests` | Repository | Success returns data and saves the cache; network failure falls back to the cache; failure with no cache throws; invalid JSON throws `decoding` with or without a cache |
| `LocationsListInteractorTests` | Interactor | Full list load; repository errors propagate; nearest place; nearest before load is `nil`; prioritizing moves the nearest to the front and returns the full list |
| `LocationsListPresenterTests` | Presenter | Success shows mapped items; empty state; error state; fallback title for a missing name; marks and moves the nearest place; no coordinate leaves the badge off; nearby enrichment keeps all four cities visible; a cancelled request never shows the error state |
| `LocationsListRouterTests` | Router | `build()` returns a navigation controller with the list as its root |

Test doubles (in `PresenterInteractorTestHelpers.swift`, `DefaultLocationRepositoryTests.swift`, and `URLSessionHTTPClientTests.swift`):

| Double | Replaces | Used for |
| --- | --- | --- |
| `HTTPClientStub` | `HTTPClient` | Repository success and failure paths |
| `CacheStoreSpy` | `LocationCacheStore` | Checking cache reads and writes |
| `URLProtocolStub` | `URLSession` transport | HTTP status and transport failures without a network |
| `LocationRepositoryStub` | `LocationRepository` | Interactor tests |
| `InteractorStub` | Interactor | Presenter tests |
| `UserLocationStub` | `UserLocationProviding` | Nearest-place tests |
| `ViewSpy` | `LocationsListViewProtocol` | Checking the exact sequence of view calls |

The View is not unit tested. It only renders what the Presenter hands it, and the [manual tutorials](README.md#manual-test-tutorials) cover it.
