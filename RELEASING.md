# Releasing

Releases go to pub.dev as [`partnero`](https://pub.dev/packages/partnero). Pushing a `v` tag runs `.github/workflows/release.yml`, which tests the package and publishes it.

## One-time setup

1. Create a [verified publisher](https://dart.dev/tools/pub/verified-publishers) for `partnero.com` on pub.dev.
2. Publish the first version by hand, since automated publishing can only be turned on for a package that exists:

   ```bash
   flutter pub publish
   ```

   Then transfer the package to the `partnero.com` publisher on its **Admin** tab.
3. On the same tab, enable **Automated publishing** from GitHub Actions: repository `partnero/partnero-flutter`, tag pattern `v{{version}}`, and require the GitHub environment `pub.dev`.
4. In the repository settings, create the `pub.dev` environment. Limit it to tags matching `v*`.

## Each release

1. If the native SDKs have a new release, update them:
   - Android: the `com.partnero:partnero-android` version in `android/build.gradle.kts`
   - iOS: `scripts/sync-swift-sdk.sh NEW_TAG`
2. Set `version` in `pubspec.yaml`, `ios/partnero.podspec` and `android/build.gradle.kts`, add a `CHANGELOG.md` entry, and merge. The release fails if the tag doesn't match all three.
3. Tag the merge commit and push the tag:

   ```bash
   git tag v0.1.0
   git push origin v0.1.0
   ```

## Development

Clone the repository into a directory named `partnero`. With Swift Package Manager, Xcode can't resolve the example app's dependencies if the plugin directory has a different name.

The Dart API is in `lib/src/partnero.dart`. The platform interface is defined in `pigeon/messages.dart`; after changing it, regenerate the Dart, Kotlin and Swift code:

```bash
dart run pigeon --input pigeon/messages.dart
```

`ios/partnero/Sources/partnero/Partnero` is the [Partnero Swift SDK](https://github.com/partnero/partnero-swift), copied from the tag in its `VERSION` file. CocoaPods trunk no longer accepts new pods, so the SDK is compiled into the plugin for both Swift Package Manager and CocoaPods. Never edit it by hand: release the Swift SDK, then run `scripts/sync-swift-sdk.sh NEW_TAG`. CI fails if the copy differs from the pinned tag.
