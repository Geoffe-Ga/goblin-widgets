import AuthenticationServices
import Foundation
import GoblinCore
import GoblinLive
import Observation
import SwiftUI
import UIKit
import WidgetKit

/// Which goblins are connected, and what each one last said.
@MainActor
@Observable
final class Home {
  private(set) var looks: [Goblin: Look] = [:]
  private(set) var busy: Set<Goblin> = []
  /// A calm sentence about a sign-in that didn't finish.
  var note: String?
  var shown: Goblin = .macro

  /// Opened from a widget: goblinwidgets://goblin/macro
  func open(_ url: URL) {
    guard url.scheme == "goblinwidgets", url.host() == "goblin",
      let goblin = Goblin(rawValue: url.lastPathComponent)
    else { return }
    shown = goblin
  }

  func isSignedIn(_ goblin: Goblin) -> Bool {
    looks[goblin].map { $0.source != .signedOut } ?? Live.tokens.isSignedIn(goblin)
  }

  func face(for goblin: Goblin) -> WidgetFace {
    let saved: Source = isSignedIn(goblin) ? .connected(Live.cache.reading(for: goblin)) : .signedOut
    return .make(
      goblin: goblin,
      source: looks[goblin]?.source ?? saved,
      showsNumbers: true,
      now: .now,
      calendar: .current
    )
  }

  func refresh(_ goblin: Goblin) async {
    guard Live.tokens.isSignedIn(goblin) else {
      // A widget may have found out first that the sign-in is over.
      looks[goblin] = nil
      return
    }
    // iOS may suspend the app at any time. This asks for the moment that a renewal needs.
    let extra = UIApplication.shared.beginBackgroundTask()
    defer { UIApplication.shared.endBackgroundTask(extra) }
    let look = await Live.reader.look(at: goblin, now: .now)
    looks[goblin] = look
    switch look.failure {
    case .notReady: note = "\(goblin.name) can’t send its numbers to widgets yet."
    case .notAllowed: note = "This account can’t read \(goblin.name)."
    case .needsSignIn, .tryLater, nil: note = nil
    }
  }

  func connect(_ goblin: Goblin, with session: WebAuthenticationSession) async {
    guard busy.insert(goblin).inserted else { return }
    defer { busy.remove(goblin) }
    note = nil
    do {
      let server = try await Live.signIn.discover(goblin)
      let attempt = try Live.attempt(goblin, server: server)
      let callback = try await session.authenticate(
        using: attempt.page,
        callback: .customScheme("com.creekmasons.goblinwidgets"),
        additionalHeaderFields: [:]
      )
      try Live.store.save(try await Live.signIn.finish(attempt, callback: callback, now: .now), for: goblin)
      await refresh(goblin)
      WidgetCenter.shared.reloadTimelines(ofKind: "goblin." + goblin.rawValue)
    } catch ASWebAuthenticationSessionError.canceledLogin {
      // Closing the page is an answer, not a problem.
    } catch {
      note = "\(goblin.name) couldn’t connect just now. Nothing was changed."
    }
  }

  func disconnect(_ goblin: Goblin) {
    Live.signOut(of: goblin)
    looks[goblin] = nil
    WidgetCenter.shared.reloadTimelines(ofKind: "goblin." + goblin.rawValue)
  }
}
