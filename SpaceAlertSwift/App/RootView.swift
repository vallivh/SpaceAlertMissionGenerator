//
//  RootView.swift
//  SpaceAlert
//

import os
import SwiftUI

/// The Setup screen. About opens as a sheet; a started mission covers the whole screen.
///
/// Start prepares the mission here, so the mission screen opens with a mission that is ready
/// to play.
struct RootView: View {
    private static let logger = Logger(subsystem: "SpaceAlertSwift", category: "Mission")

    @State private var setup = MissionSetup()
    @State private var isShowingAbout = false
    @State private var isPreparing = false
    @State private var session: MissionSession?
    @State private var isShowingLoadError = false

    var body: some View {
        NavigationStack {
            SetupView(setup: setup, isPreparing: isPreparing) {
                Task { await prepareMission() }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("About", systemImage: "info.circle") {
                        isShowingAbout = true
                    }
                }
            }
        }
        .sheet(isPresented: $isShowingAbout) {
            NavigationStack {
                AboutView(voice: setup.voice)
            }
        }
        .fullScreenCover(item: $session) { session in
            MissionView(session: session)
        }
        .alert("The mission could not be prepared", isPresented: $isShowingLoadError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The sounds of the selected voice could not be loaded.")
        }
    }

    private func prepareMission() async {
        guard !isPreparing else { return }
        isPreparing = true
        defer { isPreparing = false }
        do {
            session = try await MissionSession.prepare(settings: setup.missionSettings, voice: setup.voice)
        } catch {
            Self.logger.error("Cannot prepare the mission: \(String(describing: error), privacy: .public)")
            isShowingLoadError = true
        }
    }
}

#Preview {
    RootView()
}
