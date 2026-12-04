
<img src="LocationsApp/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="Locations app icon" width="120" />

# Locations

An iOS app that lists places from a remote JSON, keeps working offline, and highlights the place nearest to you.\
UIKit + VIPER, async/await, an on-disk cache, client-side pagination, and Core Location.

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

---

## Quick start

```bash
open LocationsApp.xcodeproj
```

1. Pick the **LocationsApp** scheme and an iPhone simulator (for example, iPhone 17 Pro).
2. Press **⌘R** to run the app. Press **⌘U** to run the unit tests.

From the command line:

```bash
xcodebuild -project LocationsApp.xcodeproj -scheme LocationsApp -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

The `.xcodeproj` is committed, so you don't need XcodeGen. If you change `project.yml`, regenerate the project:

```bash
xcodegen generate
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
- **Client-side pagination.** The app shows two items per page and loads the next page when the last row appears.
- **Pull to refresh.**
- **Nearest place.** With location permission, the closest place moves to the top of the list and gets a **Near you** badge.
- **Loading, empty, and error states** written in plain language, with a **Try again** button.
- **BUUT-inspired look.** Rounded cards and fonts, a vivid purple, pink, yellow, and cyan palette, plus a custom icon and launch screen.
- **Accessibility.** Supports Dynamic Type, dark mode, and VoiceOver, which reads each row as a single element.

## Architecture

The app has one screen. VIPER splits it into five layers. The infrastructure each layer needs is behind a protocol in `Core/`.

```
LocationsApp/
├── App/                      AppDelegate, SceneDelegate (builds the root via the Router)
├── Core/
│   ├── Network/              HTTPClient protocol, URLSessionHTTPClient, Endpoint, APIError
│   ├── Cache/                LocationCacheStore protocol, FileLocationCacheStore
│   └── Location/             UserLocationProviding protocol, CoreLocationUserLocationProvider
├── Features/LocationsList/
│   ├── Entity/               Location, LocationsResponse (Codable)
│   ├── Repository/           LocationRepository protocol, DefaultLocationRepository (network + cache policy)
│   ├── Interactor/           Pagination and nearest-place logic
│   ├── Presenter/            View models, view/presenter/interactor contracts, state orchestration
│   ├── View/                 LocationsListViewController (UIKit), LocationRow (SwiftUI)
│   └── Router/               Assembles the module and its dependencies
└── Resources/                Assets (icon, brand colors), LaunchScreen.storyboard
```

```mermaid
flowchart LR
    V[View<br/>LocationsListViewController] -- user events --> P[Presenter]
    P -- view models --> V
    P --> I[Interactor<br/>pages + nearest]
    P --> UL[UserLocationProviding<br/>Core Location]
    I --> R[LocationRepository]
    R --> H[HTTPClient<br/>URLSession]
    R --> C[LocationCacheStore<br/>JSON file]
    RT[Router] -. builds .-> V & P & I & R
```

**Loading the first page**

1. `viewDidLoad` tells the Presenter to show the loading state.
2. The Interactor asks the Repository for data. The Repository tries the network first.
   - If the request succeeds, it saves the cache and returns the data.
   - If the request fails, it returns the cache.
   - If there is no cache either, it throws.
3. The Interactor returns the first slice of two items. The View shows the list.
4. The Presenter then asks for the user's position. If a coordinate arrives, the Interactor moves the nearest place to the top. The Presenter then re-renders the first page with the **Near you** badge.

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
- **Trade-off:** You must run `xcodegen generate` after editing `project.yml` and commit both files.

### UI

#### UIKit as the base, with one SwiftUI component

- **Why:** The screen is a `UITableView` (`.insetGrouped`) driven by UIKit. That shows control over the lifecycle, data source, prefetch trigger (`willDisplay`), and refresh control. Each row is a small SwiftUI view (`LocationRow`) hosted with `UIHostingConfiguration`, which shows the UIKit ↔ SwiftUI bridge without moving logic into SwiftUI.
- **Alternative:** A pure SwiftUI `List`, or fully custom UIKit cells.
- **Trade-off:** It mixes two UI frameworks. To contain that, SwiftUI is limited to one presentational view that holds no state.

#### Accessibility

- **Why:** Each row is one VoiceOver element with a combined label ("Amsterdam, Near you, 52.35, 4.83"), and decorative icons are hidden. Text uses Dynamic Type styles, and colors come from semantic or asset-catalog values that adapt to dark mode.
- **Alternative:** Rely on the default accessibility behavior.
- **Trade-off:** Labels have to be kept in sync with the visible content.

### Architecture and code

#### VIPER

- **Why:** Clear contracts between View, Interactor, Presenter, Entity, and Router make every layer testable with fakes. The View only renders. The Presenter owns screen state. The Interactor owns business rules (paging, nearest place). The Router owns assembly.
- **Alternative:** MVVM with async/await, or MVC.
- **Trade-off:** More files and boilerplate for a single screen, in exchange for strict boundaries and tests that don't touch the UI.

#### Protocol-based dependency injection

- **Why:** `HTTPClient`, `LocationCacheStore`, `LocationRepository`, `UserLocationProviding`, and the VIPER contracts are protocols, injected through initializers by `LocationsListRouter`. Nothing above the Repository knows `URLSession`, `FileManager`, or `CLLocationManager` exist.
- **Alternative:** Call `URLSession.shared` or `CLLocationManager` straight from the Interactor or Presenter.
- **Trade-off:** More types. The gain is tests with no network, disk, or GPS, and implementations that can be swapped without touching the UI.

#### async/await with explicit cancellation

- **Why:** All loading uses structured concurrency. The Presenter keeps handles to `loadTask` and `nextPageTask`. It cancels them on refresh and in `viewDidDisappear`, and a `listEpoch` counter discards stale page results after the list resets. `CancellationError` and `URLError.cancelled` pass through every layer untouched, so a cancelled request never shows the error screen.
- **Alternative:** Completion handlers or Combine.
- **Trade-off:** Race conditions need deliberate guards (`listEpoch`, `isLoadingNextPage`). A unit test covers the race between location enrichment and pagination.

#### Typed network errors

- **Why:** `APIError` has three cases: `transport` (no connection or forced offline), `invalidResponse` (non-2xx), and `decoding`. The Repository can then decide what may fall back to the cache.
- **Alternative:** Pass the raw `Error` through.
- **Trade-off:** Mapping code in `URLSessionHTTPClient`.

#### On-disk cache and offline policy

- **Why:** The endpoint is a small static file, so the last successful payload is stored as JSON in the Caches directory (`locations-cache.json`) by `FileLocationCacheStore`. The policy lives in `DefaultLocationRepository`:
  1. Try the network.
  2. On success, decode, save the cache, and return the data.
  3. On a network or HTTP failure, return the cache if one exists, or throw otherwise.
  4. On a **decoding** failure, throw without falling back. A broken payload is a bug to surface, not hide.
- **Alternative:** `URLCache`, Core Data, or SwiftData.
- **Trade-off:** There is no expiry or size management, which is fine for four items. `URLCache` would depend on HTTP cache headers that GitHub raw doesn't control well, and a database would be overkill.

#### Client-side pagination

- **Why:** The endpoint has no paging. The Interactor loads everything once and hands out slices of `pageSize = 2`. The View calls `didReachEndOfList` when the last row is about to appear. This shows the paging design (page state, end-of-list trigger, guard against duplicate loads) on a backend that doesn't support it.
- **Alternative:** Show everything at once.
- **Trade-off:** Paging four items isn't realistic. However, `LocationRepository` can switch to server cursors without the View or Presenter changing.

#### Deliberate 2-second loading delay

- **Why:** The real request takes milliseconds, so the loading state would never be visible. The Router injects `loadingDelay: .seconds(2)` so the reviewer can see it. Tests inject `.zero`.
- **Alternative:** No delay.
- **Trade-off:** The app is slower on purpose. To remove the delay, change one argument in `LocationsListRouter`.

#### Location as optional enrichment

- **Why:** The list never waits for GPS. It renders first, and then `CoreLocationUserLocationProvider` makes one `requestLocation()` call. The request uses When-In-Use permission and kilometer accuracy, which is enough to compare cities, faster, and better for the battery. A 5-second timeout and a `nil` result on denied, restricted, or error mean the list stays as it was. The Interactor picks the nearest place with `CLLocation.distance(from:)`.
- **Alternative:** Block the first render until a location arrives, or ask for Always permission.
- **Trade-off:** The list can re-order once a second or two after it appears. Denying permission never shows an error, because the feature is a bonus.

#### `-forceOffline` launch argument

- **Why:** To test offline behavior in the Simulator without changing the Mac's network, `URLSessionHTTPClient` checks for the `-forceOffline` launch argument and fails with `APIError.transport` before touching the network. The shared **LocationsApp Offline** scheme passes that argument.
- **Alternative:** Turn off Wi-Fi on the Mac, use Network Link Conditioner, or add a separate build configuration.
- **Trade-off:** The check ships in the binary. It's a single argument lookup that the closure parameter can disable, and tests inject the closure directly.

#### XCTest with hand-written fakes

- **Why:** XCTest is still the standard in most iOS codebases. Fakes such as `HTTPClientStub`, `CacheStoreSpy`, `URLProtocolStub`, `ViewSpy`, and `GatedUserLocationStub` are small, readable, and need no dependencies.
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
2. If you're asked for location access, tap **Don't Allow** for now. [Tutorial 6](#6-location-allowed) covers the allowed case.

**Expected:** A purple spinner shows for about 2 seconds. Then **Amsterdam** and **Mumbai** appear as rounded cards under a purple **Locations** title. The response is now cached on disk.

### 2. Pagination

**Goal:** Check that the next page loads when the end of the list is reached.

1. Start from tutorial 1, with two cards visible.
2. The second card is the last row, so the next page loads as soon as it appears.

**Expected:** **Copenhagen** and **Unnamed location** are appended right away, for 4 cards in total. Scrolling further doesn't duplicate rows.

### 3. Pull to refresh

**Goal:** Check that the list reloads from scratch.

1. Drag the list down and let go.

**Expected:** A purple refresh spinner appears, the list resets to the first page, and paging works again. A refresh in the middle of a load cancels the old load, so you never see duplicate or mixed rows.

### 4. Offline with cache

**Goal:** Check that the app works without a network after a successful load.

1. Run tutorial 1 at least once so the cache exists.
2. Switch the scheme to **LocationsApp Offline** (**Product ▸ Scheme ▸ LocationsApp Offline**) and press **⌘R**.

**Expected:** The same list appears from `locations-cache.json`, with pagination and pull to refresh still working. No error appears.

> Other ways to go offline: airplane mode on a real device, or **Network Link Conditioner ▸ 100% Loss** on the Mac (Xcode ▸ Open Developer Tool ▸ More Developer Tools… ▸ Additional Tools).

### 5. Offline without cache

**Goal:** Check the error state and the recovery path.

1. Remove the app and its cache:

   ```bash
   xcrun simctl uninstall booted com.locations.LocationsApp
   ```
2. Run the **LocationsApp Offline** scheme.

**Expected:** After the spinner, the screen shows *"Couldn't load locations. Check your connection and try again."* and a purple **Try again** button.

3. Switch back to the **LocationsApp** scheme and run it, or tap **Try again** once the network is back. With the Offline scheme the retry fails again, because the launch argument stays set.

**Expected:** The list loads and the cache is written.

### 6. Location allowed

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

**Expected:** The list first shows all four places. Shortly after, the list resets to its first page: **Copenhagen** at the top with a **Near you** badge, a location-arrow icon, a colored border, and a stronger shadow, followed by Amsterdam.

> **Known issue:** after this re-order only the first page (2 cards) stays on screen and the remaining places don't load, because no new end-of-list event fires. See [Known limitations](#known-limitations-and-next-steps).

### 7. Change location

**Goal:** Check that the nearest place updates after a refresh.

1. With the app open, move the device to Mumbai:

   ```bash
   xcrun simctl location booted set 19.07,72.87
   ```
2. Pull to refresh.

**Expected:** **Mumbai** is now at the top with the **Near you** badge. Try `40.42,-3.70` (Madrid) to see **Unnamed location** take the badge.

### 8. Location denied

**Goal:** Check that denying permission doesn't break anything or show an error.

1. Revoke access:

   ```bash
   xcrun simctl privacy booted revoke location com.locations.LocationsApp
   ```

   You can also tap **Don't Allow** on the prompt, or go to **Settings ▸ Privacy & Security ▸ Location Services ▸ Locations ▸ Never**.
2. Run the app, or pull to refresh.

**Expected:** The plain list shows in its original order (Amsterdam, Mumbai, …) with no badge, no alert, and no error state.

### 9. First permission prompt (not determined)

**Goal:** Check the first-run permission flow.

1. Reset the permission:

   ```bash
   xcrun simctl privacy booted reset location com.locations.LocationsApp
   ```
2. Run the app.

**Expected:** The list appears first. Then the system prompt shows: *"Locations uses your position to highlight the closest place in the list."*

- **Allow** re-orders the list as in tutorial 6.
- **Don't Allow** leaves it as in tutorial 8.
- If the prompt stays open for more than 5 seconds, the request times out and the list stays as it is. After you allow, pull to refresh to see the badge.

### 10. Location unavailable or timeout

**Goal:** Check that a missing GPS fix doesn't block or break the list.

1. Grant permission (see tutorial 6), then clear the simulated position:

   ```bash
   xcrun simctl location booted clear
   ```

   You can also use **Simulator ▸ Features ▸ Location ▸ None**.
2. Run the app, or pull to refresh.

**Expected:** The list shows in its original order. About 5 seconds later the location request gives up quietly, and no badge or error appears.

### 11. Offline and location together

**Goal:** Check that the cache and the nearest-place logic work together.

1. Make sure the cache exists (tutorial 1) and location is allowed and set (tutorial 6).
2. Run the **LocationsApp Offline** scheme.

**Expected:** The cached list loads and the nearest place still moves to the top with the badge (same first-page-only behavior as tutorial 6). Distance is computed on the device, so no network is needed.

### 12. Dark mode, Dynamic Type, and VoiceOver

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
  xcodebuild -project LocationsApp.xcodeproj -scheme LocationsApp -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
  ```
- **One test class:**

  ```bash
  xcodebuild -project LocationsApp.xcodeproj -scheme LocationsApp -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test -only-testing:LocationsAppTests/LocationsListPresenterTests
  ```

| File | Layer | What it covers |
| --- | --- | --- |
| `LocationDecodingTests` | Entity | Decoding the real payload; `lat`/`long` mapping; a missing `name` becomes `nil` |
| `FileLocationCacheStoreTests` | Cache | Load with no file returns `nil`; save then load round-trips; save overwrites; an item without a name survives the cache |
| `URLSessionHTTPClientTests` | Network | 200 returns data; non-2xx throws `invalidResponse`; transport failure throws `transport`; `-forceOffline` throws `transport` (uses `URLProtocolStub`) |
| `DefaultLocationRepositoryTests` | Repository | Success returns data and saves the cache; network failure falls back to the cache; failure with no cache throws; invalid JSON throws `decoding` with or without a cache |
| `LocationsListInteractorTests` | Interactor | First page respects `pageSize`; next page returns the following slice; past the end returns empty; repository errors propagate; nearest place; nearest before load is `nil`; prioritizing moves the nearest to the front and resets paging |
| `LocationsListPresenterTests` | Presenter | Success shows mapped items; empty state; error state; next page appends; fallback title for a missing name; marks and moves the nearest place; no coordinate leaves the badge off; a race between location enrichment and pagination keeps rows unique for every city |
| `LocationsListRouterTests` | Router | `build()` returns a navigation controller with the list as its root |

Test doubles (in `PresenterInteractorTestHelpers.swift`, `DefaultLocationRepositoryTests.swift`, and `URLSessionHTTPClientTests.swift`):

| Double | Replaces | Used for |
| --- | --- | --- |
| `HTTPClientStub` | `HTTPClient` | Repository success and failure paths |
| `CacheStoreSpy` | `LocationCacheStore` | Checking cache reads and writes |
| `URLProtocolStub` | `URLSession` transport | HTTP status and transport failures without a network |
| `LocationRepositoryStub` | `LocationRepository` | Interactor tests |
| `InteractorStub`, `GateablePagingInteractor` | Interactor | Presenter tests, including controlled timing for race tests |
| `UserLocationStub`, `GatedUserLocationStub` | `UserLocationProviding` | Nearest-place tests and their timing |
| `ViewSpy` | `LocationsListViewProtocol` | Checking the exact sequence of view calls |

The View is not unit tested. It only renders what the Presenter hands it, and the [manual tutorials](#manual-test-tutorials) cover it.

## Known limitations and next steps

- **Pagination after the nearest-place re-order.** When location enrichment resets the list to its first page, the next page isn't requested again, so only 2 cards remain (see [tutorial 6](#6-location-allowed)). Fix: have the Presenter load the next page after the re-order when the first page fills less than the screen, or trigger it from the View after `reloadData`.
- **Swift 6 language mode.** Turn on complete strict concurrency and mark the remaining types `Sendable`.
- **Swift Testing.** Port one suite, such as decoding or the Interactor, to `@Test`/`#expect` to show a migration path next to XCTest.
- **Server-side pagination.** Switch `LocationRepository` to a cursor or page API when the backend supports it. The View and Presenter stay the same.
- **Cache expiry.** Add a timestamp and a maximum age, and show a "last updated" hint when serving cached data.
- **Distance in the UI.** Show "2.3 km away" on each card, not only a badge on the nearest one.
- **UI tests.** Add a small XCUITest smoke test using the `-forceOffline` argument and a simulated location.
- **Remove the demo loading delay** before a real release.