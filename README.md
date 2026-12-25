# PackTags

**Grow the engagement of your Instagram posts with better hashtags.**

[![CI](https://github.com/A-bv/PackTags/actions/workflows/ci.yml/badge.svg)](https://github.com/A-bv/PackTags/actions/workflows/ci.yml)
[![UI tests](https://github.com/A-bv/PackTags/actions/workflows/ui-tests.yml/badge.svg)](https://github.com/A-bv/PackTags/actions/workflows/ui-tests.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-007AFF?logo=apple&logoColor=white)
![UIKit + SwiftUI](https://img.shields.io/badge/UI-UIKit%20%2B%20SwiftUI-8E44AD)
![App Store](https://img.shields.io/badge/App%20Store-shipped%20(temporarily%20removed)-lightgrey)

A UIKit and SwiftUI app built on Meta's Instagram Graph API. It depends on the Facebook SDK for sign-in and on five Swift packages of my own: [ConnectedInsights](https://github.com/A-bv/ConnectedInsights), [NeumorphicUIKit](https://github.com/A-bv/NeumorphicUIKit), [NeumorphicSwiftUI](https://github.com/A-bv/NeumorphicSwiftUI), [TapTagKit](https://github.com/A-bv/TapTagKit) and [TableViewControllerCoverKit](https://github.com/A-bv/TableViewControllerCoverKit). Shipped on the App Store, and temporarily removed while it is relisted.

<p align="center">
  <a href="docs/screenshots/themes.png"><img src="docs/screenshots/themes.png" width="160" alt="The theme list: a grid of cards, each with a cover picture, the theme's name and its number of hashtags"></a>
  <a href="docs/screenshots/pack.png"><img src="docs/screenshots/pack.png" width="160" alt="The Animals theme: its cover picture above packs of 30 hashtags, each with a Copy button"></a>
  <a href="docs/screenshots/editor.png"><img src="docs/screenshots/editor.png" width="160" alt="The hashtag editor in selection mode, with a few hashtags highlighted"></a>
  <a href="docs/screenshots/analytics.png"><img src="docs/screenshots/analytics.png" width="160" alt="Analytics: the latest post's engagement in a ring beside the average, the metric buttons, and a bar for each post"></a>
  <a href="docs/screenshots/smart-hashtags.png"><img src="docs/screenshots/smart-hashtags.png" width="160" alt="Smart Hashtags: the hashtags used most in the top posts of a search, ready to pick and copy"></a>
</p>

## Features

**Notebook (offline, no account):**

- Save hashtags as themed packs, each with its own cover picture.
- Copy a pack in one tap, and open Instagram right after if you want.
- Choose how many hashtags make a pack, from 5 to 30.
- Keep each hashtag only once across all your themes, and drop invalid ones, when you save. Hashtags in Hebrew or Arabic are not supported.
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
- **Hashtag parsing (iOS 16):** a Swift Regex literal finds the hashtags in the text you paste or type, except those in Hebrew or Arabic.
- **System sheets:** settings use the share sheet, the mail composer and `SFSafariViewController`, so sharing, contact and links stay in Apple's own screens.
- **Review prompt:** StoreKit's `AppStore.requestReview` asks for a rating only after seven launches, and at most once per version.
- **Accessibility:** UIKit text scales with `UIFontMetrics` and SwiftUI text uses text styles, so both follow the user's text size, and VoiceOver labels describe the controls. At the largest text sizes, some screens, e.g. Analytics and Smart Hashtags, stack their content and scroll.
- **Localization:** the app is in English and French. The code uses the English text as the key, except for a few texts, and `Localizable.strings` gives the French translation.

## Architecture

The app follows MVVM-C (Model, View, ViewModel, Coordinator). The code has six layers:

- **Entry** starts the app: the App.
- **Navigation** decides what comes next: the Coordinators build each screen with its ViewModel and open the next one. The app has them so that UIKit and SwiftUI screens are opened the same way.
  - e.g. a coordinator hosts a SwiftUI screen in a `UIHostingController`.
- **Presentation** is what the user sees and taps: the Screens, built from the pieces of the Design system.
  - e.g. the notebook, onboarding and settings use UIKit, and the connected features use SwiftUI.
- **Logic** is the work behind a screen: its ViewModel, and the Domain that holds the product rules. A ViewModel has no UI code, so tests run it directly. A screen without logic has no ViewModel.
  - e.g. Analytics has one, the setup help screen has none.
- **Persistence** saves data on the device: the Repository reads and writes the Local store.
- **Networking** talks to the server: the Service fetches data, and Sign-in gives it the access token. The Web API is the **Server**, outside the app.

In MVVM terms, a Screen is the View, and the Models are the plain data that the layers pass to each other.

- e.g. a theme with its name and hashtags. It has two Models: a persistence model as the Local store saves it, and a domain model, `Theme`, as the rest of the app uses it.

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
| App | `LIBRARY` | Apple's MetricKit for performance reports, StoreKit for the review prompt |

</details>

<details>
<summary><b>Architecture alternatives</b></summary>

Why not another architecture:

- **MVC** keeps logic and navigation in the view controllers. Here UIKit and SwiftUI screens share the same flows, so one place decides navigation for both.
- **MVVM without coordinators** lets each screen present the next one. Here several flows open the same screens, so each screen would depend on the others.
- **TCA** (The Composable Architecture) sends every change through one store and its reducers. Here most state stays inside one screen, so a shared store is not needed.
- **VIPER** splits each screen into five parts. Here a ViewModel and a coordinator do the work of the presenter, interactor and router.
- **Clean Architecture** adds use cases between the ViewModels and the data. Here the Domain layer holds the rules, so use cases would only pass calls through.

</details>

### Workflow

1. **Launch.** The *App* opens the *Local store*, creates the *Service* and starts the first *Coordinator*.
   - e.g. `AppCoordinator` passes the shared parts to the other coordinators.
2. **Display.** A coordinator builds a *Screen* and its *ViewModel*. The screen uses the styles and pieces of the *Design system*.
   - e.g. `NotebookCoordinator` builds the first screen.
3. **Navigation.** The screen sends your taps to its ViewModel. To change screen, the ViewModel asks its coordinator. Coordinators form a tree: a parent starts its children, and a coordinator used by several flows is created once.
   - e.g. tapping "#" makes `NotebookCoordinator` ask `ConnectedInsightsCoordinator` to open Smart Hashtags.
4. **Access.** A connected screen needs a session. Without one, the login screen opens first.
   - e.g. `FacebookLoginCoordinator`.
5. **Data.** On the device, the ViewModel reads and saves through the *Repository*, which uses the Local store. On the web, it fetches through the Service, which calls the *Web API* with the token from *Sign-in*. *Domain* rules shape the result.
   - e.g. a Smart Hashtags search is recorded, fetched, then ranked by `HashtagRanking`.

### Navigation

- **Exceptions:** the screen opens alerts and system sheets, and some screens close without asking the coordinator.
  - e.g. the share sheet in the settings, the theme editor after a save.

### Logic

- **Observation (iOS 17):** the ViewModels of SwiftUI screens are `@Observable`, so the view updates when they change. Those of UIKit screens notify the view through a closure.
  - e.g. `ThemeListViewModel.onUpdate`.
- **Strict concurrency (Swift 6):** the app compiles with complete concurrency checking, so a data race is a compile error.
- **Timeouts:** a request races against a timer, so a stalled request ends with an error.
- **Child ViewModel:** a ViewModel can build a smaller one, without a coordinator.
  - e.g. `SmartGViewModel` builds `RecentSearchesViewModel`.
- **Superseded searches:** the answer to an older search is dropped, so it cannot replace a newer one.

### Networking

- **Package:** every API call lives in the Service package behind a protocol, so the app sends no request and UI tests swap in sample data.
- **`async/await`:** network calls are `async`, so the screen stays responsive while waiting.
- **Typed errors:** the package throws typed errors, so a connected screen knows which failures a new login fixes.
  - e.g. `ConnectedInsightsError.missingFacebookToken` shows "Log in again", other failures show "Retry".
- **Offline:** the app watches the connection, so Analytics and Smart Hashtags show an offline screen.
- **Token:** the package gets the Facebook token through a protocol, so it does not import the Facebook SDK. The Facebook SDK keeps the token, and the package keeps the Instagram account id in the Keychain.

### Persistence

- **Repositories:** they implement contracts defined in the Domain, so the rules do not depend on Core Data.
- **Core Data stack:** it lives in one file, so tests build an in-memory one.
- **Settings:** the app settings sit behind a protocol, so tests give a fake one.
  - e.g. `UserDefaultsAppSettings` keeps them in UserDefaults.

> **Worked example.** Diagnosing why analytics silently broke after a Facebook SDK upgrade (the classic Graph token's validity became coupled to App Tracking Transparency) is written up as an ADR, with the on-device test matrix and the alternatives weighed: **[docs/CONNECTED_INSIGHTS_ATT.md](docs/CONNECTED_INSIGHTS_ATT.md)**.

## Build & run

Requires Xcode 26 (CI uses 26.5). The app runs on iOS 17 or later.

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
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max'
```

The snapshots are recorded on this simulator, so the snapshot tests fail on any other one.

## Tests

- **Unit tests** (`PackTagsTests`, Swift Testing) cover the view models, coordinators, repositories and domain rules. View models, repositories and rules receive their dependencies through `init`, and the coordinators assemble them, so the tests run against fakes and in-memory Core Data stores, with no network.
- **Snapshot tests** (`PackTagsTests/SnapshotTests.swift`, swift-snapshot-testing) record a few views in light and dark mode.
- **UI tests** (`PackTagsUITests`, XCUITest) launch the app with the `-uitests` argument, which swaps the Instagram service for sample data. They open Analytics and Smart Hashtags, run `performAccessibilityAudit()` on the theme and pack lists, the editor, Settings, the Instagram connection screens, Analytics and Smart Hashtags, some of them at the largest text size, and measure cold launch time with `XCTApplicationLaunchMetric`.

On every push to `main` and every pull request that changes more than the Markdown files and `docs/`, CI runs SwiftLint, then builds the app with placeholder Facebook credentials and runs all three suites with Xcode 26.5 on an iPhone 17 Pro Max simulator, the device the snapshots are recorded on. It keeps the downloaded packages between runs, and skips the launch time test, whose timings vary too much on shared CI machines to mean anything.

## Privacy

- **The notebook needs no account.** Themes, packs and recent searches are kept in Core Data on the device, and settings in `UserDefaults`. Tags lifted from a screenshot are read on the device with Vision, and the image comes through `PHPickerViewController`, so the app never asks for access to the photo library.
- **The connected features talk only to Meta.** After a Facebook login, the app calls the Meta Graph API at `graph.facebook.com` with the user's token.
- **App Tracking Transparency.** The tracking prompt only appears when the user opens the Facebook setup, because Meta ties the Graph token to it (see the worked example above). The Facebook SDK's automatic event logging and advertiser ID collection are turned off in `Info.plist`.
- **Privacy manifest.** `PrivacyInfo.xcprivacy` declares tracking, since the app shows the tracking prompt before the Facebook login. It lists no tracking domains, because iOS blocks those when tracking is denied and `graph.facebook.com` must stay reachable. It declares no collected data and one required-reason API, `UserDefaults` (reason `CA92.1`).
- **Diagnostics stay local.** MetricKit crash and performance reports are only written to the device log.

## Author

Built and maintained by [A-bv](https://github.com/A-bv) · [LinkedIn](https://www.linkedin.com/in/bba4).

## License

A personal, closed-source app. The source is public for portfolio review and is not licensed for reuse.
