import 'package:flutter/services.dart';
import 'package:meta/meta.dart';

import 'messages.g.dart';
import 'partnero_exception.dart';
import 'version.dart';

/// What a code is matched against. [auto] tries partner link keys and promotion codes.
enum CodeType {
  auto('auto'),
  link('link'),
  promotionCode('promotion_code');

  const CodeType(this.value);

  final String value;
}

enum ClaimStatus {
  /// The user is now attributed to the code's partner.
  claimed,

  /// The user was already attributed, possibly to a different partner. Nothing changed.
  alreadyClaimed,
}

class ClaimResult {
  const ClaimResult({required this.status, required this.appUserId});

  final ClaimStatus status;
  final String appUserId;

  @override
  bool operator ==(Object other) => other is ClaimResult && other.status == status && other.appUserId == appUserId;

  @override
  int get hashCode => Object.hash(status, appUserId);

  @override
  String toString() => 'ClaimResult(${status.name}, $appUserId)';
}

/// Claims Partnero referral codes from a Flutter app.
///
/// Only the program's Program ID is used. Never put your Partnero API key in an app.
abstract final class Partnero {
  /// The RevenueCat subscriber attribute Partnero reads when a purchase has no claimed customer.
  static const revenueCatCodeAttribute = 'partnero_code';

  static final _baseUrl = RegExp(r'^https?://[^\s/?#]+(/[^\s?#]*)?$', caseSensitive: false);

  static PartneroHostApi _api = PartneroHostApi();

  @visibleForTesting
  static set api(PartneroHostApi api) => _api = api;

  /// Call once at launch, before any claim. Records the first launch date the first time it runs.
  ///
  /// [programId] is the program's Program ID, shown on its Integration page in Partnero. [baseUrl] overrides
  /// `https://app.partnero.com`, for example for staging. [referralParameter] is the query parameter that holds
  /// the code in your own referral links; Partnero app links are read either way.
  static Future<void> configure({required String programId, String? baseUrl, String referralParameter = 'aff'}) async {
    if (baseUrl != null && !_baseUrl.hasMatch(baseUrl)) {
      throw const PartneroException(
        PartneroErrorCode.invalidInput,
        'The base URL is blank or not valid.',
        field: PartneroErrorField.baseUrl,
      );
    }

    return _call(() => _api.configure(programId, baseUrl, referralParameter, 'partnero-flutter/$version'));
  }

  /// Attributes [appUserId] to the partner who owns [code], a partner's referral link key or promotion code.
  ///
  /// Use the same ID your purchases are reported under, such as RevenueCat's app user ID once the user is
  /// identified. Anonymous RevenueCat IDs are rejected, because they change on reinstall.
  ///
  /// Pass [clickId] when the code came from a Partnero app link, so the customer is tied to the partner's click.
  /// The click is ignored if it belongs to a different partner than the code.
  ///
  /// Throws [PartneroException].
  static Future<ClaimResult> claim({
    required String code,
    required String appUserId,
    CodeType codeType = CodeType.auto,
    String? clickId,
  }) async {
    return _result(await _call(() => _api.claim(code, clickId, appUserId, codeType.value)));
  }

  /// Attributes [appUserId] to the partner whose app link was clicked, using the click ID alone.
  ///
  /// Throws [PartneroException].
  static Future<ClaimResult> claimClick({required String clickId, required String appUserId}) async {
    return _result(await _call(() => _api.claim(null, clickId, appUserId, CodeType.auto.value)));
  }

  /// Claims the code and click ID in a referral or deep link. Returns `null` without calling Partnero when the
  /// link has neither.
  ///
  /// Throws [PartneroException].
  static Future<ClaimResult?> claimUrl({required Uri url, required String appUserId}) async {
    final result = await _call(() => _api.claimUrl(url.toString(), appUserId));

    return result == null ? null : _result(result);
  }

  /// Android only. Claims the code and click ID from the Google Play install referrer, for users who installed
  /// through a partner's app link or Play Store link. Runs once per install; later calls return `null` without a
  /// request. Always returns `null` on iOS.
  ///
  /// Call it after sign-in, once [appUserId] is known. A rate limit, server error or network failure leaves it to
  /// try again on the next call. Any other refusal, such as an unknown code, is final.
  static Future<ClaimResult?> claimFromInstallReferrer({required String appUserId}) async {
    final result = await _call(() => _api.claimFromInstallReferrer(appUserId));

    return result == null ? null : _result(result);
  }

  /// The code in a referral or deep link, or `null` when it has none.
  ///
  /// Throws [PartneroException] when [configure] has not been called.
  static Future<String?> codeFromUrl(Uri url) => _call(() => _api.codeFromUrl(url.toString()));

  /// The click ID in a Partnero app link, or `null` when it has none.
  ///
  /// Throws [PartneroException] when [configure] has not been called.
  static Future<String?> clickIdFromUrl(Uri url) => _call(() => _api.clickIdFromUrl(url.toString()));

  /// Subscriber attributes for RevenueCat, so a purchase is still attributed if the claim never reached Partnero.
  ///
  /// ```dart
  /// await Purchases.setAttributes(Partnero.revenueCatAttributes(code));
  /// ```
  static Map<String, String> revenueCatAttributes(String code) {
    final trimmed = code.trim();

    return trimmed.isEmpty ? const {} : {revenueCatCodeAttribute: trimmed};
  }

  static Future<T> _call<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (error) {
      throw PartneroException.fromPlatformException(error) ?? error;
    }
  }

  static ClaimResult _result(ClaimResultMessage message) => ClaimResult(
    status: message.status == 'claimed' ? ClaimStatus.claimed : ClaimStatus.alreadyClaimed,
    appUserId: message.appUserId,
  );
}
