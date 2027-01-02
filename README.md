<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/banner-dark.svg">
  <img src=".github/assets/banner-light.svg" width="880" alt="pam-native-widgets: Publish typed widget state to Android App Widgets and iOS WidgetKit from PHP.">
</picture>

**Put useful application state on the home screen.**<br>
Publish typed widget state and deep links to Android App Widgets and iOS WidgetKit without running the full application UI.

[![Packagist](https://img.shields.io/packagist/v/pushinbr/pam-native-widgets?label=packagist&color=f53003)](https://packagist.org/packages/pushinbr/pam-native-widgets)
[![Latest release](https://img.shields.io/github/v/release/push-in/pam-native-widgets?label=release&color=e3a008)](https://github.com/push-in/pam-native-widgets/releases/latest)
![PHP 8.5](https://img.shields.io/badge/php-8.5-777bb4)
[![CI](https://img.shields.io/github/actions/workflow/status/push-in/pam-native-widgets/ci.yml?branch=main&label=ci)](https://github.com/push-in/pam-native-widgets/actions/workflows/ci.yml)
[![License](https://img.shields.io/github/license/push-in/pam-native-widgets?color=1f6feb)](LICENSE)

[Install](#install) · [Quick example](#quick-example) · [Platforms](#platform-support) · [API](#api) · [Docs](#docs) · [Issues](https://github.com/push-in/pam-native-widgets/issues)

</div>

<a id="install"></a>
## <picture><img src=".github/assets/icons/terminal.svg" width="22" height="22" alt=""></picture> Install

Inside a PAM Native project, add only this capability:

```sh
pam composer require pushinbr/pam-native-widgets
pam doctor --fix
```

Autolinking creates the WidgetKit extension, shared entitlements, Android receiver, resources and native bridge. Use `pam packages` to inspect installed capabilities and `pam composer remove pushinbr/pam-native-widgets` to uninstall.

New to PAM? Create a project with `pam init my-app --template native` (see the [PAM Native overview](https://pamphp.com/native/overview/)).

<a id="quick-example"></a>
## <picture><img src=".github/assets/icons/code.svg" width="22" height="22" alt=""></picture> Quick example

```php
use Pam\Native\Widgets\WidgetContent;
use Pam\Native\Widgets\Widgets;

(new Widgets())->update(
    'account-summary',
    new WidgetContent(
        title: 'Available balance',
        subtitle: 'Updated just now',
        value: '$1,284.00',
        deepLink: 'myapp://account',
    ),
    static fn (bool $updated, ?string $error) => null,
);

(new Widgets())->update(
    'open-orders',
    new WidgetContent(title: 'Open orders', value: '7', deepLink: 'myapp://orders'),
    static fn (bool $updated, ?string $error) => null,
);
```

Each identifier keeps its own content. The user chooses which one a placed widget shows: on Android in the
configuration screen (shown when the widget is placed on Android 8 to 11, and from the widget's settings on
Android 12 and later). On iOS 17 and later the widget gallery has a second PAM Native widget whose content
is chosen with "Edit Widget"; the first one, as on iOS 16, shows the most recent update, and so does an
Android widget without a choice. The app keeps at most 32 identifiers; publishing another drops
the least recently updated one.

Widgets are not a background PHP runtime: prepare their display model in the app, then call `Widgets::update()`. State goes through process-safe shared storage; on iOS that is the app group `group.<application-id>.pam-native`, shared by the generated app and widget targets. Keep values small and non-sensitive because they can appear while the device is locked. The identifier is stable application metadata, not a per-device widget instance ID.

<a id="platform-support"></a>
## <picture><img src=".github/assets/icons/grid.svg" width="22" height="22" alt=""></picture> Platform support

| Platform | Support | Notes |
| --- | --- | --- |
| Android | API 26+ | App Widget receiver `PamWidgetProvider` and its configuration activity; no permissions declared |
| iOS | 16.0+ | WidgetKit, SwiftUI, App Intents (iOS 17+ configuration); generated `PamWidgets` extension and app group entitlement |
| PAM Native | 0.8.0 to < 2.0.0 | From `pam-native.plugin.json`; PHP 8.5+ |

**Privacy manifests.** The plugin ships a `PrivacyInfo.xcprivacy` for its code in the app target and one for its extension. They declare the App Group `UserDefaults` suite (`1C8F.1`) and every other required reason API the plugin calls, so App Store Connect accepts the upload without changes to the app's own manifest.

<a id="what-you-can-build"></a>
## <picture><img src=".github/assets/icons/sparkle.svg" width="22" height="22" alt=""></picture> What you can build

- Glanceable dashboards and status cards
- Shortcuts into high-value app actions
- Schedules, habits, finance and media widgets

| | |
| --- | --- |
| **Native path** | Android App Widgets · WidgetKit |
| **Application model** | Composer package + generated native integration |
| **Design rule** | Independent module; no feed, vertical or application template bundled |

<a id="api"></a>
## <picture><img src=".github/assets/icons/widgets.svg" width="22" height="22" alt=""></picture> API

| API | Responsibility |
| --- | --- |
| `Widgets::update(string $identifier, WidgetContent $content, Closure $complete)` | Publish bounded, process-safe widget state for one identifier (1 to 64 of `A-Z a-z 0-9 _ . -`, starting with a letter or digit); `$complete(bool $updated, ?string $error)` |
| `WidgetContent(title, subtitle, value, deepLink)` | Title (at most 128 bytes), subtitle (256), value (128) and an optional `scheme://` deep link (2048) |

Widget content is intentionally bounded; use deep links to open rich application screens.

<a id="production-checklist"></a>
## <picture><img src=".github/assets/icons/shield.svg" width="22" height="22" alt=""></picture> Production checklist

- Treat widgets as snapshots, not background PHP processes.
- Keep lock-screen-visible content small and non-sensitive.
- Use stable widget identifiers and valid deep links into named routes.
- Run `pam doctor`, `pam test`, and a signed release build on every supported platform.
- Exercise denial, cancellation, backgrounding, process restart and offline behavior before release.

<a id="troubleshooting"></a>
## <picture><img src=".github/assets/icons/bug.svg" width="22" height="22" alt=""></picture> Troubleshooting

- **iOS widget is empty:** verify the shared app group and extension signing. A widget configured with an identifier the app no longer publishes is empty too: choose another one.
- **Android widget is stale:** publish new state before requesting refresh.
- **A deep link opens the wrong screen:** validate it through the main app router.
- **Native integration is stale:** run `pam doctor --fix`, rebuild the native host, and inspect the first reported diagnostic.

Platform SDKs, credentials, entitlements, physical hardware and store configuration remain application responsibilities. Report security vulnerabilities through the repository security policy or GitHub private vulnerability reporting, not a public issue.

<a id="docs"></a>
## <picture><img src=".github/assets/icons/book.svg" width="22" height="22" alt=""></picture> Docs

- [PAM Native overview](https://pamphp.com/native/overview/)
- [Plugin and native capability model](https://pamphp.com/native/plugins/)
- [PAM documentation](https://pamphp.com/introduction/)
- [Changelog](CHANGELOG.md)
- [Report an issue](https://github.com/push-in/pam-native-widgets/issues)

<a id="pam-ecosystem"></a>
## <picture><img src=".github/assets/icons/plug.svg" width="22" height="22" alt=""></picture> Part of the PAM ecosystem

<p align="center"><picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/assets/pam-wordmark-dark.svg">
  <img src=".github/assets/pam-wordmark-light.svg" height="56" alt="PAM">
</picture></p>

PAM runs PHP natively on servers, desktops and phones. This repository is one piece of it.

| [**PAM**](https://github.com/push-in/pam) | [**PAM Desktop**](https://github.com/push-in/pam-desktop) | [**PAM Native**](https://github.com/push-in/pam-native) | [**Ecosystem**](https://github.com/push-in/pam#ecosystem) |
| --- | --- | --- | --- |
| the runtime and CLI | native desktop apps in PHP | native Android and iOS apps in PHP | every official package and plugin |

<sub>Docs: [pamphp.com](https://pamphp.com/introduction/) · [Issues](https://github.com/push-in/pam-native-widgets/issues)</sub>

<p align="center"><sub><a href="LICENSE">Apache License 2.0</a> · Made in Brazil by Pushin</sub></p>
