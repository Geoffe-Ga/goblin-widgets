import Foundation

/// The addresses of the Workshop's hosted goblins and of this app's sign-in.
public struct Workshop: Sendable {
  public var origin: URL
  public var accountOrigin: URL
  /// The app's own scheme, so that the sign-in page can hand the answer back to it.
  public var redirect: URL

  public init(origin: URL, accountOrigin: URL, redirect: URL) {
    self.origin = origin
    self.accountOrigin = accountOrigin
    self.redirect = redirect
  }

  public static let live = Workshop(
    origin: address("https://geoffe-gallinger.com"),
    accountOrigin: address("https://auth.geoffe-gallinger.com"),
    redirect: address("com.creekmasons.goblinwidgets:/oauth/callback")
  )

  /// For addresses written in this file. A typing mistake stops the first test that runs.
  private static func address(_ text: StaticString) -> URL {
    guard let url = URL(string: "\(text)") else { preconditionFailure("Not an address: \(text)") }
    return url
  }

  private func path(_ goblin: Goblin) -> String { "workshop/\(goblin.rawValue)-goblin/mcp" }

  /// The goblin's server. Its address is also the audience that its tokens must carry.
  public func server(_ goblin: Goblin) -> URL {
    origin.appending(path: path(goblin))
  }

  /// Where the goblin's server says who signs people in for it (RFC 9728).
  public func resourceMetadata(_ goblin: Goblin) -> URL {
    origin.appending(path: ".well-known/oauth-protected-resource/" + path(goblin))
  }

  /// This app's read-only client for the goblin: a metadata document on the account service.
  public func clientID(_ goblin: Goblin) -> String {
    accountOrigin.appending(path: "oauth/clients/\(goblin.rawValue)-widgets.json").absoluteString
  }
}
