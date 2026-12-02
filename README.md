# Partnero for Flutter

Attribute Flutter app users to your [Partnero](https://www.partnero.com) partners. When a user enters a partner's code, opens a partner's app link or installs the app through one, the plugin claims them for that partner. Their in-app purchases then earn the partner commission, recorded by Partnero's RevenueCat integration or by your backend.

- Flutter 3.44+, iOS 15+, Android 7.0 (API 24)+
- A thin wrapper around the [Swift](https://github.com/partnero/partnero-swift) and [Android](https://github.com/partnero/partnero-kotlin) SDKs. No analytics and no background work.
- Works with Swift Package Manager and CocoaPods
- Uses only your program's **Program ID**. Never put your Partnero API key in an app.

## Before you start

In Partnero, open your program's **Program settings** and turn on **Enable mobile app claims** in the **Tracking for mobile apps** section. Until then, every claim fails with `PartneroErrorCode.codeNotFound`. The same section has an optional claim window, in days after the app's first launch, and the app link settings.

Copy your **Program ID** from the program's **Integration** page in Partnero. It's the same ID as in your PartneroJS snippet.

## Install

```sh
flutter pub add partnero
```

## Configure

Call `configure` once at launch, before any claim:

```dart
import 'package:partnero/partnero.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Partnero.configure(programId: 'YOUR_PROGRAM_ID');
  runApp(const MyApp());
}
```

The first call records the date the app was first opened on this device. If the program has a claim window, Partnero rejects claims made more than that many days after it.

Affiliate referral links use `?aff=` by default. If yours use another parameter, such as `?ref=DANIEL20`, pass `referralParameter: 'ref'`. Pass `baseUrl` only to point at a staging server.

## Claim a code

Pass the code the user entered, and the ID your purchases are reported under:

```dart
try {
  final result = await Partnero.claim(code: 'DANIEL20', appUserId: user.id);

  // result.status is ClaimStatus.claimed (attributed to the code's partner)
  // or ClaimStatus.alreadyClaimed (was attributed already; nothing changed)
} on PartneroException catch (e) {
  if (e.code == PartneroErrorCode.codeNotFound) {
    // show "That code isn't valid"
  } else {
    // network or server error; let the user try again
  }
}
```

A user can only be claimed once. Claiming again, with any code, returns `ClaimStatus.alreadyClaimed`.

The app user ID must be an email address, or letters, numbers, `-`, `_` and `.`. With RevenueCat, claim after `Purchases.logIn(...)`: anonymous IDs such as `$RCAnonymousID:…` are rejected, because they change when the app is reinstalled.

If a code is used as both a partner's link key and a promotion code, say which one the user entered:

```dart
await Partnero.claim(code: 'DANIEL20', appUserId: user.id, codeType: CodeType.promotionCode);
```

Without it, a code that matches two different partners fails with `PartneroErrorCode.codeConflict`.

## Claim from a link

When the app opens from a referral link, such as a universal link, an App Link or a custom URL scheme, pass the `Uri` on. With the [app_links](https://pub.dev/packages/app_links) package:

```dart
AppLinks().uriLinkStream.listen((url) {
  Partnero.claimUrl(url: url, appUserId: user.id).ignore();
});
```

The code is read from the link's query string: `partnero_code` from a Partnero app link, otherwise your referral parameter, such as `https://example.com/?aff=DANIEL20`. The click ID is read from `partnero_click`. `claimUrl` returns `null` without calling Partnero when the link has neither.

If the user isn't signed in yet, store the code and click ID, and claim them after sign-in:

```dart
final code = await Partnero.codeFromUrl(url);
final clickId = await Partnero.clickIdFromUrl(url);

// after sign-in
if (code != null) {
  await Partnero.claim(code: code, appUserId: user.id, clickId: clickId);
} else if (clickId != null) {
  await Partnero.claimClick(clickId: clickId, appUserId: user.id);
}
```

## App links

Each partner gets an app link in their Partnero portal, such as `https://app.partnero.com/a/YOUR_PROGRAM_ID/DANIEL20`, or `https://go.yourbrand.com/a/DANIEL20` on your own tracking domain. Opening it counts a click for the partner, then opens your app.

In the **Tracking for mobile apps** section, turn on **Enable app links** and set **Deep link** to a link your app handles, with `{code}` and `{click_id}` where Partnero should put them:

```
myapp://claim?partnero_code={code}&partnero_click={click_id}
```

It can also be an AppsFlyer, Branch or Adjust link, so the code survives an install. Pass the link your app receives to `claimUrl`, or the click ID from the provider's callback to `claimClick`.

## Claim from a Google Play install

Partnero app links without a deep link send Android users to Google Play with the code and click ID in the install referrer. Partners can also share a Google Play link that carries their code in the `referrer` parameter, URL-encoded:

```
https://play.google.com/store/apps/details?id=com.example.app&referrer=aff%3DDANIEL20
```

After sign-in, once the app user ID is known:

```dart
await Partnero.claimFromInstallReferrer(appUserId: user.id);
```

It reads the referrer Google Play recorded for this install and claims its code and click ID. It runs once per install: after that, and for installs without a referrer, it returns `null` without calling Partnero. If Google Play can't be reached, or the claim fails with a rate limit, a server error or a network error, the next call tries again. Any other refusal, such as an unknown code, is final for that install, so turn on mobile app claims before you release.

On iOS it always returns `null`, so you can call it on both platforms.

## RevenueCat

In Partnero, connect RevenueCat under **Payment processors** on your program's **Integration** page, so purchases, renewals and refunds are recorded automatically.

Also store the code as a subscriber attribute. If a claim never reaches Partnero, for example because the device was offline, the first purchase still finds the partner. This also needs **Enable mobile app claims** turned on.

```dart
await Purchases.setAttributes(Partnero.revenueCatAttributes('DANIEL20'));
```

## Errors

Refusals throw a `PartneroException`. Its `code` is one of:

| `code` | Meaning |
| --- | --- |
| `notConfigured` | `configure` hasn't been called |
| `invalidInput` | A blank or malformed value. `field` says which one, such as `code`, `clickId`, `appUserId` or `programId`. Checked before any request when possible. |
| `codeNotFound` | No active code or click matches, or mobile claims are off for the program |
| `codeConflict` | The code matches more than one partner (pass a `codeType`), or the program's claim window has closed for this install |
| `rateLimited` | More than 30 claims a minute from one network for the program. Try again in a minute. |
| `network` | The request didn't reach Partnero |
| `server` | Any other response. `status` is the HTTP status. |

The plugin never retries on its own: your app decides whether and when to try again.

## Privacy

The plugin sends Partnero the code, the app link's click ID when there is one, the app user ID, the platform and the first launch date, and nothing else. It stores the first launch date (in `UserDefaults` on iOS and `SharedPreferences` on Android) and, on Android, whether the install referrer was claimed. It doesn't read device identifiers or track users across apps or websites. The iOS privacy manifest declares the app user ID and the `UserDefaults` use.

List the user ID as collected for **App Functionality** in your App Store privacy details and Google Play **Data safety** form if you don't already.

## Example app

`example/` claims typed codes, `partnerodemo://claim?partnero_code=CODE&partnero_click=CLICK_ID` links and, on Android, the install referrer:

```sh
cd example
flutter run
```

## License

MIT
