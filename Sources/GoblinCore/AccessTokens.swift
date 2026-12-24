import Foundation

/// Where the tokens are kept: the Keychain in the app, a dictionary in the tests.
public protocol TokenStore: Sendable {
  func tokens(for goblin: Goblin) throws -> TokenSet?
  /// Nil removes them.
  func save(_ tokens: TokenSet?, for goblin: Goblin) throws
}

/// A turn that only one process has at a time.
public protocol Lease: Sendable {
  /// Runs the work if the turn is free, and returns nil if someone else has it.
  func take<Value: Sendable>(_ name: String, _ work: () async throws -> Value) async throws -> Value?
}

/// Hands out a working access token, and renews it when it is about to run out.
///
/// The sign-in service replaces the refresh token at each use and ends the whole sign-in if an
/// old one comes back. The app and the widgets run in separate processes, so a renewal takes a
/// lease first and looks at the saved tokens again once it has it.
public struct AccessTokens: Sendable {
  let store: any TokenStore
  let service: SignInService
  let lease: any Lease
  /// How long before the end a token is renewed.
  static let margin: TimeInterval = 5 * 60

  public init(store: any TokenStore, service: SignInService, lease: any Lease) {
    self.store = store
    self.service = service
    self.lease = lease
  }

  public func isSignedIn(_ goblin: Goblin) -> Bool {
    (try? store.tokens(for: goblin)) != nil
  }

  public func current(for goblin: Goblin, now: Date) async throws(GoblinError) -> String {
    let saved = try load(goblin)
    if Self.isFresh(saved, now: now) { return saved.accessToken }
    let renewed: Result<String, GoblinError>?
    do {
      renewed = try await lease.take("renew-" + goblin.rawValue) { await renewal(for: goblin, now: now) }
    } catch {
      throw .tryLater
    }
    // Someone else is renewing. Their tokens will be there next time.
    guard let renewed else { throw .tryLater }
    return try renewed.get()
  }

  private func renewal(for goblin: Goblin, now: Date) async -> Result<String, GoblinError> {
    do throws(GoblinError) {
      let latest = try load(goblin)
      if Self.isFresh(latest, now: now) { return .success(latest.accessToken) }
      let next = try await service.renew(latest, for: goblin, now: now)
      do { try store.save(next, for: goblin) } catch { throw .tryLater }
      return .success(next.accessToken)
    } catch {
      if error == .needsSignIn { try? store.save(nil, for: goblin) }
      return .failure(error)
    }
  }

  private func load(_ goblin: Goblin) throws(GoblinError) -> TokenSet {
    let saved: TokenSet?
    // A locked Keychain is not a missing sign-in, so it must not send the person to sign in again.
    do { saved = try store.tokens(for: goblin) } catch { throw .tryLater }
    guard let saved else { throw .needsSignIn }
    return saved
  }

  static func isFresh(_ tokens: TokenSet, now: Date) -> Bool {
    tokens.expiresAt.timeIntervalSince(now) > margin
  }
}

/// A lease made of a folder: making one either works or fails, for every process at once.
///
/// It holds no open file lock, because iOS ends an app that is suspended while it holds one in
/// a shared container.
public struct FolderLease: Lease {
  let directory: URL
  let now: @Sendable () -> Date
  /// Longer than a renewal can take. An older lease was left by a process that died.
  static let life: TimeInterval = 60

  public init(directory: URL, now: @escaping @Sendable () -> Date = { Date() }) {
    self.directory = directory
    self.now = now
  }

  public func take<Value: Sendable>(
    _ name: String,
    _ work: () async throws -> Value
  ) async throws -> Value? {
    let files = FileManager.default
    let folder = directory.appending(path: name + ".lease")
    try files.createDirectory(at: directory, withIntermediateDirectories: true)
    if let made = try? files.attributesOfItem(atPath: folder.path)[.modificationDate] as? Date,
      now().timeIntervalSince(made) > Self.life
    {
      try? files.removeItem(at: folder)
    }
    do {
      try files.createDirectory(at: folder, withIntermediateDirectories: false)
    } catch {
      return nil
    }
    defer { try? files.removeItem(at: folder) }
    return try await work()
  }
}
