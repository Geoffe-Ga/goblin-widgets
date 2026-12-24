import CryptoKit
import Foundation
import GoblinCore
import Security

/// The real parts behind GoblinCore's protocols, put together once for the app and its widgets.
public enum Live {
  /// Set in App/Config/Identity.xcconfig as well. Change both together.
  public static let appGroup = "group.com.creekmasons.GoblinWidgets"

  static var folder: URL {
    // Without the App Group (a build that isn't signed for it) the app still runs, on its own.
    let shared = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
    return (shared ?? .applicationSupportDirectory).appending(path: "goblins")
  }

  public static let signIn = SignInService(workshop: .live, transport: NetworkTransport())
  public static let store = KeychainTokenStore()
  public static let cache = ReadingCache(directory: folder)
  public static let tokens = AccessTokens(store: store, service: signIn, lease: FolderLease(directory: folder))
  public static let reader = GoblinReader(
    tokens: tokens,
    client: DashboardClient(workshop: .live, transport: NetworkTransport()),
    cache: cache
  )

  public static func attempt(_ goblin: Goblin, server: AuthorizationServer) throws(GoblinError) -> SignInAttempt {
    try SignInAttempt(
      goblin: goblin,
      server: server,
      workshop: .live,
      randomBytes: { count in
        SymmetricKey(size: .init(bitCount: count * 8)).withUnsafeBytes { Data($0) }
      },
      sha256: { Data(SHA256.hash(data: $0)) }
    )
  }

  /// Forgets one goblin on this iPhone, then tells the sign-in service.
  public static func signOut(of goblin: Goblin) {
    let old = try? store.tokens(for: goblin)
    try? store.save(nil, for: goblin)
    cache.remove(goblin)
    if let old { Task { await signIn.revoke(old, for: goblin) } }
  }
}

/// URLSession with no cookies, no cache and no redirects: a token must not follow one elsewhere.
public struct NetworkTransport: HTTPTransport {
  private static let session = URLSession(
    configuration: {
      let configuration = URLSessionConfiguration.ephemeral
      configuration.httpCookieStorage = nil
      configuration.urlCache = nil
      // All of a request, not only its pauses, ends well before a FolderLease does.
      configuration.timeoutIntervalForResource = 30
      return configuration
    }(),
    delegate: StayPut(),
    delegateQueue: nil
  )

  private final class StayPut: NSObject, URLSessionTaskDelegate {
    func urlSession(
      _: URLSession,
      task _: URLSessionTask,
      willPerformHTTPRedirection _: HTTPURLResponse,
      newRequest _: URLRequest
    ) async -> URLRequest? { nil }
  }

  public init() {}

  public func send(_ request: URLRequest) async throws -> HTTPAnswer {
    let (body, response) = try await Self.session.data(for: request)
    guard let response = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
    return HTTPAnswer(status: response.statusCode, body: body)
  }
}

/// Tokens in the Keychain, on this iPhone only, readable once it has been unlocked after a restart.
///
/// The App Group doubles as the Keychain access group, so the widgets read what the app saved.
public struct KeychainTokenStore: TokenStore {
  public init() {}

  private func query(_ goblin: Goblin) -> [CFString: Any] {
    [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: "com.creekmasons.GoblinWidgets.tokens",
      kSecAttrAccount: goblin.rawValue,
      kSecAttrAccessGroup: Live.appGroup,
      kSecUseDataProtectionKeychain: true,
    ]
  }

  public func tokens(for goblin: Goblin) throws -> TokenSet? {
    var query = query(goblin)
    query[kSecReturnData] = true
    var found: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &found)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess, let data = found as? Data else { throw KeychainError(status: status) }
    return try JSONDecoder().decode(TokenSet.self, from: data)
  }

  public func save(_ tokens: TokenSet?, for goblin: Goblin) throws {
    let query = query(goblin)
    guard let tokens else {
      let status = SecItemDelete(query as CFDictionary)
      guard status == errSecSuccess || status == errSecItemNotFound else { throw KeychainError(status: status) }
      return
    }
    let values: [CFString: Any] = [
      kSecValueData: try JSONEncoder().encode(tokens),
      kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
    ]
    var status = SecItemUpdate(query as CFDictionary, values as CFDictionary)
    if status == errSecItemNotFound {
      status = SecItemAdd(query.merging(values) { $1 } as CFDictionary, nil)
    }
    guard status == errSecSuccess else { throw KeychainError(status: status) }
  }
}

struct KeychainError: Error {
  let status: OSStatus
}
