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

  /// Whether there is surely no sign-in. A locked Keychain says neither yes nor no.
  func isSignedOut(_ goblin: Goblin) -> Bool {
    do { return try store.tokens(for: goblin) == nil } catch { return false }
  }

  /// - Parameter rejected: an access token that the goblin's server just refused, so another is needed.
  public func current(
    for goblin: Goblin,
    now: Date,
    insteadOf rejected: String? = nil
  ) async throws(GoblinError) -> String {
    let saved = try load(goblin)
    if Self.isUsable(saved, insteadOf: rejected, now: now) { return saved.accessToken }
    // In a task of its own: whoever asked may be cancelled, but a renewal that is cut off between
    // the answer and the Keychain would lose the only refresh token that still works.
    let renewed = await Task { () -> Result<String, GoblinError>? in
      try? await lease.take("renew-" + goblin.rawValue) {
        await renewal(for: goblin, now: now, insteadOf: rejected)
      }
    }.value
    // Someone else is renewing. Their tokens will be there next time.
    guard let renewed else { throw .tryLater }
    return try renewed.get()
  }

  private func renewal(
    for goblin: Goblin,
    now: Date,
    insteadOf rejected: String?
  ) async -> Result<String, GoblinError> {
    do throws(GoblinError) {
      let latest = try load(goblin)
      if Self.isUsable(latest, insteadOf: rejected, now: now) { return .success(latest.accessToken) }
      let answer: Result<TokenSet, GoblinError>
      do throws(GoblinError) {
        answer = .success(try await service.renew(latest, for: goblin, now: now))
      } catch {
        answer = .failure(error)
      }
      // The person may have disconnected or signed in again meanwhile. Their choice stands.
      guard try load(goblin) == latest else { return .failure(.tryLater) }
      switch answer {
      case .success(let next):
        do { try store.save(next, for: goblin) } catch { throw .tryLater }
        return .success(next.accessToken)
      case .failure(let error):
        if error == .needsSignIn { try? store.save(nil, for: goblin) }
        return .failure(error)
      }
    } catch {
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

  private static func isUsable(_ tokens: TokenSet, insteadOf rejected: String?, now: Date) -> Bool {
    tokens.accessToken != rejected && tokens.expiresAt.timeIntervalSince(now) > margin
  }
}

/// A lease written in a small file: who has the turn, and until when.
///
/// The file lock around it is held only while the file is read or written. It isn't held during
/// the work, because iOS ends an app that is suspended while it holds a lock in a shared folder.
public struct FolderLease: Lease {
  private struct Turn: Codable {
    var owner: UUID
    var until: Date
  }

  let directory: URL
  let now: @Sendable () -> Date
  /// Longer than a renewal can take. After that, the lease was left by a process that died.
  static let life: TimeInterval = 60

  public init(directory: URL, now: @escaping @Sendable () -> Date = { Date() }) {
    self.directory = directory
    self.now = now
  }

  public func take<Value: Sendable>(
    _ name: String,
    _ work: () async throws -> Value
  ) async throws -> Value? {
    let owner = UUID()
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let isMine = try locked(name) { file in
      // Read under the lock, so that whoever comes second also has the later time.
      let start = now()
      let end = start.addingTimeInterval(Self.life)
      // A turn that ends much later than a new one would was written while the clock was wrong.
      // A little later is only a clock that was set back a moment.
      let latest = end.addingTimeInterval(Self.life)
      if let other = holder(file), other.until > start, other.until < latest { return false }
      try JSONEncoder().encode(Turn(owner: owner, until: end)).write(to: file)
      return true
    }
    guard isMine else { return nil }
    defer { giveBack(name, owner) }
    return try await work()
  }

  /// Leaves a turn that someone else has taken over since.
  private func giveBack(_ name: String, _ owner: UUID) {
    try? locked(name) { file in
      if holder(file)?.owner == owner { try FileManager.default.removeItem(at: file) }
    }
  }

  private func holder(_ file: URL) -> Turn? {
    guard let data = try? Data(contentsOf: file) else { return nil }
    return try? JSONDecoder().decode(Turn.self, from: data)
  }

  private func locked<Value>(_ name: String, _ work: (URL) throws -> Value) throws -> Value {
    let lock = open(directory.appending(path: name + ".lock").path, O_CREAT | O_RDWR, 0o600)
    guard lock >= 0 else { throw CocoaError(.fileWriteUnknown) }
    // Closing the file gives up the lock, and so does the end of the process.
    defer { close(lock) }
    guard flock(lock, LOCK_EX) == 0 else { throw CocoaError(.fileLocking) }
    return try work(directory.appending(path: name + ".lease"))
  }
}
