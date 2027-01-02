# Changelog

## Unreleased

- Each identifier passed to `Widgets::update()` now keeps its own content. Before, Android and iOS stored
  one snapshot, so every placed widget showed the last update whatever its identifier. The user picks
  which identifier a placed widget shows: on Android in a configuration screen (when the widget is placed
  on Android 8 to 11, and from the widget's settings on Android 12 and later); on iOS 17 and later the
  gallery adds a second PAM Native widget whose content is chosen with "Edit Widget". The existing
  widget, placed ones included, still shows the most recent update (as does an Android widget without
  a choice); the content stored by 0.2.x shows until the first update.
- iOS: the widget extension found its app group by removing every `.widgets` from its bundle ID, so an
  application ID such as `com.acme.widgets.app` read the wrong group and the widget stayed empty. Only
  the final `.widgets` is removed now.
- At most 32 identifiers are kept; publishing a 33rd drops the content of the least recently updated one.

## 0.2.2 - 2026-12-15

- iOS: privacy manifests for the app target and the `PamWidgets` extension (App Group defaults): `UserDefaults` `1C8F.1` in `ios/Resources` and `ios/WidgetExtensionResources`. Reading or writing an App Group
  suite is a required reason API that the app's own manifest does not cover (its `CA92.1` is for the
  app's own defaults), and an app extension needs its own `PrivacyInfo.xcprivacy`; without them App
  Store Connect rejects the upload (ITMS-91053). `tests/privacy-manifests.php` checks every bundle the
  plugin adds against the required reason APIs its Swift calls.

## 0.1.2 - 2026-08-24

- Expand the plugin contract through the complete pre-1.0 PAM Native line.

## 0.1.1 - 2026-08-24

- Certify PAM Native 0.9.1 while preserving the supported 0.8 line.

## 0.1.0 - 2026-08-01

- Initial public release of the documented PAM Native package contract.
- Add bounded input validation, sequential integer protocol enums, automated
  package tests, and PHP 8.4/8.5 continuous integration.
