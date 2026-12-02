import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partnero/partnero.dart';
import 'package:partnero/src/messages.g.dart';
import 'package:partnero/src/partnero.dart' as internal;
import 'package:partnero/src/version.dart';

const wrapper = 'partnero-flutter/$version';

void main() {
  late FakeHostApi api;

  setUp(() {
    api = FakeHostApi();
    internal.Partnero.api = api;
  });

  group('configure', () {
    test('passes the options with defaults', () async {
      await Partnero.configure(programId: 'PROGRAM');

      expect(api.calls, [
        ['configure', 'PROGRAM', null, 'aff', wrapper],
      ]);
    });

    test('passes a base URL and referral parameter', () async {
      await Partnero.configure(programId: 'PROGRAM', baseUrl: 'https://staging.example.com', referralParameter: 'ref');

      expect(api.calls, [
        ['configure', 'PROGRAM', 'https://staging.example.com', 'ref', wrapper],
      ]);
    });

    for (final baseUrl in [
      'staging',
      'https://staging.example.com ',
      'https://staging example.com',
      'https://staging.example.com?x=1',
    ]) {
      test('rejects the base URL "$baseUrl"', () async {
        await expectLater(
          Partnero.configure(programId: 'PROGRAM', baseUrl: baseUrl),
          throwsA(
            isA<PartneroException>()
                .having((e) => e.code, 'code', PartneroErrorCode.invalidInput)
                .having((e) => e.field, 'field', PartneroErrorField.baseUrl),
          ),
        );
        expect(api.calls, isEmpty);
      });
    }

    test('names this package and its version for the User-Agent', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();

      expect(RegExp(r'^version: (\S+)$', multiLine: true).firstMatch(pubspec)?.group(1), version);
    });

    test('accepts a base URL with a path', () async {
      await Partnero.configure(programId: 'PROGRAM', baseUrl: 'http://localhost:8080/partnero/');

      expect(api.calls, [
        ['configure', 'PROGRAM', 'http://localhost:8080/partnero/', 'aff', wrapper],
      ]);
    });
  });

  group('claim', () {
    test('claims a code', () async {
      api.claimResult = ClaimResultMessage(status: 'claimed', appUserId: 'u1');

      final result = await Partnero.claim(code: 'DANIEL20', appUserId: 'u1');

      expect(result, const ClaimResult(status: ClaimStatus.claimed, appUserId: 'u1'));
      expect(api.calls, [
        ['claim', 'DANIEL20', null, 'u1', 'auto'],
      ]);
    });

    test('passes the code type and click ID', () async {
      api.claimResult = ClaimResultMessage(status: 'already_claimed', appUserId: 'u1');

      final result = await Partnero.claim(
        code: 'DANIEL20',
        appUserId: 'u1',
        codeType: CodeType.promotionCode,
        clickId: 'AbC123',
      );

      expect(result.status, ClaimStatus.alreadyClaimed);
      expect(api.calls, [
        ['claim', 'DANIEL20', 'AbC123', 'u1', 'promotion_code'],
      ]);
    });

    test('claims a click ID alone', () async {
      api.claimResult = ClaimResultMessage(status: 'claimed', appUserId: 'u1');

      await Partnero.claimClick(clickId: 'AbC123', appUserId: 'u1');

      expect(api.calls, [
        ['claim', null, 'AbC123', 'u1', 'auto'],
      ]);
    });

    test('turns native refusals into PartneroException', () async {
      api.error = PlatformException(
        code: 'invalid_input',
        message: 'The appUserId is blank or not valid.',
        details: {'field': 'appUserId'},
      );

      await expectLater(
        Partnero.claim(code: 'DANIEL20', appUserId: ''),
        throwsA(
          isA<PartneroException>()
              .having((e) => e.code, 'code', PartneroErrorCode.invalidInput)
              .having((e) => e.field, 'field', PartneroErrorField.appUserId)
              .having((e) => e.message, 'message', 'The appUserId is blank or not valid.'),
        ),
      );
    });

    test('keeps the HTTP status of server errors', () async {
      api.error = PlatformException(code: 'server', message: 'HTTP 503', details: {'status': 503});

      await expectLater(
        Partnero.claim(code: 'DANIEL20', appUserId: 'u1'),
        throwsA(
          isA<PartneroException>()
              .having((e) => e.code, 'code', PartneroErrorCode.server)
              .having((e) => e.status, 'status', 503),
        ),
      );
    });

    test('passes other platform errors through unchanged', () async {
      api.error = PlatformException(code: 'channel-error');

      await expectLater(
        Partnero.claim(code: 'DANIEL20', appUserId: 'u1'),
        throwsA(isA<PlatformException>().having((e) => e.code, 'code', 'channel-error')),
      );
    });
  });

  group('links', () {
    test('claims a URL', () async {
      api.claimResult = ClaimResultMessage(status: 'claimed', appUserId: 'u1');

      final result = await Partnero.claimUrl(url: Uri.parse('myapp://claim?partnero_code=DANIEL20'), appUserId: 'u1');

      expect(result?.status, ClaimStatus.claimed);
      expect(api.calls, [
        ['claimUrl', 'myapp://claim?partnero_code=DANIEL20', 'u1'],
      ]);
    });

    test('returns null for a URL without a code', () async {
      api.claimResult = null;

      expect(await Partnero.claimUrl(url: Uri.parse('myapp://home'), appUserId: 'u1'), isNull);
    });

    test('reads the code and click ID', () async {
      api.code = 'DANIEL20';

      expect(await Partnero.codeFromUrl(Uri.parse('myapp://x')), 'DANIEL20');
      expect(await Partnero.clickIdFromUrl(Uri.parse('myapp://x')), isNull);
    });

    test('claims the install referrer', () async {
      api.claimResult = null;

      expect(await Partnero.claimFromInstallReferrer(appUserId: 'u1'), isNull);
      expect(api.calls, [
        ['claimFromInstallReferrer', 'u1'],
      ]);
    });
  });

  group('revenueCatAttributes', () {
    test('returns the code attribute', () {
      expect(Partnero.revenueCatAttributes(' DANIEL20 '), {'partnero_code': 'DANIEL20'});
    });

    test('returns nothing for a blank code', () {
      expect(Partnero.revenueCatAttributes('  '), isEmpty);
    });
  });
}

class FakeHostApi implements PartneroHostApi {
  final calls = <List<Object?>>[];
  ClaimResultMessage? claimResult;
  String? code;
  PlatformException? error;

  Future<T> _answer<T>(List<Object?> call, T value) async {
    calls.add(call);
    if (error != null) {
      throw error!;
    }

    return value;
  }

  @override
  Future<void> configure(String programId, String? baseUrl, String referralParameter, String wrapper) =>
      _answer(['configure', programId, baseUrl, referralParameter, wrapper], null);

  @override
  Future<ClaimResultMessage> claim(String? code, String? clickId, String appUserId, String codeType) => _answer([
    'claim',
    code,
    clickId,
    appUserId,
    codeType,
  ], claimResult ?? ClaimResultMessage(status: 'claimed', appUserId: appUserId));

  @override
  Future<ClaimResultMessage?> claimUrl(String url, String appUserId) =>
      _answer(['claimUrl', url, appUserId], claimResult);

  @override
  Future<ClaimResultMessage?> claimFromInstallReferrer(String appUserId) =>
      _answer(['claimFromInstallReferrer', appUserId], claimResult);

  @override
  Future<String?> codeFromUrl(String url) => _answer(['codeFromUrl', url], code);

  @override
  Future<String?> clickIdFromUrl(String url) => _answer(['clickIdFromUrl', url], null);

  @override
  // ignore: non_constant_identifier_names
  BinaryMessenger? get pigeonVar_binaryMessenger => null;

  @override
  // ignore: non_constant_identifier_names
  String get pigeonVar_messageChannelSuffix => '';
}
