# PackTags

**An iOS app that helps you grow your Instagram engagement with better hashtags and clear stats.**

[![CI](https://github.com/A-bv/PackTags/actions/workflows/ci.yml/badge.svg)](https://github.com/A-bv/PackTags/actions/workflows/ci.yml)
[![UI tests](https://github.com/A-bv/PackTags/actions/workflows/ui-tests.yml/badge.svg)](https://github.com/A-bv/PackTags/actions/workflows/ui-tests.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-007AFF?logo=apple&logoColor=white)
![UIKit + SwiftUI](https://img.shields.io/badge/UI-UIKit%20%2B%20SwiftUI-8E44AD)
![App Store](https://img.shields.io/badge/App%20Store-shipped%20(temporarily%20removed)-lightgrey)

<p align="center">
  <a href="docs/screenshots/analytics.png"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/analytics-dark.png"><img src="docs/screenshots/analytics.png" width="160" alt="Analytics: the latest post's engagement in a ring beside the average, the metric buttons, and a bar for each post"></picture></a>
  <a href="docs/screenshots/smart-hashtags.png"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/smart-hashtags-dark.png"><img src="docs/screenshots/smart-hashtags.png" width="160" alt="Smart Hashtags: the hashtags used most in the top posts of a search, ready to pick and copy"></picture></a>
  <a href="docs/screenshots/themes.png"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/themes-dark.png"><img src="docs/screenshots/themes.png" width="160" alt="The theme list: a grid of cards, each with a cover picture, the theme's name and its number of hashtags"></picture></a>
  <a href="docs/screenshots/pack.png"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/pack-dark.png"><img src="docs/screenshots/pack.png" width="160" alt="The Animals theme: its cover picture above packs of 30 hashtags, each with a Copy button"></picture></a>
  <a href="docs/screenshots/editor.png"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/editor-dark.png"><img src="docs/screenshots/editor.png" width="160" alt="The hashtag editor in selection mode, with a few hashtags highlighted"></picture></a>
  <br>
  <sub><a href="docs/DESIGN.md">Design: mockups and color study</a></sub>
</p>

## About

PackTags started with an observation: mixing hashtags in a certain way seemed to make posts perform better. At first, this was done by hand in a notebook. It was repetitive and took a lot of time, so the app was created to do it instead.

The app has changed a lot since. The first version, a UIKit draft made with storyboards, ran on the iPhone 5. SwiftUI was added later, for a nicer interface. The app was then rebuilt with coordinators and Swift 6, following today's best practices.

The app is also on [Instagram](https://instagram.com/packtags.app).

## Features

- **Notebook:** shuffle your hashtags into packs and copy one in a tap, even offline.
- **Analytics:** spot the posts that beat your average in engagement, reach and views.
- **Smart Hashtags:** find the hashtags behind the top posts.

Analytics and Smart Hashtags use Instagram's official API.

## Architecture

MVVM-C stands for **Model** (the data), **View** (what the user sees), **ViewModel** (the logic behind a screen) and **Coordinator** (the navigation between screens).

<p align="center">
  <a href="docs/architecture-dark.png">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/architecture-dark.png">
      <img src="docs/architecture-light.png" width="100%" alt="MVVM-C architecture diagram: when the app starts, the App starts the Coordinators, opens the Local store and creates the Services. Coordinators build the Views and check the login with the Services. Views reuse the Design system and send actions to their ViewModel. The ViewModel asks its Coordinator to navigate, applies the Domain rules, reads and saves through the Repository, and logs in and fetches data through the Services. The Repository reads and writes the Local store. The Services call the Web API over HTTPS.">
    </picture>
  </a>
  <br>
  <sub>Full size: <a href="docs/architecture-light.png">light</a> · <a href="docs/architecture-dark.png">dark</a></sub>
</p>

<details>
<summary><b>Built with</b></summary>

**Library:** imported code the app calls. **External:** a service outside the app.

<table>
  <tr><th>From</th><th>Kind</th><th>Part</th><th>Name</th><th>Used for</th></tr>
  <tr>
    <th rowspan="4"><a href="https://github.com/A-bv"><img src="https://github.com/A-bv.png?size=96" width="48" height="48" alt=""><br>A&#8209;bv</a></th>
    <td rowspan="4"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/tags/library-dark.svg"><img src="docs/tags/library-light.svg" alt="Library"></picture></td>
    <td rowspan="2">Views</td>
    <td><a href="https://github.com/A-bv/TapTagKit">TapTagKit</a></td>
    <td>Lets the user tap hashtags to select them.</td>
  </tr>
  <tr>
    <td><a href="https://github.com/A-bv/TableViewControllerCoverKit">TableViewControllerCoverKit</a></td>
    <td>Shows a cover picture behind a list.</td>
  </tr>
  <tr>
    <td>Design system</td>
    <td><a href="https://github.com/A-bv/NeumorphicSwiftUI">NeumorphicSwiftUI</a></td>
    <td>Makes shapes look raised or pressed.</td>
  </tr>
  <tr>
    <td>Services</td>
    <td><a href="https://github.com/A-bv/ConnectedInsights">ConnectedInsights</a></td>
    <td>Fetches posts and stats from Instagram.</td>
  </tr>
  <tr>
    <th rowspan="10">Apple</th>
    <td rowspan="10"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/tags/library-dark.svg"><img src="docs/tags/library-light.svg" alt="Library"></picture></td>
    <td>App</td>
    <td><a href="https://developer.apple.com/documentation/metrickit">MetricKit</a></td>
    <td>Records performance and crashes.</td>
  </tr>
  <tr>
    <td>Coordinators</td>
    <td><a href="https://developer.apple.com/documentation/storekit">StoreKit</a></td>
    <td>Asks the user to rate the app.</td>
  </tr>
  <tr>
    <td rowspan="5">Views</td>
    <td><a href="https://developer.apple.com/documentation/vision">Vision</a></td>
    <td>Reads the text in a picture.</td>
  </tr>
  <tr>
    <td><a href="https://developer.apple.com/documentation/photosui">PhotosUI</a></td>
    <td>Lets the user pick a photo.</td>
  </tr>
  <tr>
    <td><a href="https://developer.apple.com/documentation/safariservices">SafariServices</a></td>
    <td>Opens web pages inside the app.</td>
  </tr>
  <tr>
    <td><a href="https://developer.apple.com/documentation/messageui">MessageUI</a></td>
    <td>Opens an email to support.</td>
  </tr>
  <tr>
    <td><a href="https://developer.apple.com/documentation/network">Network</a></td>
    <td>Notices when the connection is lost.</td>
  </tr>
  <tr>
    <td rowspan="2">Services</td>
    <td><a href="https://developer.apple.com/documentation/apptrackingtransparency">AppTrackingTransparency</a></td>
    <td>Asks for the tracking permission, which Meta requires.</td>
  </tr>
  <tr>
    <td><a href="https://developer.apple.com/documentation/security/keychain-services">Keychain</a></td>
    <td>Stores the Instagram account's id securely.</td>
  </tr>
  <tr>
    <td>Local store</td>
    <td><a href="https://developer.apple.com/documentation/foundation/userdefaults">UserDefaults</a></td>
    <td>Saves the settings.</td>
  </tr>
  <tr>
    <th rowspan="2">Meta</th>
    <td><picture><source media="(prefers-color-scheme: dark)" srcset="docs/tags/library-dark.svg"><img src="docs/tags/library-light.svg" alt="Library"></picture></td>
    <td>Services</td>
    <td><a href="https://github.com/facebook/facebook-ios-sdk">Facebook SDK</a></td>
    <td>Logs the user in with Facebook.</td>
  </tr>
  <tr>
    <td><picture><source media="(prefers-color-scheme: dark)" srcset="docs/tags/external-dark.svg"><img src="docs/tags/external-light.svg" alt="External"></picture></td>
    <td>Web API</td>
    <td><a href="https://developers.facebook.com/docs/graph-api/">Meta Graph API</a></td>
    <td>Provides the posts and stats.</td>
  </tr>
</table>

</details>

<details>
<summary><b>Architecture alternatives</b></summary>

- **MVC:** the Notebook began this way, with the logic and the navigation inside the view controllers.
- **MVVM without coordinators:** fewer parts. The coordinators are inspired by bigger apps, to showcase complex navigation.
- **TCA** (The Composable Architecture): one store for the whole app, but the Repository already shares the data between screens.
- **VIPER:** five parts for every screen. The ViewModel and the Coordinator do the same job with fewer.
- **Clean Architecture:** an extra layer between the ViewModels and the data, which would mostly pass calls along.

</details>

<details>
<summary><b>Example workflow: saving a hashtag</b></summary>

1. The **App** starts the first **Coordinator**, which shows the list of themes.
2. The user taps "#". The **View** tells its **ViewModel**, which asks the **Coordinator** to open the search.
3. The **Coordinator** checks the login with the **Services**, then opens the search.
4. The user types a hashtag. The **ViewModel** asks the **Services** for the top posts, which come from the **Web API**.
5. The **Domain** rules find the hashtags those posts use most.
6. The user picks a theme. The **Repository** saves the hashtags in the **Local store**.

</details>

## Technical choices

### UIKit and SwiftUI

The app is a hybrid: some screens are made with UIKit, others with SwiftUI.

- **How:** `UIHostingController` shows the SwiftUI screens inside UIKit. `UIHostingConfiguration` does the same for smaller pieces, e.g. the cells of a list.
- **Updates:** a SwiftUI screen redraws when its data changes. That data is usually in an `@Observable` ViewModel. A UIKit screen updates itself, e.g. when its ViewModel calls it back.

### Concurrency

- **`async/await`:** the app stays responsive during a long task, e.g. a call to Instagram.
- **Continuations:** make older callback code work with `async/await`, e.g. the Facebook login.
- **`@MainActor`:** keeps screen updates on the main thread.
- **Swift 6:** the compiler rejects code where two threads could change the same data at once.

### Dependency injection

An object receives what it needs, instead of creating it.

- **How:** the **App** layer creates the shared services and repositories. The **Coordinators** pass them to the **ViewModels**. They also create the services that only one **ViewModel** uses, e.g. the login service.
- **Why:** the screens share the same data. Thanks to protocols, tests can replace a real service with a fake one.

## Tests

- **Unit tests (Swift Testing):** logic, navigation and saved data, without the internet.
- **Snapshot tests (XCTest):** a few views, in light and dark mode.
- **UI tests (XCTest):** the main screens, with sample data. They also run Apple's accessibility audit, without its contrast check on a few screens.
- **CI:** GitHub Actions runs SwiftLint and the tests when the code changes.

## Accessibility

**Grade: 2/3.** Every WCAG 2.1 AA criterion reviewed on December 29, 2026, one still open.

**To reach 3/3:** let VoiceOver reach search in the edit screen, left out for now to keep typing simple.

## Privacy

- Themes, settings and screenshots stay on the iPhone.
- You pick photos in Apple's photo picker. The app only sees the ones you choose.
- After the Facebook login, data goes to Meta only. Facebook's usage logging and advertising identifier are turned off.
- Meta requires the tracking permission to send the stats. [Why, and the options weighed](docs/CONNECTED_INSIGHTS_ATT.md).

## Build & run

Requires Xcode 26 or later.

```sh
git clone https://github.com/A-bv/PackTags.git
cd PackTags
cp Secrets.xcconfig.template Secrets.xcconfig   # placeholder is enough to build
open PackTags.xcodeproj                          # SPM resolves packages on open
```

The notebook works right away. Analytics and Smart Hashtags also need your own Facebook app's credentials in `Secrets.xcconfig`, and a Creator or Business Instagram account.

Press **⌘R** to run the **PackTags** scheme and **⌘U** to run the tests, or from the terminal:

```sh
xcodebuild test -scheme PackTags \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max'
```

Keep this simulator: the snapshot tests fail on any other.

## Author

Built and maintained by [A-bv](https://github.com/A-bv) · [LinkedIn](https://www.linkedin.com/in/bba4).

## License

A personal, closed-source app. The source is public for portfolio review and is not licensed for reuse.
