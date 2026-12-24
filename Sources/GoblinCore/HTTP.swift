import Foundation

#if canImport(FoundationNetworking)
  import FoundationNetworking
#endif

public struct HTTPAnswer: Sendable {
  public var status: Int
  public var body: Data

  public init(status: Int, body: Data) {
    self.status = status
    self.body = body
  }
}

/// The one way out to the network. GoblinLive has the real one, and the tests have a script.
public protocol HTTPTransport: Sendable {
  func send(_ request: URLRequest) async throws -> HTTPAnswer
}

public enum GoblinError: Error, Equatable, Sendable {
  /// No sign-in, or one that the server no longer takes.
  case needsSignIn
  /// Signed in, but this account may not read this goblin.
  case notAllowed
  /// The server answered, but has no dashboard yet, or has one that this app can't read.
  case notReady
  /// Offline, busy or broken. Worth another try later.
  case tryLater
}
