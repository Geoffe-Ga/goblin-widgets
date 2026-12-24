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
  /// A calm sentence for each goblin that couldn't be read or connected.
  private(set) var notes: [Goblin: String] = [:]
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
    let extra = BackgroundTime()
    defer { extra.end() }
    let look = await Live.reader.look(at: goblin, now: .now)
    looks[goblin] = look
    switch look.failure {
    case .notReady: notes[goblin] = "\(goblin.name) can’t send its numbers to widgets yet."
    case .notAllowed: notes[goblin] = "\(goblin.name) isn’t letting this app read it yet."
    case .needsSignIn, .tryLater, nil: notes[goblin] = nil
    }
  }

  func connect(_ goblin: Goblin, with session: WebAuthenticationSession) async {
    guard busy.insert(goblin).inserted else { return }
    defer { busy.remove(goblin) }
    notes[goblin] = nil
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
      if !isSignedIn(goblin) { notes[goblin] = Self.couldNotConnect(goblin) }
      WidgetCenter.shared.reloadTimelines(ofKind: "goblin." + goblin.rawValue)
    } catch ASWebAuthenticationSessionError.canceledLogin {
      // Closing the page is an answer, not a problem.
    } catch {
      notes[goblin] = Self.couldNotConnect(goblin)
    }
  }

  private static func couldNotConnect(_ goblin: Goblin) -> String {
    "\(goblin.name) couldn’t connect just now. Nothing in it was changed."
  }

  func disconnect(_ goblin: Goblin) {
    Live.signOut(of: goblin)
    looks[goblin] = nil
    notes[goblin] = nil
    WidgetCenter.shared.reloadTimelines(ofKind: "goblin." + goblin.rawValue)
  }
}

/// A moment that iOS grants after the app has left the screen.
@MainActor
private final class BackgroundTime {
  private var id = UIBackgroundTaskIdentifier.invalid

  init() {
    // iOS ends an app that keeps the moment past its limit, so it is given back when time is up.
    id = UIApplication.shared.beginBackgroundTask { [weak self] in self?.end() }
  }

  func end() {
    guard id != .invalid else { return }
    UIApplication.shared.endBackgroundTask(id)
    id = .invalid
  }
}
