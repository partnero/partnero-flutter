import 'package:pigeon/pigeon.dart';

// The interface between Dart and the native Partnero SDKs. After editing, run
//   dart run pigeon --input pigeon/messages.dart

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'partnero',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/com/partnero/flutter/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.partnero.flutter'),
    swiftOut: 'ios/partnero/Sources/partnero/Messages.g.swift',
  ),
)
class ClaimResultMessage {
  ClaimResultMessage({required this.status, required this.appUserId});

  /// `claimed` or `already_claimed`.
  String status;
  String appUserId;
}

/// Refusals are reported as platform errors whose code is a `PartneroErrorCode` name in snake case, with
/// `{"field": ...}` or `{"status": ...}` as details.
@HostApi()
abstract class PartneroHostApi {
  /// [wrapper] is `partnero-flutter/VERSION`, added to the native SDK's User-Agent.
  void configure(String programId, String? baseUrl, String referralParameter, String wrapper);

  @async
  ClaimResultMessage claim(String? code, String? clickId, String appUserId, String codeType);

  @async
  ClaimResultMessage? claimUrl(String url, String appUserId);

  @async
  ClaimResultMessage? claimFromInstallReferrer(String appUserId);

  String? codeFromUrl(String url);

  String? clickIdFromUrl(String url);
}
