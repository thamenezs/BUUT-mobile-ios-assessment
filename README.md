
<img src="required/LocationsApp/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="Locations app icon" width="120" />

# Locations

An iOS app that lists places from a remote JSON, keeps working offline, and highlights the place nearest to you.\
UIKit + VIPER, async/await, an on-disk cache, and Core Location.

---

## Contents

- [Quick start](#quick-start)
- [Requirements and versions](#requirements-and-versions)
- [Features](#features)
- [Architecture](#architecture)
- [Technical decisions](#technical-decisions)
- [Manual test tutorials](#manual-test-tutorials)
- [Automated tests](#automated-tests)
- [Known limitations and next steps](#known-limitations-and-next-steps)
- [Improved version (`improved/`)](#improved-version-improved)

---

## Quick start

The repository holds two Xcode projects with the same business rules:

| Folder | What it is |
| --- | --- |
| `required/` | The take-home as requested: UIKit + VIPER, Swift 5 language mode, XCTest. Most of this README describes it. |
| `improved/` | The same app rebuilt with SwiftUI + MVVM, Swift 6 language mode, and Swift Testing. See [Improved version](#improved-version-improved). |

Run every command below from the repository root.

```bash
open required/LocationsApp.xcodeproj
```

1. Pick the **LocationsApp** scheme and an iPhone simulator (for example, iPhone 17 Pro).
2. Press **⌘R** to run the app. Press **⌘U** to run the unit tests.

From the command line:

```bash
xcodebuild -project required/LocationsApp.xcodeproj -scheme LocationsApp -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

The `.xcodeproj` is committed, so you don't need XcodeGen. If you change `project.yml`, regenerate the project:

```bash
cd required && xcodegen generate
```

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

## Features

- **Location list** loaded from `locations.json`. A place without a `name` shows up as *Unnamed location*.
- **Offline support.** The last successful response is saved to disk and served when the network fails.
- **Pull to refresh.**
- **Nearest place.** With location permission, the closest place moves to the top of the list and gets a **Near you** badge.
- **Loading, empty, and error states** written in plain language, with a **Try again** button.
- **BUUT-inspired look.** Rounded cards and fonts, a vivid purple, pink, yellow, and cyan palette, plus a custom icon and launch screen.
- **Accessibility.** Supports Dynamic Type, dark mode, and VoiceOver, which reads each row as a single element.

## Architecture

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
- **Trade-off:** The compiler doesn't prove data-race safety. The risk is low because UI-facing types (Presenter, Interactor, location provider) are already isolated to `@MainActor`. Moving to Swift 6 mode is the first item in [next steps](#known-limitations-and-next-steps).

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

## Manual test tutorials

The tutorials assume a booted iPhone simulator. Commands use `booted`, so they target whichever simulator is running.

> **Tip:** Every list load waits 2 seconds on purpose so you can see the spinner. See [the loading delay decision](#deliberate-2-second-loading-delay).

Reference coordinates from the payload:

| Place | Latitude, longitude |
| --- | --- |
| Amsterdam | 52.3547, 4.8339 |
| Mumbai | 19.0824, 72.8111 |
| Copenhagen | 55.6713, 12.5238 |
| *Unnamed* (Madrid) | 40.4381, -3.7496 |

### 1. Online, first launch

**Goal:** Check the happy path and the loading state.

1. Run the **LocationsApp** scheme with the Mac online.
2. If you're asked for location access, tap **Don't Allow** for now. [Tutorial 5](#5-location-allowed) covers the allowed case.

**Expected:** A purple spinner shows for about 2 seconds. Then all four places appear as rounded cards under a purple **Locations** title: Amsterdam, Mumbai, Copenhagen, and *Unnamed location*. The response is now cached on disk.

### 2. Pull to refresh

**Goal:** Check that the list reloads from scratch.

1. Drag the list down and let go.

**Expected:** A purple refresh spinner appears and the full list reloads. A refresh in the middle of a load cancels the old load, so you never see duplicate or mixed rows.

### 3. Offline with cache

**Goal:** Check that the app works without a network after a successful load.

1. Run tutorial 1 at least once so the cache exists.
2. Switch the scheme to **LocationsApp Offline** (**Product ▸ Scheme ▸ LocationsApp Offline**) and press **⌘R**.

**Expected:** The same full list appears from `locations-cache.json`, with pull to refresh still working. No error appears.

> Other ways to go offline: airplane mode on a real device, or **Network Link Conditioner ▸ 100% Loss** on the Mac (Xcode ▸ Open Developer Tool ▸ More Developer Tools… ▸ Additional Tools).

### 4. Offline without cache

**Goal:** Check the error state and the recovery path.

1. Remove the app and its cache:

   ```bash
   xcrun simctl uninstall booted com.locations.LocationsApp
   ```
2. Run the **LocationsApp Offline** scheme.

**Expected:** After the spinner, the screen shows *"Couldn't load locations. Check your connection and try again."* and a purple **Try again** button.

3. Switch back to the **LocationsApp** scheme and run it, or tap **Try again** once the network is back. With the Offline scheme the retry fails again, because the launch argument stays set.

**Expected:** The list loads and the cache is written.

### 5. Location allowed

**Goal:** Check that the nearest place moves to the top with a **Near you** badge.

1. Set a position near Copenhagen. Copenhagen is third in the list, so the re-order is easy to see.

   ```bash
   xcrun simctl location booted set 55.68,12.57
   ```

   You can also use **Simulator ▸ Features ▸ Location ▸ Custom Location…**.
2. Grant permission ahead of time, or tap **Allow While Using App** when the prompt appears:

   ```bash
   xcrun simctl privacy booted grant location com.locations.LocationsApp
   ```
3. Run the **LocationsApp** scheme.

**Expected:** The list first shows all four places. Shortly after, **Copenhagen** moves to the top with a **Near you** badge, a location-arrow icon, a colored border, and a stronger shadow. The other three places stay visible beneath it.

### 6. Change location

**Goal:** Check that the nearest place updates after a refresh.

1. With the app open, move the device to Mumbai:

   ```bash
   xcrun simctl location booted set 19.07,72.87
   ```
2. Pull to refresh.

**Expected:** **Mumbai** is now at the top with the **Near you** badge. Try `40.42,-3.70` (Madrid) to see **Unnamed location** take the badge. All four places remain visible.

### 7. Location denied

**Goal:** Check that denying permission doesn't break anything or show an error.

1. Revoke access:

   ```bash
   xcrun simctl privacy booted revoke location com.locations.LocationsApp
   ```

   You can also tap **Don't Allow** on the prompt, or go to **Settings ▸ Privacy & Security ▸ Location Services ▸ Locations ▸ Never**.
2. Run the app, or pull to refresh.

**Expected:** The plain list shows in its original order (Amsterdam, Mumbai, …) with no badge, no alert, and no error state.

### 8. First permission prompt (not determined)

**Goal:** Check the first-run permission flow.

1. Reset the permission:

   ```bash
   xcrun simctl privacy booted reset location com.locations.LocationsApp
   ```
2. Run the app.

**Expected:** The list appears first. Then the system prompt shows: *"Locations uses your position to highlight the closest place in the list."*

- **Allow** re-orders the list as in tutorial 5.
- **Don't Allow** leaves it as in tutorial 7.
- You can leave the prompt open as long as you like: the 5-second timeout starts only after permission is granted, so the badge still appears after **Allow**.

### 9. Location unavailable or timeout

**Goal:** Check that a missing GPS fix doesn't block or break the list.

1. Grant permission (see tutorial 5), then clear the simulated position:

   ```bash
   xcrun simctl location booted clear
   ```

   You can also use **Simulator ▸ Features ▸ Location ▸ None**.
2. Run the app, or pull to refresh.

**Expected:** The list shows in its original order. About 5 seconds later the location request gives up quietly, and no badge or error appears.

### 10. Offline and location together

**Goal:** Check that the cache and the nearest-place logic work together.

1. Make sure the cache exists (tutorial 1) and location is allowed and set (tutorial 5).
2. Run the **LocationsApp Offline** scheme.

**Expected:** The cached list loads and the nearest place still moves to the top with the badge. All four places stay visible. Distance is computed on the device, so no network is needed.

### 11. Dark mode, Dynamic Type, and VoiceOver

**Goal:** Check how the app adapts and its accessibility.

- **Dark mode:** press **⇧⌘A** in the Simulator, or run `xcrun simctl ui booted appearance dark`. Cards, background, and the lighter purple adapt.
- **Dynamic Type:** open **Xcode ▸ Open Developer Tool ▸ Accessibility Inspector**, or set **Settings ▸ Accessibility ▸ Display & Text Size ▸ Larger Text** to a large size. Text scales and cards grow.
- **VoiceOver:** turn it on with **Settings ▸ Accessibility ▸ VoiceOver**, or use Accessibility Inspector. Each card is read as one element, for example *"Copenhagen, Near you, 55.67, 12.52"*.

### Reset everything

```bash
xcrun simctl uninstall booted com.locations.LocationsApp
xcrun simctl privacy booted reset location com.locations.LocationsApp
xcrun simctl location booted clear
```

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

The View is not unit tested. It only renders what the Presenter hands it, and the [manual tutorials](#manual-test-tutorials) cover it.

## Known limitations and next steps

- **Cache-first rendering.** Show the cached list immediately and refresh from the network in the background.
- **Swift 6 language mode.** Turn on complete strict concurrency and mark the remaining types `Sendable`.
- **Swift Testing.** Port one suite, such as decoding or the Interactor, to `@Test`/`#expect` to show a migration path next to XCTest.
- **Server-side pagination.** When the backend exposes a cursor or page API, add it in `LocationRepository`. The View stays a simple full-list renderer.
- **Cache expiry.** Add a timestamp and a maximum age, and show a "last updated" hint when serving cached data.
- **Distance in the UI.** Show "2.3 km away" on each card, not only a badge on the nearest one.
- **UI tests.** Add a small XCUITest smoke test using the `-forceOffline` argument and a simulated location.
- **Remove the demo loading delay** before a real release.

## Improved version (`improved/`)

The same app with the same business rules, rebuilt the way a new project would be written today. It is a separate, self-contained Xcode project; `required/` is unchanged.

```bash
open improved/LocationsImproved.xcodeproj
```

```bash
xcodebuild -project improved/LocationsImproved.xcodeproj -scheme LocationsImproved -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

Schemes: **LocationsImproved** (normal) and **LocationsImproved Offline** (passes `-forceOffline`). Every [manual test tutorial](#manual-test-tutorials) works the same way. Use the bundle ID `com.locations.LocationsImproved` in the `simctl` commands.

### What changes

| | `required/` | `improved/` |
| --- | --- | --- |
| UI | UIKit `UITableView` + one SwiftUI row | SwiftUI only (`List`, `.refreshable`, `ContentUnavailableView`) |
| Architecture | VIPER | MVVM with a light Clean Architecture split (Domain / Data / Presentation) |
| Swift | Swift 5 language mode | Swift 6 language mode, complete strict concurrency, zero warnings |
| State | Presenter pushes calls to a View protocol | `@Observable` ViewModel exposes one `state` enum |
| Tests | XCTest, 32 tests | Swift Testing (`@Test`, `#expect`, parameterized), 16 tests |
| Distance | `CLLocation.distance(from:)` in the Interactor | Pure haversine function in the Domain (no CoreLocation import) |
| `-forceOffline` | Compiled into every build | Compiled only in `#if DEBUG` |
| Loading delay | 2 s demo delay | None |

### Structure

```
improved/
├── project.yml                     XcodeGen spec (generated .xcodeproj is committed)
├── LocationsImproved/
│   ├── App/                        @main app + AppDependencies (composition root)
│   ├── Domain/                     Location, Coordinate, LocationRepository, UserLocationProvider, NearestLocationSorter
│   ├── Data/                       URLSessionHTTPClient, FileLocationCache, DTOs, DefaultLocationRepository, CoreLocationUserLocationProvider
│   ├── Presentation/LocationsList/ LocationsListViewModel, LocationsListState, LocationRowModel, views
│   └── Resources/                  Same icon and brand colors as required/
└── LocationsImprovedTests/         Swift Testing suites + Doubles/ (stubs, spy, fixtures)
```

### Design decisions

- **Dependency inversion.** The ViewModel depends only on two Domain protocols, `LocationRepository` and `UserLocationProvider`. The Data layer implements them, and `AppDependencies` is the only place that wires concrete types. That is why every ViewModel test runs with plain stubs and no network, disk, or GPS.
- **SOLID without ceremony.** Each type has one job: the client talks HTTP, the cache reads and writes a file, the repository owns the offline policy, the sorter owns the nearest-first rule, and the ViewModel owns screen state. There are no use-case classes, coordinators, or DI container; a single screen doesn't need them.
- **Swift 6 concurrency.** Protocols and value types are `Sendable`. The ViewModel and the location provider are `@MainActor`. The Core Location delegate methods are `nonisolated` and hop back with `MainActor.assumeIsolated`, which is safe because the manager is created on the main actor. A cancelled request surfaces as `CancellationError` from the client, so the ViewModel never shows an error for it.
- **Pull to refresh ends when the list is ready.** The nearest-place reorder runs in its own task (`nearestTask`), so the refresh spinner doesn't wait for GPS.
- **Shared location request.** If two loads ask for the position at the same time, both wait on the same Core Location request instead of the second one getting `nil`.

### Same business rules

Network first with a disk cache fallback (no fallback on a decoding error), a 10 s request timeout, the list shown before location, When-In-Use permission with kilometer accuracy and a 5 s timeout that starts only after permission, nearest place first with a **Near you** badge, the *Unnamed location* fallback, coordinates with 2 decimals, the same icon colors, and the same empty and error copy.

### Known differences

- The large navigation title uses the system color, not brand purple: SwiftUI has no API to color it without going through UIKit appearance proxies.
