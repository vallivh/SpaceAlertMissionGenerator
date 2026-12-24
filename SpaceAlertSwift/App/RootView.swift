//
//  RootView.swift
//  SpaceAlert
//

import SwiftUI

/// Top-level navigation: Setup, Mission and About tabs.
/// The tab contents are placeholders until the feature views are ported (phase 6).
struct RootView: View {
    var body: some View {
        TabView {
            Text("Setup")
                .tabItem { Label("Setup", systemImage: "slider.horizontal.3") }

            Text("Mission")
                .tabItem { Label("Mission", systemImage: "play.fill") }

            Text("About")
                .tabItem { Label("About", systemImage: "info.circle") }
        }
    }
}

#Preview {
    RootView()
}
