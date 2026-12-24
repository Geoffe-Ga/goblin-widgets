import Foundation
import Testing

@testable import GoblinCore

#if canImport(FoundationNetworking)
  import FoundationNetworking
#endif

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
      // Another pattern for each length, so that the state and the verifier can't stand in for each other.
      randomBytes: { Data(repeating: UInt8(0xF0 + $0 % 7), count: $0) },
      sha256: { Data("hash of ".utf8) + $0 }
    )
  }

  private func query(_ url: URL) -> [String: String] {
    let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
    return Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0.value ?? "") })
  }

  @Test("It asks to read one goblin, never to write")
  func page() throws {
    let attempt = try attempt()
    let query = query(attempt.page)
    #expect(query["scope"] == "mood:read offline_access")
    #expect(query["resource"] == "https://geoffe-gallinger.com/workshop/mood-goblin/mcp")
    #expect(query["client_id"] == "https://auth.geoffe-gallinger.com/oauth/clients/mood-widgets.json")
    #expect(query["redirect_uri"] == "com.creekmasons.goblinwidgets:/oauth/callback")
    #expect(attempt.verifier != attempt.state && attempt.verifier.count == 43)
    #expect(query["code_challenge"] == Data(("hash of " + attempt.verifier).utf8).base64URL)
    #expect(!attempt.page.absoluteString.contains(attempt.verifier))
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
    #expect(try code("\(back)?code=abc&state=\(state)&iss=https://clerk.example.com") == "abc")
    #expect(throws: GoblinError.needsSignIn) { try code("\(back)?code=abc&state=\(state)&iss=https://evil.example") }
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

  @Test(
    "A service that isn't the one named, or isn't on https, is refused",
    arguments: [
      ("https://clerk.example.com/oauth/token", "https://evil.example/token"),
      ("https://clerk.example.com/oauth/token", "http://clerk.example.com/oauth/token"),
      ("https://clerk.example.com/oauth/authorize", "https://evil.example/authorize"),
      ("https://clerk.example.com/oauth/authorize", "http://clerk.example.com/oauth/authorize"),
      ("\"issuer\":\"https://clerk.example.com\"", "\"issuer\":\"https://evil.example\""),
      ("\"issuer\":\"https://clerk.example.com\"", "\"issuer\":\"https://clerk.example.com/other\""),
    ]
  )
  func wrongService(right: String, wrong: String) async {
    let elsewhere = metadata.replacing(right, with: wrong)
    #expect(elsewhere != metadata)
    let service = SignInService(workshop: .live, transport: ScriptedTransport([.json(resource), .json(elsewhere)]))
    await #expect(throws: GoblinError.notReady) { try await service.discover(.mood) }
  }

  @Test("A sign-in service without https, or another goblin's metadata, is refused")
  func wrongResource() async {
    let plain = resource.replacing("https://clerk", with: "http://clerk")
    let service = SignInService(workshop: .live, transport: ScriptedTransport([.json(plain), .json(metadata)]))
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

  @Test("Disconnecting tells the service, at its own address only")
  func revoke() async throws {
    var tokens = Fixture.tokens("a", endsIn: 60)
    let transport = ScriptedTransport([.json("")])
    let service = SignInService(workshop: .live, transport: transport)
    await service.revoke(tokens, for: .mood)
    #expect(transport.sent.isEmpty)
    tokens.revocationEndpoint = address("https://clerk.example.com/oauth/revoke")
    await service.revoke(tokens, for: .mood)
    #expect(text(try #require(transport.sent.first?.httpBody)).hasPrefix("token=a-refresh&client_id="))

    let place = #""revocation_endpoint":"https://clerk.example.com/revoke","issuer""#
    for (metadata, expected) in [
      (metadata.replacing("\"issuer\"", with: place), "https://clerk.example.com/revoke"),
      (metadata.replacing("\"issuer\"", with: place.replacing("clerk", with: "evil")), nil),
    ] {
      let service = SignInService(workshop: .live, transport: ScriptedTransport([.json(resource), .json(metadata)]))
      #expect(try await service.discover(.mood).revocationEndpoint?.absoluteString == expected)
    }
  }
}
