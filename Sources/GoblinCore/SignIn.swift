import Foundation

#if canImport(FoundationNetworking)
  import FoundationNetworking
#endif

/// The tokens for one goblin. They can only read.
public struct TokenSet: Codable, Equatable, Sendable {
  public var accessToken: String
  public var refreshToken: String?
  public var expiresAt: Date
  /// Where to renew. Saved so that a widget needs one request to renew, not three.
  public var tokenEndpoint: URL

  public init(accessToken: String, refreshToken: String?, expiresAt: Date, tokenEndpoint: URL) {
    self.accessToken = accessToken
    self.refreshToken = refreshToken
    self.expiresAt = expiresAt
    self.tokenEndpoint = tokenEndpoint
  }
}

public struct AuthorizationServer: Equatable, Sendable {
  public var issuer: URL
  public var authorizationEndpoint: URL
  public var tokenEndpoint: URL
}

/// One try at signing in to one goblin: OAuth's authorization code flow with PKCE.
public struct SignInAttempt: Sendable {
  public let goblin: Goblin
  public let server: AuthorizationServer
  let workshop: Workshop
  let state: String
  let verifier: String

  /// The page to open for the person.
  public let page: URL

  /// - Parameter sha256: passed in, because the hash comes from CryptoKit and this module has no Apple framework.
  public init(
    goblin: Goblin,
    server: AuthorizationServer,
    workshop: Workshop,
    randomBytes: (Int) -> Data,
    sha256: (Data) -> Data
  ) throws(GoblinError) {
    self.goblin = goblin
    self.server = server
    self.workshop = workshop
    state = randomBytes(16).base64URL
    verifier = randomBytes(32).base64URL
    guard var parts = URLComponents(url: server.authorizationEndpoint, resolvingAgainstBaseURL: false) else {
      throw .notReady
    }
    parts.queryItems =
      (parts.queryItems ?? []) + [
        .init(name: "response_type", value: "code"),
        .init(name: "client_id", value: workshop.clientID(goblin)),
        .init(name: "redirect_uri", value: workshop.redirect.absoluteString),
        .init(name: "scope", value: goblin.readScope + " offline_access"),
        .init(name: "state", value: state),
        .init(name: "code_challenge", value: sha256(Data(verifier.utf8)).base64URL),
        .init(name: "code_challenge_method", value: "S256"),
        .init(name: "resource", value: workshop.server(goblin).absoluteString),
      ]
    guard let page = parts.url else { throw .notReady }
    self.page = page
  }

  /// Reads the address that the sign-in page came back with.
  public func code(from callback: URL) throws(GoblinError) -> String {
    let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
    func only(_ name: String) -> String? {
      let found = items.filter { $0.name == name }
      return found.count == 1 ? found[0].value : nil
    }
    guard
      callback.scheme?.lowercased() == workshop.redirect.scheme?.lowercased(),
      callback.path == workshop.redirect.path,
      only("state") == state
    else { throw .needsSignIn }
    guard let code = only("code"), !code.isEmpty else { throw .notAllowed }
    return code
  }

  public func exchangeForm(code: String) -> [(String, String)] {
    [
      ("grant_type", "authorization_code"),
      ("code", code),
      ("redirect_uri", workshop.redirect.absoluteString),
      ("client_id", workshop.clientID(goblin)),
      ("code_verifier", verifier),
      ("resource", workshop.server(goblin).absoluteString),
    ]
  }
}

/// The sign-in requests that need no person: finding the sign-in service, and trading codes and tokens.
public struct SignInService: Sendable {
  let workshop: Workshop
  let transport: any HTTPTransport

  public init(workshop: Workshop, transport: any HTTPTransport) {
    self.workshop = workshop
    self.transport = transport
  }

  /// Follows the goblin's own server to its sign-in service.
  public func discover(_ goblin: Goblin) async throws(GoblinError) -> AuthorizationServer {
    let resource: ResourceMetadata = try await read(workshop.resourceMetadata(goblin))
    guard
      resource.resource == workshop.server(goblin).absoluteString,
      let issuer = resource.authorizationServers.first,
      issuer.scheme == "https"
    else { throw .notReady }
    let metadata: ServerMetadata = try await read(issuer.appending(path: ".well-known/oauth-authorization-server"))
    // The codes and tokens go to these addresses, so they must belong to the service that was named.
    guard
      metadata.issuer.host() == issuer.host(),
      [metadata.authorizationEndpoint, metadata.tokenEndpoint].allSatisfy({
        $0.scheme == "https" && $0.host() == issuer.host()
      })
    else { throw .notReady }
    return AuthorizationServer(
      issuer: issuer,
      authorizationEndpoint: metadata.authorizationEndpoint,
      tokenEndpoint: metadata.tokenEndpoint
    )
  }

  public func finish(_ attempt: SignInAttempt, callback: URL, now: Date) async throws(GoblinError) -> TokenSet {
    let code = try attempt.code(from: callback)
    return try await tokens(
      from: attempt.server.tokenEndpoint,
      form: attempt.exchangeForm(code: code),
      previousRefresh: nil,
      now: now
    )
  }

  public func renew(_ old: TokenSet, for goblin: Goblin, now: Date) async throws(GoblinError) -> TokenSet {
    guard let refresh = old.refreshToken else { throw .needsSignIn }
    return try await tokens(
      from: old.tokenEndpoint,
      form: [
        ("grant_type", "refresh_token"),
        ("refresh_token", refresh),
        ("client_id", workshop.clientID(goblin)),
        ("resource", workshop.server(goblin).absoluteString),
      ],
      previousRefresh: refresh,
      now: now
    )
  }

  private func tokens(
    from endpoint: URL,
    form: [(String, String)],
    previousRefresh: String?,
    now: Date
  ) async throws(GoblinError) -> TokenSet {
    var request = URLRequest(url: endpoint, timeoutInterval: 20)
    request.httpMethod = "POST"
    request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    request.httpBody = Data(form.map { $0.0 + "=" + $0.1.formEncoded }.joined(separator: "&").utf8)
    let answer: HTTPAnswer
    do { answer = try await transport.send(request) } catch { throw .tryLater }
    switch answer.status {
    case 200: break
    case 400, 401, 403: throw .needsSignIn
    default: throw .tryLater
    }
    guard
      let granted = try? JSONDecoder.oauth.decode(GrantedTokens.self, from: answer.body),
      granted.tokenType.lowercased() == "bearer"
    else { throw .notReady }
    return TokenSet(
      accessToken: granted.accessToken,
      refreshToken: granted.refreshToken ?? previousRefresh,
      expiresAt: now.addingTimeInterval(granted.expiresIn ?? 3600),
      tokenEndpoint: endpoint
    )
  }

  private func read<Value: Decodable>(_ url: URL) async throws(GoblinError) -> Value {
    var request = URLRequest(url: url, timeoutInterval: 20)
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    let answer: HTTPAnswer
    do { answer = try await transport.send(request) } catch { throw .tryLater }
    guard answer.status == 200 else { throw answer.status >= 500 ? .tryLater : .notReady }
    guard let value = try? JSONDecoder.oauth.decode(Value.self, from: answer.body) else { throw .notReady }
    return value
  }
}

// MARK: - The answers of an OAuth service, in snake case on the wire

private struct ResourceMetadata: Decodable {
  let resource: String
  let authorizationServers: [URL]
}

private struct ServerMetadata: Decodable {
  let issuer: URL
  let authorizationEndpoint: URL
  let tokenEndpoint: URL
}

private struct GrantedTokens: Decodable {
  let accessToken: String
  let refreshToken: String?
  let expiresIn: Double?
  let tokenType: String
}

extension JSONDecoder {
  fileprivate static var oauth: JSONDecoder {
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return decoder
  }
}

extension Data {
  /// Base64 for addresses: no padding, and two other characters (RFC 7636).
  var base64URL: String {
    base64EncodedString()
      .replacing("+", with: "-")
      .replacing("/", with: "_")
      .replacing("=", with: "")
  }
}

extension String {
  var formEncoded: String {
    let safe = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
    return addingPercentEncoding(withAllowedCharacters: safe) ?? ""
  }
}
