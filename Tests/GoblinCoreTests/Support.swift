import Foundation
import Synchronization

@testable import GoblinCore

#if canImport(FoundationNetworking)
  import FoundationNetworking
#endif

/// Answers requests from a script, and keeps what was sent.
final class ScriptedTransport: HTTPTransport {
  private struct State {
    var answers: [HTTPAnswer?]
    var sent: [URLRequest] = []
  }

  private let state: Mutex<State>
  private let endsWhenCancelled: Bool
  private let meanwhile: @Sendable () -> Void

  /// Nil stands for a network that is down.
  /// - Parameter meanwhile: what happens elsewhere while a request is on its way.
  init(
    _ answers: [HTTPAnswer?],
    endsWhenCancelled: Bool = false,
    meanwhile: @escaping @Sendable () -> Void = {}
  ) {
    state = Mutex(State(answers: answers))
    self.endsWhenCancelled = endsWhenCancelled
    self.meanwhile = meanwhile
  }

  var sent: [URLRequest] { state.withLock { $0.sent } }

  func send(_ request: URLRequest) async throws -> HTTPAnswer {
    let answer = state.withLock { state -> HTTPAnswer? in
      state.sent.append(request)
      return state.answers.isEmpty ? nil : state.answers.removeFirst()
    }
    meanwhile()
    if endsWhenCancelled { try Task.checkCancellation() }
    guard let answer else { throw URLError(.notConnectedToInternet) }
    return answer
  }
}

final class MemoryTokenStore: TokenStore {
  private let saved: Mutex<[Goblin: TokenSet]>
  private let isLocked: Bool

  init(_ tokens: [Goblin: TokenSet] = [:], isLocked: Bool = false) {
    saved = Mutex(tokens)
    self.isLocked = isLocked
  }

  func tokens(for goblin: Goblin) throws -> TokenSet? {
    if isLocked { throw CocoaError(.fileReadNoPermission) }
    return saved.withLock { $0[goblin] }
  }

  func save(_ tokens: TokenSet?, for goblin: Goblin) throws {
    saved.withLock { $0[goblin] = tokens }
  }
}

struct FreeLease: Lease {
  func take<Value: Sendable>(_: String, _ work: () async throws -> Value) async throws -> Value? {
    try await work()
  }
}

/// A lease that comes free only after someone else has done something.
struct LateLease: Lease {
  let before: @Sendable () -> Void

  func take<Value: Sendable>(_: String, _ work: () async throws -> Value) async throws -> Value? {
    before()
    return try await work()
  }
}

struct TakenLease: Lease {
  func take<Value: Sendable>(_: String, _: () async throws -> Value) async throws -> Value? { nil }
}

extension HTTPAnswer {
  static func json(_ text: String, status: Int = 200) -> HTTPAnswer {
    HTTPAnswer(status: status, body: Data(text.utf8))
  }
}

enum Fixture {
  static let noon = Date(timeIntervalSince1970: 1_800_014_400)
  static let tokenEndpoint = address("https://clerk.example.com/oauth/token")

  static var utc: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar
  }

  static func tokens(_ name: String, endsIn seconds: TimeInterval) -> TokenSet {
    TokenSet(
      accessToken: name,
      refreshToken: name + "-refresh",
      expiresAt: noon.addingTimeInterval(seconds),
      tokenEndpoint: tokenEndpoint
    )
  }

  static func folder() -> URL {
    FileManager.default.temporaryDirectory.appending(path: "goblins-" + UUID().uuidString)
  }

  /// A made-up answer with everything Freedom's tool can send, titles included.
  static let freedom = """
    {"jsonrpc":"2.0","id":1,"result":{"content":[{"type":"text","text":"3 waiting"}],"structuredContent":{
    "version":1,"goblin":"freedom","empty":false,"main":{"value":"3","label":"waiting"},
    "line":"The bus left without me is waiting",
    "bubbles":[{"glyph":"mail","value":"2","label":"noted"},{"glyph":"half","value":"1","label":"Bus stop"}],
    "action":{"label":"Open one","say":"Open one"},"link":"https://example.com/",
    "list":{"open":[{"title":"The bus left without me"}],"open_total":3,"done":[],"done_total":0}}}}
    """

  static func gumption(main: String = #"{"value":"5","label":"days in a row"}"#, bubbles: String) -> String {
    """
    {"jsonrpc":"2.0","id":1,"result":{"structuredContent":{"version":1,"goblin":"gumption","empty":false,
    "main":\(main),"line":"8 asks tried","bubbles":[\(bubbles)]}}}
    """
  }

  static let macro = """
    {"jsonrpc":"2.0","id":1,"result":{"structuredContent":{"version":1,"goblin":"macro","empty":false,
    "main":{"value":"1,420","label":"calories"},"line":"4 things logged today",
    "bubbles":[{"glyph":"egg","value":"86 g","label":"protein"},{"glyph":"soup","value":"1","label":"bowl"}]}}}
    """
}

func text(_ data: Data) -> String {
  String(bytes: data, encoding: .utf8) ?? ""
}

/// For addresses written in the tests.
func address(_ text: String) -> URL {
  guard let url = URL(string: text) else { preconditionFailure("Not an address: \(text)") }
  return url
}
