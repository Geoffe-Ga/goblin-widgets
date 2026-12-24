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
    let refused = tokens(store, ScriptedTransport([.json("{}", status: 400)]))
    await #expect(throws: GoblinError.needsSignIn) { try await refused.current(for: .macro, now: Fixture.noon) }
    #expect(try store.tokens(for: .macro) == nil)
  }

  @Test("A locked Keychain isn't a missing sign-in")
  func locked() async {
    let tokens = tokens(MemoryTokenStore(isLocked: true), ScriptedTransport([]))
    await #expect(throws: GoblinError.tryLater) { try await tokens.current(for: .macro, now: Fixture.noon) }
  }

  @Test("A folder lease lets one in at a time, and forgets one left behind")
  func folderLease() async throws {
    let folder = Fixture.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let lease = FolderLease(directory: folder)
    let inner = try await lease.take("a") { try await lease.take("a") { 1 } == nil }
    #expect(inner == true)
    #expect(try await lease.take("a") { 2 } == 2)
    try FileManager.default.createDirectory(at: folder.appending(path: "a.lease"), withIntermediateDirectories: true)
    #expect(try await lease.take("a") { 3 } == nil)
    let later = FolderLease(directory: folder) { Date().addingTimeInterval(61) }
    #expect(try await later.take("a") { 4 } == 4)
  }
}

@Suite("Signing in")
struct SignInTests {
  private let resource = """
    {"resource":"https://geoffe-gallinger.com/workshop/mood-goblin/mcp",
    "authorization_servers":["https://clerk.example.com"]}
    """
  private let metadata = """
    {"issuer":"https://clerk.example.com","authorization_endpoint":"https://clerk.example.com/oauth/authorize",
    "token_endpoint":"https://clerk.example.com/oauth/token"}
    """

  private func attempt() throws -> SignInAttempt {
    let base = address("https://clerk.example.com/oauth/")
    return try SignInAttempt(
      goblin: .mood,
      server: AuthorizationServer(
        issuer: address("https://clerk.example.com"),
        authorizationEndpoint: base.appending(path: "authorize"),
        tokenEndpoint: base.appending(path: "token")
      ),
      workshop: .live,
      randomBytes: { Data(repeating: 0xFB, count: $0) },
      sha256: { _ in Data([1, 2, 3]) }
    )
  }

  private func query(_ url: URL) -> [String: String] {
    let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
    return Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
  }

  @Test("It asks to read one goblin, never to write")
  func page() throws {
    let query = query(try attempt().page)
    #expect(query["scope"] == "mood:read offline_access")
    #expect(query["resource"] == "https://geoffe-gallinger.com/workshop/mood-goblin/mcp")
    #expect(query["client_id"] == "https://auth.geoffe-gallinger.com/oauth/clients/mood-widgets.json")
    #expect(query["redirect_uri"] == "com.creekmasons.goblinwidgets:/oauth/callback")
    #expect(query["code_challenge"] == "AQID")
    #expect(query["code_challenge_method"] == "S256")
    for goblin in Goblin.allCases { #expect(goblin.readScope.hasSuffix(":read")) }
  }

  @Test("Only the answer to this very attempt is taken")
  func callback() throws {
    let attempt = try attempt()
    let state = try #require(query(attempt.page)["state"])
    #expect(!state.contains("+") && !state.contains("/") && !state.contains("="))
    let back = "com.creekmasons.goblinwidgets:/oauth/callback"
    func code(_ text: String) throws -> String { try attempt.code(from: address(text)) }
    #expect(try code("\(back)?code=abc&state=\(state)") == "abc")
    #expect(throws: GoblinError.needsSignIn) { try code("\(back)?code=abc&state=other") }
    #expect(throws: GoblinError.needsSignIn) { try code("\(back)?code=abc") }
    #expect(throws: GoblinError.needsSignIn) { try code("\(back)?code=abc&state=\(state)&state=\(state)") }
    #expect(throws: GoblinError.needsSignIn) { try code("evil:/oauth/callback?code=abc&state=\(state)") }
    #expect(throws: GoblinError.notAllowed) { try code("\(back)?error=access_denied&state=\(state)") }
  }

  @Test("It follows the goblin's server to its sign-in service")
  func discover() async throws {
    let transport = ScriptedTransport([.json(resource), .json(metadata)])
    let server = try await SignInService(workshop: .live, transport: transport).discover(.mood)
    #expect(server.tokenEndpoint.absoluteString == "https://clerk.example.com/oauth/token")
    #expect(
      transport.sent.map { $0.url?.absoluteString } == [
        "https://geoffe-gallinger.com/.well-known/oauth-protected-resource/workshop/mood-goblin/mcp",
        "https://clerk.example.com/.well-known/oauth-authorization-server",
      ]
    )
  }

  @Test("A token address on another host, or another goblin's metadata, is refused")
  func wrongHost() async {
    let elsewhere = metadata.replacing("https://clerk.example.com/oauth/token", with: "https://evil.example/token")
    let service = SignInService(workshop: .live, transport: ScriptedTransport([.json(resource), .json(elsewhere)]))
    await #expect(throws: GoblinError.notReady) { try await service.discover(.mood) }
    let other = SignInService(workshop: .live, transport: ScriptedTransport([.json(resource), .json(metadata)]))
    await #expect(throws: GoblinError.notReady) { try await other.discover(.macro) }
  }

  @Test("The code is traded with its verifier")
  func finish() async throws {
    let granted = #"{"access_token":"a","refresh_token":"r","expires_in":60,"token_type":"bearer"}"#
    let transport = ScriptedTransport([.json(granted)])
    let attempt = try attempt()
    let state = try #require(query(attempt.page)["state"])
    let callback = address("com.creekmasons.goblinwidgets:/oauth/callback?code=a%2Bb&state=\(state)")
    let tokens = try await SignInService(workshop: .live, transport: transport)
      .finish(attempt, callback: callback, now: Fixture.noon)
    #expect(tokens.accessToken == "a" && tokens.expiresAt == Fixture.noon.addingTimeInterval(60))
    let form = text(try #require(transport.sent.first?.httpBody))
    #expect(form.contains("code=a%2Bb&") && form.contains("code_verifier=" + attempt.verifier))
  }
}

@Suite("Reading for a widget")
struct ReaderTests {
  private func reader(_ answers: [HTTPAnswer?], _ store: MemoryTokenStore, _ folder: URL) -> GoblinReader {
    let transport = ScriptedTransport(answers)
    return GoblinReader(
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

    let ended = await reader([.json("", status: 401)], store, folder).look(at: .macro, now: later)
    #expect(ended.source == .signedOut)
    #expect(ReadingCache(directory: folder).reading(for: .macro) == nil)
  }

  @Test("Never signed in: no request goes out")
  func neverSignedIn() async {
    let look = await reader([], MemoryTokenStore(), Fixture.folder()).look(at: .iron, now: Fixture.noon)
    #expect(look.source == .signedOut)
  }
}
