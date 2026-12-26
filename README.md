# PackTags

**Grow the engagement of your Instagram posts with better hashtags.**

[![CI](https://github.com/A-bv/PackTags/actions/workflows/ci.yml/badge.svg)](https://github.com/A-bv/PackTags/actions/workflows/ci.yml)
[![UI tests](https://github.com/A-bv/PackTags/actions/workflows/ui-tests.yml/badge.svg)](https://github.com/A-bv/PackTags/actions/workflows/ui-tests.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-007AFF?logo=apple&logoColor=white)
![UIKit + SwiftUI](https://img.shields.io/badge/UI-UIKit%20%2B%20SwiftUI-8E44AD)
![App Store](https://img.shields.io/badge/App%20Store-shipped%20(temporarily%20removed)-lightgrey)

An iPhone app in two parts: a notebook that keeps your hashtags ready to copy, and connected screens that find hashtags and show how your posts perform, through Instagram's official API.

<p align="center">
  <a href="docs/screenshots/themes.png"><img src="docs/screenshots/themes.png" width="160" alt="The theme list: a grid of cards, each with a cover picture, the theme's name and its number of hashtags"></a>
  <a href="docs/screenshots/pack.png"><img src="docs/screenshots/pack.png" width="160" alt="The Animals theme: its cover picture above packs of 30 hashtags, each with a Copy button"></a>
  <a href="docs/screenshots/editor.png"><img src="docs/screenshots/editor.png" width="160" alt="The hashtag editor in selection mode, with a few hashtags highlighted"></a>
  <a href="docs/screenshots/analytics.png"><img src="docs/screenshots/analytics.png" width="160" alt="Analytics: the latest post's engagement in a ring beside the average, the metric buttons, and a bar for each post"></a>
  <a href="docs/screenshots/smart-hashtags.png"><img src="docs/screenshots/smart-hashtags.png" width="160" alt="Smart Hashtags: the hashtags used most in the top posts of a search, ready to pick and copy"></a>
</p>

## Features

**Notebook (offline, no account):**

- Save hashtags as themes, each with its own cover picture.
- Copy them in packs of 5 to 30 with one tap, and open Instagram right after if you want.
- Keep each hashtag only once across all your themes. Hashtags in Hebrew or Arabic are not supported.
- Shuffle the hashtags when you save, and move a copied pack to the bottom.
- Lift hashtags from a screenshot.

**Connected screens (Instagram Business account):**

- **Smart Hashtags:** search a hashtag to see the ones its top posts use most, then copy them or save them in a theme.
- **Analytics:** compare the engagement, reach and views of each recent post with your average, as numbers or rates.

## Interface

- **Neumorphic design:** soft raised and pressed shapes, the same on the UIKit and SwiftUI screens.
- **Editor:** tap hashtags to select several at once, and find one with the system's search bar.
- **Text recognition:** Apple's Vision reads the hashtags in a screenshot.
- **System screens:** sharing, mail, web pages and the photo picker are Apple's own.
- **Rating request:** shown only after seven launches, and at most once per version.
- **Languages and appearance:** English and French, light and dark.

## Architecture

The app follows MVVM-C (Model, View, ViewModel, Coordinator):

- **Model:** the data.
- **View:** UI elements that show the data and send the user's actions to their ViewModel.
- **ViewModel:** gets the data, holds the screen's state and handles the logic behind its UI elements.
  - e.g. `AnalyticsViewModel` loads the user's recent posts when the screen opens, and reports an error if that fails.
- **Coordinator:** builds each screen and opens the next one.

A screen without logic needs no ViewModel.

On the diagram, the Screens are the Views.

<p align="center">
  <a href="docs/architecture-dark.png">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/architecture-dark.png">
      <img src="docs/architecture-light.png" width="100%" alt="Architecture diagram: when the app starts, the App starts the Coordinators, opens the Local store and creates the Service. Coordinators build the Screens, and the ViewModel asks its Coordinator to navigate. Screens reuse the Design system and send actions to the ViewModel, which applies the Domain rules, reads and saves through the Repository, checks the login with Sign-in and fetches data through the Service. The Repository reads and writes the Local store, and the Service reads the login from Sign-in and calls the Web API over HTTPS.">
    </picture>
  </a>
  <br>
  <sub>Full size: <a href="docs/architecture-light.png">light</a> · <a href="docs/architecture-dark.png">dark</a></sub>
</p>

<details>
<summary><b>Built with</b></summary>

| Role | Kind | Name |
| --- | --- | --- |
| App | `LIBRARY` | [MetricKit](https://developer.apple.com/documentation/metrickit), for performance reports; [StoreKit](https://developer.apple.com/documentation/storekit), for the review prompt |
| Screens | `LIBRARY` | [TapTagKit](https://github.com/A-bv/TapTagKit), by the author, for hashtags the user can tap; [TableViewControllerCoverKit](https://github.com/A-bv/TableViewControllerCoverKit), by the author, for a list over a cover image; [Vision](https://developer.apple.com/documentation/vision); [PhotosUI](https://developer.apple.com/documentation/photosui), for picking a photo; [SafariServices](https://developer.apple.com/documentation/safariservices), for opening web pages inside the app; [MessageUI](https://developer.apple.com/documentation/messageui), for the support email; [Network](https://developer.apple.com/documentation/network), for watching the connection |
| Design system | `LIBRARY` | [NeumorphicUIKit](https://github.com/A-bv/NeumorphicUIKit) and [NeumorphicSwiftUI](https://github.com/A-bv/NeumorphicSwiftUI), both by the author |
| Sign-in | `LIBRARY` | [Facebook SDK](https://github.com/facebook/facebook-ios-sdk); [AppTrackingTransparency](https://developer.apple.com/documentation/apptrackingtransparency), for the tracking permission |
| Service | `LIBRARY` | [ConnectedInsights](https://github.com/A-bv/ConnectedInsights), by the author |
| Web API | `EXTERNAL` | the Meta Graph API, at `graph.facebook.com` |

</details>

<details>
<summary><b>Architecture alternatives</b></summary>

- **MVC** keeps logic and navigation in the view controllers. Here UIKit and SwiftUI screens share the same flows, so the coordinators decide navigation for both.
- **MVVM without coordinators** lets each screen present the next one. Here several flows open the same screens, so each of those screens would have to know what comes next in every flow.
- **TCA** (The Composable Architecture) sends every change through one shared store. Here each screen's state stays in its ViewModel and the Repository shares the saved themes, so that store is not needed.
- **VIPER** splits each screen into five parts. Here the ViewModel and the coordinator do the work of three of them.
- **Clean Architecture** adds use cases between the ViewModels and the data. Here the ViewModels call the Domain rules and the Repository directly, so use cases would have no work to do.

</details>

### Workflow

- **Navigate:** the screen sends the tap to its ViewModel, which asks its Coordinator to open the next screen.
  - e.g. tapping "#" makes `ThemeListViewModel` ask `NotebookCoordinator` to open Smart Hashtags.
- **Save:** the ViewModel applies the Domain rules, then saves through the Repository.
  - e.g. `ThemeEditorViewModel` cleans the hashtags with `TagDeduplicator`, then saves the theme.
- **Access:** before a connected screen opens, the Coordinator asks the Service if the account is connected, and opens the login screen first if not.
  - e.g. `ConnectedInsightsCoordinator` asks, then `FacebookLoginCoordinator` opens the login screen.
- **Fetch:** the ViewModel asks the Service, which calls the Web API.
  - e.g. a Smart Hashtags search is saved in the recent searches, fetched, then ranked by `HashtagRanking`.

### Navigation

- **`UIHostingController`:** a coordinator puts each SwiftUI screen in one, so UIKit and SwiftUI screens open the same way.
- **Coordinator tree:** a parent starts its children, and several flows can share one coordinator.
  - e.g. the notebook and the settings share `ConnectedInsightsCoordinator`.
- **Without a coordinator:** a screen opens its own alerts and system sheets, and some screens close on their own.
  - e.g. the share sheet in the settings, the theme editor after a save.

### Presentation

- **UIKit and SwiftUI:** the notebook, onboarding and settings are UIKit screens. The connected screens and their setup are SwiftUI.
- **Screens without a ViewModel:** the setup help screen, which shows fixed instructions.
  - e.g. `SetupInfoView`.

### Logic

- **Observation (iOS 17):** a SwiftUI screen's ViewModel is `@Observable`, so the screen follows its changes. A UIKit screen reads its ViewModel, and the ViewModel can call the screen back through a closure.
  - e.g. `ThemeListViewModel.onUpdate`.
- **Concurrency (Swift 6):** the app passes Swift 6's strict concurrency checks.
- **Dependency injection:** the ViewModels receive the Service, Sign-in, the repositories and the settings as protocols, so a fake can replace each one.
  - e.g. `AppCoordinator` creates the shared services once, and the coordinators pass them on.
- **Timeout:** a request races against a timer, so a stalled request ends with an error.
- **Latest search:** the answer to an older search is dropped, so it cannot replace a newer one.
- **Child ViewModel:** a ViewModel can build a smaller one, without a coordinator.
  - e.g. `SmartGViewModel` builds `RecentSearchesViewModel`.

### Networking

- **Package:** every API call lives in the Service package, so the app's own code sends none.
- **`async/await`:** the app waits for the Web API without freezing the screen.
- **Errors:** the Service throws typed errors, so a connected screen knows which failures a new login fixes.
  - e.g. an expired or missing Facebook login shows "Log in again", other failures show "Retry".
- **Offline:** the app watches the connection, and Analytics and Smart Hashtags show an offline screen when it is lost.
- **Sign-in:** the Service reads the login through a protocol, so it does not import the sign-in SDK. The SDK keeps the login, and the Service keeps the Instagram account id in the Keychain.

### Persistence

- **Repositories:** they implement the Domain's protocols and return plain values, so the rules and the screens do not depend on Core Data.
  - e.g. `CoreDataThemeRepository` turns a saved `ThemeEntity` into a `Theme`.
- **Core Data stack:** one file sets it up, with an in-memory mode for tests.
- **Settings:** the app settings are kept in `UserDefaults`.

## Build & run

Requires Xcode 26.

```sh
git clone https://github.com/A-bv/PackTags.git
cd PackTags
cp Secrets.xcconfig.template Secrets.xcconfig   # placeholder is enough to build
open PackTags.xcodeproj                          # SPM resolves packages on open
```

The notebook works right away. The connected screens also need real Facebook credentials in `Secrets.xcconfig` and an Instagram Business account, which the app helps you link.

Press **⌘R** to run the **PackTags** scheme and **⌘U** to run the tests, or from the terminal:

```sh
xcodebuild test -scheme PackTags \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max'
```

Keep this simulator: the snapshot tests fail on any other.

## Tests

- **Unit tests:** the view models, coordinators, saved data and hashtag rules, with fake services and no internet.
- **Snapshot tests:** a few views, compared with recorded pictures in light and dark mode.
- **UI tests:** the main screens with sample data. Apple's accessibility audit runs on them, without its contrast check on a few.
- **CI:** SwiftLint and the tests run on every push to `main` and every pull request, except when only the documentation changes.

## Accessibility

**Grade: 1/3.** Some checks done, no full WCAG 2.1 AA review.

- **Works:** VoiceOver describes the controls, and text follows the user's chosen size.
- **To fix:** the app stays in portrait. In light mode, the white text on unselected hashtags in Smart Hashtags is hard to read.
- **Not checked:** keyboard use.

## Privacy

- **On the device:** themes, recent searches, settings and crash reports stay on the iPhone. Screenshots are read there too, and the app never asks for access to the photo library.
- **Instagram data:** after a Facebook login, the app exchanges data only with Meta. The Facebook SDK's usage logging and advertising identifier are turned off.
- **Tracking permission:** the app asks for it only when the Facebook setup opens, because Meta refuses to send the figures without it. [How this was found, and the options weighed](docs/CONNECTED_INSIGHTS_ATT.md).

## Author

Built and maintained by [A-bv](https://github.com/A-bv) · [LinkedIn](https://www.linkedin.com/in/bba4).

## License

A personal, closed-source app. The source is public for portfolio review and is not licensed for reuse.
