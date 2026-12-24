import Foundation

#if canImport(FoundationNetworking)
  import FoundationNetworking
#endif

/// Asks a goblin's server for its dashboard, through the one read-only tool.
public struct DashboardClient: Sendable {
  let workshop: Workshop
  let transport: any HTTPTransport

  public init(workshop: Workshop, transport: any HTTPTransport) {
    self.workshop = workshop
    self.transport = transport
  }

  /// - Parameter timeZone: decides which day is today for the goblins that ask for it.
  public func dashboard(
    for goblin: Goblin,
    accessToken: String,
    timeZone: TimeZone = .current
  ) async throws(GoblinError) -> Dashboard {
    let answer: HTTPAnswer
    do {
      let server = workshop.server(goblin)
      answer = try await transport.send(
        Self.request(for: goblin, at: server, token: accessToken, timeZone: timeZone)
      )
    } catch {
      throw .tryLater
    }
    switch answer.status {
    case 200: return try Self.dashboard(in: answer.body, for: goblin)
    case 401: throw .needsSignIn
    case 403: throw .notAllowed
    default: throw .tryLater
    }
  }

  static func request(for goblin: Goblin, at url: URL, token: String, timeZone: TimeZone) -> URLRequest {
    var request = URLRequest(url: url, timeoutInterval: 20)
    request.httpMethod = "POST"
    request.cachePolicy = .reloadIgnoringLocalCacheData
    request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue("application/json, text/event-stream", forHTTPHeaderField: "Accept")
    request.setValue("2025-06-18", forHTTPHeaderField: "MCP-Protocol-Version")
    // The others keep the account's own time zone and refuse an argument they don't know.
    let arguments = goblin.takesTimeZone ? ["timezone": timeZone.identifier] : [:]
    let call = ToolCall(params: ToolParameters(name: goblin.dashboardTool, arguments: arguments))
    request.httpBody = try? JSONEncoder().encode(call)
    return request
  }

  static func dashboard(in body: Data, for goblin: Goblin) throws(GoblinError) -> Dashboard {
    let json = message(in: body)
    let decoder = JSONDecoder()
    // The version comes first: a later version may have another shape altogether.
    guard
      let version = try? decoder.decode(Envelope<ContractVersion>.self, from: json).result,
      version.isError != true,
      version.structuredContent?.version == Dashboard.supportedVersion,
      let dashboard = try? decoder.decode(Envelope<Dashboard>.self, from: json).result?.structuredContent,
      dashboard.goblin == goblin
    else { throw .notReady }
    return PrivacyFilter.apply(to: dashboard)
  }

  /// A server may answer with plain JSON or with an event stream that holds it.
  static func message(in body: Data) -> Data {
    guard let text = String(bytes: body, encoding: .utf8) else { return body }
    guard !text.drop(while: \.isWhitespace).hasPrefix("{") else { return body }
    let events = text.replacing("\r\n", with: "\n").components(separatedBy: "\n\n")
    let messages = events.map { event in
      event.split(separator: "\n")
        .filter { $0.hasPrefix("data:") }
        .map { $0.dropFirst(5).drop { $0 == " " } }
        .joined(separator: "\n")
    }
    return Data((messages.last { $0.contains("\"result\"") || $0.contains("\"error\"") } ?? "").utf8)
  }
}

extension Goblin {
  /// Whose tool has a `timezone` argument. Without one it may count by UTC, where it is tomorrow already.
  var takesTimeZone: Bool { self == .habit || self == .gumption }
}

// MARK: - The Model Context Protocol, as far as one tool call needs it

private struct ToolCall: Encodable {
  let jsonrpc = "2.0"
  let id = 1
  let method = "tools/call"
  let params: ToolParameters
}

private struct ToolParameters: Encodable {
  let name: String
  let arguments: [String: String]
}

private struct Envelope<Content: Decodable>: Decodable {
  let result: ToolResult<Content>?
}

private struct ToolResult<Content: Decodable>: Decodable {
  let isError: Bool?
  let structuredContent: Content?
}

private struct ContractVersion: Decodable {
  let version: Int
}
