# PackTags

**An iOS app that helps you grow your Instagram engagement with better hashtags and clear stats.**

[![CI](https://github.com/A-bv/PackTags/actions/workflows/ci.yml/badge.svg)](https://github.com/A-bv/PackTags/actions/workflows/ci.yml)
[![UI tests](https://github.com/A-bv/PackTags/actions/workflows/ui-tests.yml/badge.svg)](https://github.com/A-bv/PackTags/actions/workflows/ui-tests.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-007AFF?logo=apple&logoColor=white)
![UIKit + SwiftUI](https://img.shields.io/badge/UI-UIKit%20%2B%20SwiftUI-8E44AD)
![App Store](https://img.shields.io/badge/App%20Store-shipped%20(temporarily%20removed)-lightgrey)

<p align="center">
  <a href="docs/screenshots/themes.png"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/themes-dark.png"><img src="docs/screenshots/themes.png" width="160" alt="The theme list: a grid of cards, each with a cover picture, the theme's name and its number of hashtags"></picture></a>
  <a href="docs/screenshots/pack.png"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/pack-dark.png"><img src="docs/screenshots/pack.png" width="160" alt="The Animals theme: its cover picture above packs of 30 hashtags, each with a Copy button"></picture></a>
  <a href="docs/screenshots/editor.png"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/editor-dark.png"><img src="docs/screenshots/editor.png" width="160" alt="The hashtag editor in selection mode, with a few hashtags highlighted"></picture></a>
  <a href="docs/screenshots/analytics.png"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/analytics-dark.png"><img src="docs/screenshots/analytics.png" width="160" alt="Analytics: the latest post's engagement in a ring beside the average, the metric buttons, and a bar for each post"></picture></a>
  <a href="docs/screenshots/smart-hashtags.png"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/smart-hashtags-dark.png"><img src="docs/screenshots/smart-hashtags.png" width="160" alt="Smart Hashtags: the hashtags used most in the top posts of a search, ready to pick and copy"></picture></a>
  <br>
  <sub><a href="docs/DESIGN.md">Design: mockups and color study</a></sub>
</p>

## About

PackTags started with an observation: mixing hashtags in a certain way seemed to make posts perform better. At first everything was done manually in a notebook, so it became a small automated script on a laptop. The app came after so it could be used from anywhere.

The app saw many changes, its first version was UIKit draft, used with storyboards and ran on the iPhone 5. But as progress went further, it evolved with newer advances. It became an hybrid app by adopted SwiftUI and later on, the app was rebuilt with coordinators, using latest tech such as Swift 6, following latest app development best practices.

The app is also on [Instagram](https://instagram.com/packtags.app).

## Features

- **Notebook:** shuffle your hashtags into packs and copy one in a tap, even offline.
- **Analytics:** spot the posts that beat your average in engagement, reach and views.
- **Smart Hashtags:** find the hashtags behind the top posts.

Analytics and Smart Hashtags use Instagram's official API.

## Architecture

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

MVVM-C stands for **Model** (the data), **View** (what the user sees), **ViewModel** (the logic behind a screen) and **Coordinator** (the navigation between screens).

<details>
<summary><b>Built with</b></summary>

| Part | Name | Used for | From |
| --- | --- | --- | --- |
| Views | [TapTagKit](https://github.com/A-bv/TapTagKit) | hashtags the user can tap | Custom |
| Views | [TableViewControllerCoverKit](https://github.com/A-bv/TableViewControllerCoverKit) | a list over a cover picture | Custom |
| Design system | [NeumorphicSwiftUI](https://github.com/A-bv/NeumorphicSwiftUI) | raised and pressed shapes | Custom |
| Services | [ConnectedInsights](https://github.com/A-bv/ConnectedInsights) | the calls to Instagram, without the Facebook SDK | Custom |
| App | [MetricKit](https://developer.apple.com/documentation/metrickit) | performance reports | Apple |
| Coordinators | [StoreKit](https://developer.apple.com/documentation/storekit) | the review prompt | Apple |
| Views | [Vision](https://developer.apple.com/documentation/vision) | reading the text of a screenshot | Apple |
| Views | [PhotosUI](https://developer.apple.com/documentation/photosui) | picking a photo | Apple |
| Views | [SafariServices](https://developer.apple.com/documentation/safariservices) | web pages inside the app | Apple |
| Views | [MessageUI](https://developer.apple.com/documentation/messageui) | the support email | Apple |
| Views | [Network](https://developer.apple.com/documentation/network) | noticing a lost connection | Apple |
| Services | [Keychain](https://developer.apple.com/documentation/security/keychain-services) | the Instagram account id | Apple |
| Services | [Facebook SDK](https://github.com/facebook/facebook-ios-sdk) | the login | Meta |
| Services | [AppTrackingTransparency](https://developer.apple.com/documentation/apptrackingtransparency) | the tracking permission | Apple |
| Local store | [UserDefaults](https://developer.apple.com/documentation/foundation/userdefaults) | the settings | Apple |
| Web API | [Meta Graph API](https://developers.facebook.com/docs/graph-api/) | the data itself | Meta |

</details>

<details>
<summary><b>Architecture alternatives</b></summary>

- **MVC:** simpler, but logic and navigation pile up in the view controllers.
- **MVVM without coordinators:** fewer parts, but each screen has to know which one comes next.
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

- **How:** `UIHostingController` shows the SwiftUI screens inside UIKit. `UIHostingConfiguration` does the same for the cells of a list or a grid.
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

**Grade: 2/3.** Every WCAG 2.1 AA criterion reviewed on December 27, 2026, four still open.

**To reach 3/3:** let the app rotate, keep the top of a theme's page visible while scrolling, let VoiceOver read the notebook and choose single hashtags, then listen to the app with VoiceOver.

## Privacy

- Themes, settings and screenshots stay on the iPhone.
- You pick photos in Apple's photo picker. The app only sees the ones you choose.
- After the Facebook login, data goes to Meta only. Facebook's usage logging and advertising identifier are turned off.
- Meta requires the tracking permission to send the stats. [Why, and the options weighed](docs/CONNECTED_INSIGHTS_ATT.md).

## Build & run

Requires Xcode 26.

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
