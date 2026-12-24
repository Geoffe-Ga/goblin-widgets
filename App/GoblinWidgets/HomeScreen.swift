import AuthenticationServices
import GoblinCore
import GoblinLook
import SwiftUI
import UIKit

/// One goblin per page, drawn as its large widget, with the button that connects it.
struct HomeScreen: View {
  @Bindable var home: Home

  var body: some View {
    TabView(selection: $home.shown) {
      ForEach(Goblin.allCases) { goblin in
        GoblinPage(home: home, goblin: goblin).tag(goblin)
      }
    }
    .tabViewStyle(.page(indexDisplayMode: .always))
    .indexViewStyle(.page(backgroundDisplayMode: .always))
    .ignoresSafeArea(edges: .top)
    .background(Color(.systemBackground))
  }
}

struct GoblinPage: View {
  @Environment(\.webAuthenticationSession) private var webSession
  @Environment(\.scenePhase) private var scenePhase
  let home: Home
  let goblin: Goblin

  var body: some View {
    let face = home.face(for: goblin)
    VStack(spacing: 20) {
      Spacer()
      HomeFace(face: face, kind: .large)
        .background { HomeBackground(face: face, kind: .large) }
        .clipShape(.rect(cornerRadius: 28))
        .aspectRatio(338 / 354, contentMode: .fit)
        .frame(maxWidth: 380)
      button
      Text(verbatim: home.notes[goblin] ?? tip)
        .font(.footnote)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
        .frame(minHeight: 40, alignment: .top)
      Spacer()
    }
    .padding(.horizontal, 24)
    .task(id: scenePhase) {
      if scenePhase == .active { await home.refresh(goblin) }
    }
  }

  private var tip: String {
    home.isSignedIn(goblin)
      ? "To add it, touch and hold your Home Screen, then tap Edit and Add Widget."
      : "Connecting lets the widget read \(goblin.name). It can’t change anything."
  }

  @ViewBuilder
  private var button: some View {
    if home.isSignedIn(goblin) {
      Button("Disconnect", role: .destructive) { home.disconnect(goblin) }
        .buttonStyle(.bordered)
        .controlSize(.large)
    } else {
      Button {
        Task { await home.connect(goblin, with: webSession) }
      } label: {
        Text(verbatim: "Connect \(goblin.name)").frame(maxWidth: .infinity, minHeight: 32)
      }
      .buttonStyle(.borderedProminent)
      .buttonBorderShape(.capsule)
      .controlSize(.large)
      .tint(.primary)
      .foregroundStyle(Color(.systemBackground))
      .disabled(home.busy.contains(goblin))
    }
  }
}
