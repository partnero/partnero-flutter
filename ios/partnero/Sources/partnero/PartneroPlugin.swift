import Flutter
import Foundation

public class PartneroPlugin: NSObject, FlutterPlugin, PartneroHostApi {
  public static func register(with registrar: FlutterPluginRegistrar) {
    PartneroHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: PartneroPlugin())
  }

  func configure(programId: String, baseUrl: String?, referralParameter: String, wrapper: String) throws {
    let baseURL = baseUrl.flatMap(URL.init(string:))
    // A nil baseURL means production, so an unparseable override must fail instead.
    if baseUrl != nil && baseURL == nil {
      throw PigeonError(code: "invalid_input", message: "The base URL is blank or not valid.", details: ["field": "baseUrl"])
    }

    Partnero.configure(programId: programId, baseURL: baseURL, referralParameter: referralParameter, wrapper: wrapper)
  }

  func claim(code: String?, clickId: String?, appUserId: String, codeType: String) async throws -> ClaimResultMessage {
    try await refusals {
      guard let type = CodeType(rawValue: codeType) else {
        throw PartneroError.invalidInput(field: .codeType)
      }

      if let code {
        return message(try await Partnero.claim(code: code, appUserId: appUserId, codeType: type, clickId: clickId))
      }

      return message(try await Partnero.claim(clickId: clickId ?? "", appUserId: appUserId))
    }
  }

  func claimUrl(url: String, appUserId: String) async throws -> ClaimResultMessage? {
    try await refusals {
      guard let url = try parse(url) else {
        return nil
      }

      return try await Partnero.claim(url: url, appUserId: appUserId).map(message)
    }
  }

  func claimFromInstallReferrer(appUserId: String) async throws -> ClaimResultMessage? {
    nil
  }

  func codeFromUrl(url: String) throws -> String? {
    do {
      return try parse(url).flatMap(Partnero.code(from:))
    } catch let error as PartneroError {
      throw pigeonError(error)
    }
  }

  func clickIdFromUrl(url: String) throws -> String? {
    do {
      return try parse(url).flatMap(Partnero.clickId(from:))
    } catch let error as PartneroError {
      throw pigeonError(error)
    }
  }

  /// `nil` for a link `URL` can't parse, which has nothing to claim. Throws `notConfigured` first, like Android.
  private func parse(_ url: String) throws -> URL? {
    _ = try Partnero.client()

    return URL(string: url)
  }

  private func refusals<T>(_ body: () async throws -> T) async throws -> T {
    do {
      return try await body()
    } catch let error as PartneroError {
      throw pigeonError(error)
    }
  }

  private func message(_ result: ClaimResult) -> ClaimResultMessage {
    ClaimResultMessage(status: result.status.rawValue, appUserId: result.appUserId)
  }

  private func pigeonError(_ error: PartneroError) -> PigeonError {
    let message = error.localizedDescription

    switch error {
    case .notConfigured:
      return PigeonError(code: "not_configured", message: message, details: nil)
    case .invalidInput(let field):
      return PigeonError(code: "invalid_input", message: message, details: ["field": field.rawValue])
    case .codeNotFound:
      return PigeonError(code: "code_not_found", message: message, details: nil)
    case .codeConflict:
      return PigeonError(code: "code_conflict", message: message, details: nil)
    case .rateLimited:
      return PigeonError(code: "rate_limited", message: message, details: nil)
    case .network:
      return PigeonError(code: "network", message: message, details: nil)
    case .server(let status, _):
      return PigeonError(code: "server", message: message, details: ["status": status])
    }
  }
}
