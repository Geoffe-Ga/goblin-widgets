import Foundation
import Synchronization
import Testing

@testable import GoblinCore

#if canImport(FoundationNetworking)
  import FoundationNetworking
#endif

@Suite("Keeping a sign-in alive")
struct TokenTests {
  private let renewed =
    #"{"access_token":"new","refresh_token":"new-refresh","expires_in":86400,"token_type":"Bearer"}"#

  private func tokens(
    _ store: MemoryTokenStore,
    _ transport: ScriptedTransport,
    _ lease: any Lease = FreeLease()
  ) -> AccessTokens {
    AccessTokens(store: store, service: SignInService(workshop: .live, transport: transport), lease: lease)
  }

  @Test("A fresh token is used as it is")
  func fresh() async throws {
    let transport = ScriptedTransport([])
    let store = MemoryTokenStore([.macro: Fixture.tokens("old", endsIn: 301)])
    #expect(try await tokens(store, transport).current(for: .macro, now: Fixture.noon) == "old")
    #expect(transport.sent.isEmpty)
  }

  @Test("Near its end it is renewed, and both new tokens are saved")
  func renew() async throws {
    let transport = ScriptedTransport([.json(renewed)])
    let store = MemoryTokenStore([.macro: Fixture.tokens("old", endsIn: 300)])
    #expect(try await tokens(store, transport).current(for: .macro, now: Fixture.noon) == "new")
    let saved = try #require(try store.tokens(for: .macro))
    #expect(saved.refreshToken == "new-refresh")
    #expect(saved.expiresAt == Fixture.noon.addingTimeInterval(86400))
    let form = text(try #require(transport.sent.first?.httpBody))
    #expect(form.contains("grant_type=refresh_token"))
    #expect(form.contains("refresh_token=old-refresh"))
    #expect(form.contains("resource=https%3A%2F%2Fgeoffe-gallinger.com%2Fworkshop%2Fmacro-goblin%2Fmcp"))
  }

  @Test("While another process renews, the refresh token isn't used a second time")
  func leaseTaken() async throws {
    let transport = ScriptedTransport([.json(renewed)])
    let store = MemoryTokenStore([.macro: Fixture.tokens("old", endsIn: 0)])
    let tokens = tokens(store, transport, TakenLease())
    await #expect(throws: GoblinError.tryLater) { try await tokens.current(for: .macro, now: Fixture.noon) }
    #expect(transport.sent.isEmpty)
    #expect(try store.tokens(for: .macro) != nil)
  }

  @Test("A refused renewal ends the sign-in, and a failed network doesn't")
  func refusedOrOffline() async throws {
    let store = MemoryTokenStore([.macro: Fixture.tokens("old", endsIn: 0)])
    let offline = tokens(store, ScriptedTransport([nil]))
    await #expect(throws: GoblinError.tryLater) { try await offline.current(for: .macro, now: Fixture.noon) }
    #expect(try store.tokens(for: .macro) != nil)
    // A firewall's page, or a client document that can't be read, says nothing about the sign-in.
    for other in [HTTPAnswer.json("Forbidden", status: 403), .json(#"{"error":"invalid_client"}"#, status: 401)] {
      let blocked = tokens(store, ScriptedTransport([other]))
      await #expect(throws: GoblinError.tryLater) { try await blocked.current(for: .macro, now: Fixture.noon) }
      #expect(try store.tokens(for: .macro) != nil)
    }
    let refused = tokens(store, ScriptedTransport([.json(#"{"error":"invalid_grant"}"#, status: 400)]))
    await #expect(throws: GoblinError.needsSignIn) { try await refused.current(for: .macro, now: Fixture.noon) }
    #expect(try store.tokens(for: .macro) == nil)
  }

  @Test("A locked Keychain isn't a missing sign-in")
  func locked() async {
    let tokens = tokens(MemoryTokenStore(isLocked: true), ScriptedTransport([]))
    await #expect(throws: GoblinError.tryLater) { try await tokens.current(for: .macro, now: Fixture.noon) }
  }

  @Test("Tokens that another process renewed first are used, not renewed again")
  func renewedMeanwhile() async throws {
    let transport = ScriptedTransport([.json(renewed)])
    let store = MemoryTokenStore([.macro: Fixture.tokens("old", endsIn: 0)])
    let lease = LateLease { try? store.save(Fixture.tokens("theirs", endsIn: 9000), for: .macro) }
    #expect(try await tokens(store, transport, lease).current(for: .macro, now: Fixture.noon) == "theirs")
    #expect(transport.sent.isEmpty)
  }

  @Test("A renewal doesn't undo what the person did meanwhile", arguments: [200, 400])
  func choiceStands(status: Int) async throws {
    let answer = HTTPAnswer.json(status == 200 ? renewed : #"{"error":"invalid_grant"}"#, status: status)
    for choice in [nil, Fixture.tokens("signed-in-again", endsIn: 9000)] {
      let store = MemoryTokenStore([.macro: Fixture.tokens("old", endsIn: 0)])
      let transport = ScriptedTransport([answer]) { try? store.save(choice, for: .macro) }
      _ = try? await tokens(store, transport).current(for: .macro, now: Fixture.noon)
      #expect(transport.sent.count == 1)
      #expect(try store.tokens(for: .macro) == choice)
    }
  }

  @Test("A cancelled look still saves the tokens it was given")
  func cancelled() async throws {
    let store = MemoryTokenStore([.macro: Fixture.tokens("old", endsIn: 0)])
    let tokens = tokens(store, ScriptedTransport([.json(renewed)], endsWhenCancelled: true))
    let look = Task {
      withUnsafeCurrentTask { $0?.cancel() }
      return try? await tokens.current(for: .macro, now: Fixture.noon)
    }
    _ = await look.value
    #expect(try store.tokens(for: .macro)?.refreshToken == "new-refresh")
  }

  @Test("A folder lease lets one in at a time, and forgets one left behind")
  func folderLease() async throws {
    let folder = Fixture.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let lease = FolderLease(directory: folder)
    let later = FolderLease(directory: folder) { Date().addingTimeInterval(61) }
    let inner = try await lease.take("a") { try await lease.take("a") { 1 } == nil }
    #expect(inner == true)
    #expect(try await lease.take("a") { 2 } == 2)
    #expect(try await lease.take("a") { try await later.take("a") { 3 } } == 3)
    // Left behind while the clock was a year ahead.
    let nextYear = FolderLease(directory: folder) { Date().addingTimeInterval(365 * 24 * 3600) }
    #expect(try await nextYear.take("a") { try await lease.take("a") { 4 } } == 4)
  }

  @Test("Of several that start at once, one has the turn")
  func together() async throws {
    let folder = Fixture.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    for round in 0..<300 {
      let inside = Mutex(0)
      let most = Mutex(0)
      await withTaskGroup { group in
        for _ in 0..<4 {
          group.addTask {
            _ = try? await FolderLease(directory: folder).take("a\(round)") {
              let now = inside.withLock {
                $0 += 1
                return $0
              }
              most.withLock { $0 = max($0, now) }
              await Task.yield()
              inside.withLock { $0 -= 1 }
            }
          }
        }
      }
      #expect(most.withLock { $0 } == 1)
    }
  }

  @Test("A clock that is set back a moment doesn't open a turn that is taken")
  func clockSetBack() async throws {
    let folder = Fixture.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let first = FolderLease(directory: folder) { Fixture.noon }
    let second = FolderLease(directory: folder) { Fixture.noon.addingTimeInterval(-1) }
    #expect(try await first.take("a") { try await second.take("a") { 1 } == nil } == true)
  }

  @Test("Whoever comes back late doesn't give away a turn that is someone else's by now")
  func lateReturn() async throws {
    let folder = Fixture.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let lease = FolderLease(directory: folder)
    let later = FolderLease(directory: folder) { Date().addingTimeInterval(61) }
    let (firstIsBack, back) = AsyncStream<Void>.makeStream()
    let (secondHasIt, has) = AsyncStream<Void>.makeStream()
    let work = try await lease.take("a") {
      // The second one starts here, 61 seconds later by its clock, and takes the turn over.
      let second = Task {
        defer { has.finish() }
        return try await later.take("a") {
          has.finish()
          for await _ in firstIsBack {}
          return try await later.take("a") { 1 } == nil
        }
      }
      for await _ in secondHasIt {}
      return second
    }
    back.finish()
    #expect(try await work?.value == true)
  }
}
