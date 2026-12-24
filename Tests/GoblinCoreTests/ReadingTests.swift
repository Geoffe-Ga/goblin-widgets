import Foundation
import Testing

@testable import GoblinCore

#if canImport(FoundationNetworking)
  import FoundationNetworking
#endif

@Suite("Asking a goblin's server")
struct ClientTests {
  private func ask(_ answer: HTTPAnswer?, _ goblin: Goblin = .macro) async throws(GoblinError) -> Dashboard {
    try await DashboardClient(workshop: .live, transport: ScriptedTransport([answer]))
      .dashboard(for: goblin, accessToken: "oat_x")
  }

  @Test("It calls the read-only tool, with the token in the header and nowhere else")
  func request() async throws {
    let transport = ScriptedTransport([.json(Fixture.macro)])
    _ = try await DashboardClient(workshop: .live, transport: transport).dashboard(for: .macro, accessToken: "oat_x")
    let sent = try #require(transport.sent.first)
    #expect(sent.url?.absoluteString == "https://geoffe-gallinger.com/workshop/macro-goblin/mcp")
    #expect(sent.value(forHTTPHeaderField: "Authorization") == "Bearer oat_x")
    let body = try #require(sent.httpBody)
    #expect(!text(body).contains("oat_x"))
    let call = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
    let params = try #require(call["params"] as? [String: Any])
    #expect(call["method"] as? String == "tools/call")
    #expect(params["name"] as? String == "macro_show_dashboard")
  }

  @Test("Only the goblins that take a time zone get one", arguments: Goblin.allCases)
  func timeZone(goblin: Goblin) throws {
    let zone = try #require(TimeZone(identifier: "America/Los_Angeles"))
    let request = DashboardClient.request(for: goblin, at: Fixture.tokenEndpoint, token: "x", timeZone: zone)
    let body = text(try #require(request.httpBody)).replacing("\\/", with: "/")
    let expected = goblin == .habit || goblin == .gumption
    #expect(body.contains(#""arguments":{"timezone":"America/Los_Angeles"}"#) == expected)
    #expect(body.contains(#""arguments":{}"#) == !expected)
  }

  @Test("The shared samples of every goblin come through whole, and the private ones only as counts")
  func contractSamples() throws {
    let url = try #require(Bundle.module.url(forResource: "samples", withExtension: "json"))
    let samples = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
    #expect(samples.count == Goblin.allCases.count)
    for goblin in Goblin.allCases {
      let result =
        ["jsonrpc": "2.0", "id": 1, "result": ["structuredContent": samples[goblin.rawValue]]] as [String: Any]
      let dashboard = try DashboardClient.dashboard(in: JSONSerialization.data(withJSONObject: result), for: goblin)
      #expect(dashboard.main?.label.isEmpty == false, "\(goblin)")
      // Mood's bubbles name feelings, so none of them come through.
      #expect(dashboard.bubbles.count == (goblin == .mood ? 0 : 3), "\(goblin)")
      // The gallery promises what the goblin really sends.
      let sample = Dashboard.sample(goblin)
      #expect(sample.main?.label == dashboard.main?.label, "\(goblin)")
      if goblin.isPrivate { #expect(sample.bubbles == dashboard.bubbles, "\(goblin)") }
    }
  }

  @Test("The tool names are the ones in the contract")
  func toolNames() {
    #expect(
      Goblin.allCases.map(\.dashboardTool) == [
        "macro_show_dashboard", "iron_goblin_show_dashboard", "habit_show_dashboard", "mood_show_dashboard",
        "gumption_show_dashboard", "freedom_show_dashboard", "shoppin_show_dashboard", "wavelength_show_dashboard",
      ]
    )
  }

  @Test("A picture this app doesn't know leaves the number in place")
  func unknownGlyph() async throws {
    let dashboard = try await ask(.json(Fixture.macro))
    #expect(dashboard.bubbles.map(\.glyph) == [.egg, nil])
    #expect(dashboard.bubbles[1].value == "1")
  }

  @Test("An event stream is read as well")
  func eventStream() async throws {
    let flat = Fixture.macro.replacing("\n", with: "")
    let stream =
      ": hello\r\n\r\nevent: message\r\ndata: {\"jsonrpc\":\"2.0\",\"method\":\"note\"}\r\n\r\ndata: \(flat)\r\n\r\n"
    #expect(try await ask(.json(stream)).main?.value == "1,420")
  }

  @Test("Each kind of failure keeps its meaning")
  func failures() async {
    await #expect(throws: GoblinError.needsSignIn) { try await ask(.json("", status: 401)) }
    await #expect(throws: GoblinError.notAllowed) { try await ask(.json("", status: 403)) }
    await #expect(throws: GoblinError.tryLater) { try await ask(.json("", status: 429)) }
    await #expect(throws: GoblinError.tryLater) { try await ask(nil) }
    let noTool = #"{"jsonrpc":"2.0","id":1,"error":{"code":-32602,"message":"Unknown tool"}}"#
    await #expect(throws: GoblinError.notReady) { try await ask(.json(noTool)) }
    let toolError = #"{"jsonrpc":"2.0","id":1,"result":{"isError":true,"content":[]}}"#
    await #expect(throws: GoblinError.notReady) { try await ask(.json(toolError)) }
    let later = Fixture.macro.replacing(#""version":1"#, with: #""version":2"#)
    await #expect(throws: GoblinError.notReady) { try await ask(.json(later)) }
    await #expect(throws: GoblinError.notReady) { try await ask(.json(Fixture.macro), .habit) }
  }
}

@Suite("Reading for a widget")
struct ReaderTests {
  private func reader(_ answers: [HTTPAnswer?], _ store: MemoryTokenStore, _ folder: URL) -> GoblinReader {
    reader(ScriptedTransport(answers), store, folder)
  }

  private func reader(_ transport: ScriptedTransport, _ store: MemoryTokenStore, _ folder: URL) -> GoblinReader {
    GoblinReader(
      tokens: AccessTokens(
        store: store,
        service: SignInService(workshop: .live, transport: transport),
        lease: FreeLease()
      ),
      client: DashboardClient(workshop: .live, transport: transport),
      cache: ReadingCache(directory: folder)
    )
  }

  @Test("Offline shows the last good answer, and signing out clears it")
  func fallBack() async {
    let folder = Fixture.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = MemoryTokenStore([.macro: Fixture.tokens("a", endsIn: 9000)])
    let good = await reader([.json(Fixture.macro)], store, folder).look(at: .macro, now: Fixture.noon)
    #expect(good.source.reading?.dashboard.main?.value == "1,420")
    #expect(good.nextLook == Fixture.noon.addingTimeInterval(1800))

    let later = Fixture.noon.addingTimeInterval(1800)
    let offline = await reader([nil], store, folder).look(at: .macro, now: later)
    #expect(offline.source == good.source)
    #expect(offline.failure == .tryLater)

    let ended = await reader(
      [.json("", status: 401), .json(#"{"error":"invalid_grant"}"#, status: 400)],
      store,
      folder
    ).look(at: .macro, now: later)
    #expect(ended.source == .signedOut)
    #expect(ReadingCache(directory: folder).reading(for: .macro) == nil)
  }

  @Test("A token refused before its time is renewed once")
  func refusedEarly() async throws {
    let folder = Fixture.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = MemoryTokenStore([.macro: Fixture.tokens("a", endsIn: 9000)])
    let granted = #"{"access_token":"b","refresh_token":"b-refresh","expires_in":86400,"token_type":"Bearer"}"#
    let look = await reader([.json("", status: 401), .json(granted), .json(Fixture.macro)], store, folder)
      .look(at: .macro, now: Fixture.noon)
    #expect(look.source.reading?.dashboard.main?.value == "1,420")
    #expect(try store.tokens(for: .macro)?.accessToken == "b")
  }

  @Test("A brand-new token that is refused as well isn't a reason to sign in again")
  func refusedTwice() async throws {
    let folder = Fixture.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = MemoryTokenStore([.macro: Fixture.tokens("a", endsIn: 9000)])
    let granted = #"{"access_token":"b","refresh_token":"b-refresh","expires_in":86400,"token_type":"Bearer"}"#
    let look = await reader([.json("", status: 401), .json(granted), .json("", status: 401)], store, folder)
      .look(at: .macro, now: Fixture.noon)
    #expect(look.source == .connected(nil))
    #expect(look.failure == .notAllowed)
  }

  @Test("An account that may no longer read a goblin stops seeing its numbers")
  func noLongerAllowed() async {
    let folder = Fixture.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = MemoryTokenStore([.macro: Fixture.tokens("a", endsIn: 9000)])
    _ = await reader([.json(Fixture.macro)], store, folder).look(at: .macro, now: Fixture.noon)
    let refused = await reader([.json("", status: 403)], store, folder).look(at: .macro, now: Fixture.noon)
    #expect(refused.source == .connected(nil))
    #expect(ReadingCache(directory: folder).reading(for: .macro) == nil)
  }

  @Test("An answer that comes after Disconnect is dropped")
  func disconnectedMeanwhile() async {
    let folder = Fixture.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = MemoryTokenStore([.macro: Fixture.tokens("a", endsIn: 9000)])
    let transport = ScriptedTransport([.json(Fixture.macro)]) { try? store.save(nil, for: .macro) }
    let look = await reader(transport, store, folder).look(at: .macro, now: Fixture.noon)
    #expect(look.source == .signedOut)
    #expect(ReadingCache(directory: folder).reading(for: .macro) == nil)
  }

  @Test("Never signed in: no request goes out")
  func neverSignedIn() async {
    let look = await reader([], MemoryTokenStore(), Fixture.folder()).look(at: .iron, now: Fixture.noon)
    #expect(look.source == .signedOut)
  }
}
