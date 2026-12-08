# PackTags

**Grow the engagement of your Instagram posts with better hashtags.**

[![CI](https://github.com/A-bv/PackTags/actions/workflows/ci.yml/badge.svg)](https://github.com/A-bv/PackTags/actions/workflows/ci.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-007AFF?logo=apple&logoColor=white)
![UIKit + SwiftUI](https://img.shields.io/badge/UI-UIKit%20%2B%20SwiftUI-8E44AD)
![App Store](https://img.shields.io/badge/App%20Store-shipped%20(temporarily%20removed)-lightgrey)

A UIKit and SwiftUI app built on Meta's Instagram Graph API. It depends on the Facebook SDK for sign-in and on five Swift packages of my own: [ConnectedInsights](https://github.com/A-bv/ConnectedInsights), [NeumorphicUIKit](https://github.com/A-bv/NeumorphicUIKit), [NeumorphicSwiftUI](https://github.com/A-bv/NeumorphicSwiftUI), [TapTagKit](https://github.com/A-bv/TapTagKit) and [TableViewControllerCoverKit](https://github.com/A-bv/TableViewControllerCoverKit). Shipped on the App Store, and temporarily removed while it is relisted.

<p align="center">
  <a href="docs/screenshots/overview.png"><img src="docs/screenshots/overview.png" width="185" alt="Post analytics, the hashtag editor, a themed pack, and the theme list"></a>
  <a href="docs/screenshots/dark-mode.png"><img src="docs/screenshots/dark-mode.png" width="185" alt="A themed pack in dark mode"></a>
  <a href="docs/screenshots/editor.png"><img src="docs/screenshots/editor.png" width="185" alt="The tap-to-select hashtag editor over a themed pack"></a>
  <a href="docs/screenshots/smart-hashtags.png"><img src="docs/screenshots/smart-hashtags.png" width="185" alt="Smart Hashtags: discover tags for any topic, ranked by frequency in recent posts"></a>
</p>

## Features

**Notebook (offline, no account):**

- Save hashtags as themed packs, each with its own cover picture.
- Copy a pack in one tap, and open Instagram right after if you want.
- Choose how many hashtags make a pack, from 5 to 30.
- Drop duplicate and invalid hashtags automatically when you save.
- Shuffle the hashtags when you save, and keep the packs in order or move a copied pack to the bottom.
- Lift hashtags from a screenshot, and find any hashtag in the editor.

**Connected insights (Instagram Business account):**

- **Smart Hashtags:** search a hashtag to see the tags its top posts use most, pick the ones you want and copy them, with your recent searches and Instagram's weekly search quota at hand.
- **Analytics:** see the engagement, reach and views of your recent posts, as numbers or rates, against your own average.

Both parts work in English or French, in light or dark mode.

## Interface

- **Neumorphic design:** NeumorphicUIKit styles the UIKit screens and NeumorphicSwiftUI the SwiftUI ones from the same palette, so both kinds of screen look alike.
- **Find in the editor (iOS 16):** `UIFindInteraction` brings the system find bar to the hashtag editor.
- **Text from a screenshot:** `PHPickerViewController` picks the picture outside the app, so no photo library permission is needed, and Vision's `VNRecognizeTextRequest` reads the hashtags on the device.
- **Hashtag parsing (iOS 16):** a Swift Regex literal finds the hashtags in any text you paste or type.
- **System sheets:** settings use the share sheet, the mail composer and `SFSafariViewController`, so sharing, contact and links stay in Apple's own screens.
- **Review prompt:** StoreKit's `AppStore.requestReview` asks for a rating only after seven launches, and at most once per version.
- **Accessibility:** UIKit text scales with `UIFontMetrics` and SwiftUI text uses text styles, so both follow the user's text size, and VoiceOver labels describe the controls.
- **Localization:** English and French `Localizable.strings` hold every visible text.

## Architecture

The app follows MVVM-C (Model, View, ViewModel, Coordinator), which splits the code into these roles over a domain layer (the product rules and the repository contracts, in `Domain/`):

- **Models** are plain data, with one kind per source and a conversion between them. For example, the ConnectedInsights package decodes Graph API answers into value models like `InstagramPost`, and the repository turns Core Data entities into the domain's `Theme`.
- **Views** are what the user sees and taps (the Screens and Design system cards in the diagram), built with UIKit for the notebook, onboarding and settings, and SwiftUI for the connected features. The coordinators host the SwiftUI screens in a `UIHostingController`, and a few UIKit views go the other way through `UIViewRepresentable`, e.g. the `FBSDKLoginKit` login button.
- **The ViewModel** holds a screen's state and logic, so it can be tested without the UI, e.g. `AnalyticsViewModel` maps Graph insights through `ProfileDataTransformer`.
- **Coordinators** build each screen and decide every move from one screen to another; a screen presents only alerts and system sheets, e.g. share, mail or the photo picker. The coordinator that opens a screen also builds its ViewModel and injects it, e.g. `NotebookCoordinator` builds `ThemeListViewModel`.

<p align="center">
  <a href="docs/architecture-dark.png">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/architecture-dark.png">
      <img src="docs/architecture-light.png" width="100%" alt="Architecture diagram: when the app starts, the App starts the Coordinators, opens the Local store and creates the Service. Coordinators build the Screens, and the ViewModel asks its Coordinator to navigate. Screens reuse the Design system and send actions to the ViewModel, which applies the Domain rules, reads and saves through the Repository, checks the session with Sign-in and fetches data through the Service. The Repository reads and writes the Local store, and the Service gets its token from Sign-in and calls the Web API over HTTPS.">
    </picture>
  </a>
  <br>
  <sub>Full size: <a href="docs/architecture-light.png">light</a> · <a href="docs/architecture-dark.png">dark</a></sub>
</p>

<details>
<summary><b>Built with</b></summary>

| Role | Kind | Name |
| --- | --- | --- |
| Design system | `LIBRARY` | [NeumorphicUIKit](https://github.com/A-bv/NeumorphicUIKit) and [NeumorphicSwiftUI](https://github.com/A-bv/NeumorphicSwiftUI), both by the author |
| Screens | `LIBRARY` | [TapTagKit](https://github.com/A-bv/TapTagKit) and [TableViewControllerCoverKit](https://github.com/A-bv/TableViewControllerCoverKit), both by the author |
| Sign-in | `LIBRARY` | [Facebook SDK](https://github.com/facebook/facebook-ios-sdk), with Apple's AppTrackingTransparency |
| Service | `LIBRARY` | [ConnectedInsights](https://github.com/A-bv/ConnectedInsights), by the author |
| Web API | `EXTERNAL` | the Meta Graph API, at `graph.facebook.com` |
| Tests | `LIBRARY` | [swift-snapshot-testing](https://github.com/pointfreeco/swift-snapshot-testing) |

</details>

<details>
<summary><b>Architecture alternatives</b></summary>

Each common alternative for an iOS app solves a problem this app does not have:

- **MVC** keeps logic and navigation in the view controllers. Here UIKit and SwiftUI screens share the same flows, so one place deciding navigation keeps both working the same way.
- **MVVM without coordinators** lets each screen present the next one. Here several flows open the same screens, so screens that present each other would be tied together.
- **TCA** (The Composable Architecture) sends every change through one store and its reducers. Here most state stays inside one screen, so a shared store would add code without solving anything.
- **VIPER** splits each screen into five parts. Here a ViewModel and a coordinator already do what the presenter, interactor and router would do.
- **Clean Architecture** adds use cases between the ViewModels and the data. Here the Domain layer already holds the rules, so use cases would only pass calls through.

</details>

### Workflow

One Smart Hashtags search, from launch to the copied hashtags:

1. **Launch.** `AppDelegate` starts the Facebook SDK and MetricKit, and seeds sample data on first run. In the *App*, `AppCoordinator` is the composition root: it builds the shared parts once (the two Core Data stores, the settings and the *Service*, `ConnectedInsightsGateway`) and hands them to the other *Coordinators* through their `init`.
2. **Display.** `AppCoordinator` starts `NotebookCoordinator`, which builds the first *Screen* and its ViewModel (on first run, the onboarding shows over it). The screen takes its colours and styles from the *Design system*.
3. **Navigation.** Tapping "#" tells the screen's *ViewModel* (`ThemeListViewModel.openSmartG`), which reports it to the coordinator in charge, and the coordinator decides which screen to show next: `NotebookCoordinator` asks `ConnectedInsightsCoordinator` to open Smart Hashtags. Coordinators form a tree: a parent launches a child through its `start()` or `open(…)` method, and a coordinator needed by several flows is created once and shared. The tree can be read directly in `Coordinators/`, in each coordinator's `show…` methods.
4. **Access.** The coordinator asks the Service whether access is ready. If not, it starts `FacebookLoginCoordinator` first: the login button signs the user in through *Sign-in*, and Smart Hashtags opens after the login.
5. **Search.** `SmartGViewModel` records the search through the *Repository*, which writes it in the *Local store*, then asks the Service, which calls the *Web API* with the token it gets from Sign-in.
6. **Result.** A *Domain* rule, `HashtagRanking`, ranks the hashtags of the top posts. The screen shows them sized by use, with the most used preselected, and the ViewModel copies the selection to the clipboard.

Left out of the diagram:

- **Pictures.** They load directly through `URLSession` (`CachedAsyncImage`), not through the Service.
- **Child ViewModel.** `SmartGViewModel` builds `RecentSearchesViewModel` itself, instead of getting it from a coordinator.
- **App services.** MetricKit reports (`MetricsReporter`), the review prompt (`ReviewPromptPolicy`) and the connection watcher (`NetworkMonitor`).

### Logic

- **Observation (iOS 17):** the SwiftUI screens' ViewModels are `@Observable`, so the view follows their changes with no extra code. The UIKit ones are plain classes their view controller reads; when one needs the view to act, it calls back through a closure, e.g. `ThemeListViewModel.onUpdate`.
- **Strict concurrency (Swift 6):** the target compiles with `SWIFT_STRICT_CONCURRENCY = complete`, so a data race is a compile error.
- **Timeouts:** `withThrowingTimeout` races a request against `Task.sleep` in a task group and cancels the loser, so a stalled request ends with an error instead of an endless spinner.
- **Superseded searches:** each search carries a generation number and an answer from an older one is dropped, so a slow answer never replaces a newer one.

### Networking

- **Package:** every API call lives in the service package behind `ConnectedInsightsGatewayProtocol`, so the app holds no API code and UI tests swap in a gateway with sample data.
- **`async/await`:** every call that reaches the network is `async throws`, so the app waits for the API without freezing the screen.
- **Typed errors:** the package throws typed errors, e.g. `ConnectedInsightsError.missingFacebookToken`, so the login screen can tell a failure a new login fixes from one it does not.
- **Offline:** `NetworkMonitor` watches the connection with `NWPathMonitor`, so Analytics and Smart Hashtags show an offline screen instead of a failing request.
- **Token:** the package gets the Facebook token through a protocol the app implements, so it never imports the Facebook SDK, and it keeps the token and the resolved account in the Keychain.

### Persistence

- **Repositories:** they implement contracts defined in the Domain, so the rules never depend on Core Data.
- **Core Data stack:** it lives in one file, `PersistenceController.swift`, so tests build an in-memory one with `PersistenceController(inMemory: true)`.
- **Settings:** `UserDefaults` sits behind `AppSettingsProtocol`, so tests give a fake one.

> **Worked example.** Diagnosing why analytics silently broke after a Facebook SDK upgrade (the classic Graph token's validity became coupled to App Tracking Transparency) is written up as an ADR, with the on-device test matrix and the alternatives weighed: **[docs/CONNECTED_INSIGHTS_ATT.md](docs/CONNECTED_INSIGHTS_ATT.md)**.

## Build & run

Requires Xcode 16 or later (for the Swift 6 language mode) and the iOS 17 SDK.

```sh
git clone https://github.com/A-bv/PackTags.git
cd PackTags
cp Secrets.xcconfig.template Secrets.xcconfig   # placeholder is enough to build
open PackTags.xcodeproj                          # SPM resolves packages on open
```

The notebook works offline out of the box; the connected features also need real Facebook credentials in `Secrets.xcconfig` and an Instagram Business account, which the app walks you through linking.

Press **⌘R** to run the **PackTags** scheme and **⌘U** to run the tests, or from the terminal:

```sh
xcodebuild test -scheme PackTags \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

Replace `iPhone 17 Pro` with any iOS 17+ simulator listed by `xcrun simctl list devices available`.

## Tests

- **Unit tests** (`PackTagsTests`, Swift Testing) cover the view models, coordinators, repositories and domain rules. Every dependency arrives through `init`, so they run against fakes and in-memory Core Data stores, with no network.
- **Snapshot tests** (`PackTagsTests/SnapshotTests.swift`, swift-snapshot-testing) record a few views in light and dark mode.
- **UI tests** (`PackTagsUITests`, XCUITest) launch the app with the `-uitests` argument, which swaps the Instagram service for sample data. They open Analytics and Smart Hashtags, run `performAccessibilityAudit()` on the theme and pack lists, and measure cold launch time with `XCTApplicationLaunchMetric`.

On every push to `main` and every pull request, CI runs SwiftLint, then builds the app with placeholder Facebook credentials and runs all three suites on an iPhone simulator.

## Privacy

- **The notebook needs no account.** Themes, packs and recent searches are kept in Core Data on the device, and settings in `UserDefaults`. Tags lifted from a screenshot are read on the device with Vision, and the image comes through `PHPickerViewController`, so the app never asks for access to the photo library.
- **The connected features talk only to Meta.** After a Facebook login, the app calls the Meta Graph API at `graph.facebook.com` with the user's token.
- **App Tracking Transparency.** The tracking prompt only appears when the user opens the Facebook setup, because Meta ties the Graph token to it (see the worked example above). The Facebook SDK's automatic event logging and advertiser ID collection are turned off in `Info.plist`.
- **Privacy manifest.** `PrivacyInfo.xcprivacy` declares no tracking, no collected data, and one required-reason API, `UserDefaults` (reason `CA92.1`).
- **Diagnostics stay local.** MetricKit crash and performance reports are only written to the device log.

## Author

Built and maintained by [A-bv](https://github.com/A-bv) · [LinkedIn](https://www.linkedin.com/in/bba4).

## License

A personal, closed-source app. The source is public for portfolio review and is not licensed for reuse.
