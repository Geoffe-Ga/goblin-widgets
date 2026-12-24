import Foundation

/// The last good answer from each goblin, in the App Group's folder.
public struct ReadingCache: Sendable {
  let directory: URL

  public init(directory: URL) {
    self.directory = directory
  }

  private func file(_ goblin: Goblin) -> URL {
    directory.appending(path: goblin.rawValue + ".json")
  }

  public func reading(for goblin: Goblin) -> Reading? {
    guard let data = try? Data(contentsOf: file(goblin)) else { return nil }
    return try? JSONDecoder().decode(Reading.self, from: data)
  }

  public func save(_ reading: Reading) throws {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    // Filtered once more here, so no caller can put private words on the disk.
    let safe = Reading(dashboard: PrivacyFilter.apply(to: reading.dashboard), fetchedAt: reading.fetchedAt)
    let target = file(reading.dashboard.goblin)
    #if os(iOS)
      let options: Data.WritingOptions = [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
    #else
      let options: Data.WritingOptions = .atomic
    #endif
    try JSONEncoder().encode(safe).write(to: target, options: options)
  }

  public func remove(_ goblin: Goblin) {
    try? FileManager.default.removeItem(at: file(goblin))
  }
}

/// What a widget has to go on after it tried to read its goblin.
public struct Look: Equatable, Sendable {
  public var source: Source
  public var failure: GoblinError?
  /// When to try again.
  public var nextLook: Date
}

/// Reads one goblin for a widget: a fresh answer if it can, else the last good one.
public struct GoblinReader: Sendable {
  let tokens: AccessTokens
  let client: DashboardClient
  let cache: ReadingCache

  public init(tokens: AccessTokens, client: DashboardClient, cache: ReadingCache) {
    self.tokens = tokens
    self.client = client
    self.cache = cache
  }

  public func look(at goblin: Goblin, now: Date) async -> Look {
    do throws(GoblinError) {
      let dashboard = try await dashboard(of: goblin, now: now)
      // Disconnected while the answer was on its way: nothing may come back after that.
      if tokens.isSignedOut(goblin) { throw .needsSignIn }
      let reading = Reading(dashboard: dashboard, fetchedAt: now)
      try? cache.save(reading)
      return Look(source: .connected(reading), failure: nil, nextLook: now.addingTimeInterval(30 * 60))
    } catch {
      if error == .needsSignIn {
        // Signed out means that nobody should go on seeing the old numbers.
        cache.remove(goblin)
        return Look(source: .signedOut, failure: error, nextLook: now.addingTimeInterval(6 * 3600))
      }
      // This account may no longer read the goblin, so its old numbers go too.
      if error == .notAllowed { cache.remove(goblin) }
      return Look(
        source: .connected(cache.reading(for: goblin)),
        failure: error,
        nextLook: now.addingTimeInterval(error == .tryLater ? 15 * 60 : 3 * 3600)
      )
    }
  }

  /// Asks once more with a new token if the server refuses the saved one before its time.
  private func dashboard(of goblin: Goblin, now: Date) async throws(GoblinError) -> Dashboard {
    let token = try await tokens.current(for: goblin, now: now)
    do throws(GoblinError) {
      return try await client.dashboard(for: goblin, accessToken: token)
    } catch {
      guard error == .needsSignIn else { throw error }
    }
    let another = try await tokens.current(for: goblin, now: now, insteadOf: token)
    do throws(GoblinError) {
      return try await client.dashboard(for: goblin, accessToken: another)
    } catch {
      // A brand-new token is refused as well, so signing in again wouldn't help.
      throw error == .needsSignIn ? .notAllowed : error
    }
  }

  /// The moments at which a widget changes without a new answer: now, and when its numbers are
  /// no longer true.
  public static func moments(for goblin: Goblin, reading: Reading?, now: Date, calendar: Calendar) -> [Date] {
    guard let end = reading?.end(for: goblin, calendar: calendar), end > now else { return [now] }
    return [now, end]
  }
}
