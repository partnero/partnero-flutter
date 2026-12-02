import 'package:flutter/services.dart';

/// Why Partnero refused a claim, or why it was never sent.
enum PartneroErrorCode {
  /// [Partnero.configure] has not been called.
  notConfigured('not_configured'),

  /// A value was blank or malformed. [PartneroException.field] says which one.
  invalidInput('invalid_input'),

  /// No active code or click matches, or mobile claims are turned off for the program.
  codeNotFound('code_not_found'),

  /// The code matches more than one partner (pass a `codeType`), or the program's claim window has closed.
  codeConflict('code_conflict'),

  /// Too many claims from this network for the program. Try again in a minute.
  rateLimited('rate_limited'),

  /// The request did not reach Partnero or no response came back.
  network('network'),

  /// Any other response from Partnero. [PartneroException.status] is the HTTP status.
  server('server');

  const PartneroErrorCode(this.platformCode);

  final String platformCode;
}

/// The value [PartneroErrorCode.invalidInput] is about.
enum PartneroErrorField {
  programId,
  baseUrl,
  referralParameter,
  code,
  clickId,
  appUserId,
  codeType,
  firstSeenAt,
  platform,

  /// Partnero rejected the request without naming a field.
  request,
}

class PartneroException implements Exception {
  const PartneroException(this.code, this.message, {this.field, this.status});

  final PartneroErrorCode code;
  final String message;

  /// Set for [PartneroErrorCode.invalidInput].
  final PartneroErrorField? field;

  /// Set for [PartneroErrorCode.server].
  final int? status;

  /// The [PartneroException] for a refusal reported by the native SDK, or `null` for any other error.
  static PartneroException? fromPlatformException(PlatformException error) {
    final code = PartneroErrorCode.values.where((value) => value.platformCode == error.code).firstOrNull;
    if (code == null) {
      return null;
    }

    final details = error.details;
    final field = details is Map ? details['field'] : null;
    final status = details is Map ? details['status'] : null;

    return PartneroException(
      code,
      error.message ?? code.platformCode,
      field: PartneroErrorField.values.where((value) => value.name == field).firstOrNull,
      status: status is int ? status : null,
    );
  }

  @override
  String toString() => 'PartneroException(${code.platformCode}): $message';
}
