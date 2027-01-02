//
//  SetupView.swift
//  SpaceAlert
//

import SwiftUI

/// Mission type, the five mission settings, the voice, and the button that starts the mission.
struct SetupView: View {
    @Bindable var setup: MissionSetup
    /// True while the mission is being prepared; the Start button shows progress and is disabled.
    var isPreparing = false
    var startMission: () -> Void

    var body: some View {
        Form {
            Section {
                Picker("Players", selection: $setup.playerCount) {
                    ForEach(PlayerCount.allCases, id: \.self) { playerCount in
                        Text(playerCount.title).tag(playerCount)
                    }
                }
                .pickerStyle(.automatic)
                
                Picker("Mission Type", selection: $setup.missionType) {
                    Section {
                        Text("Custom").tag(MissionType?.none)
                    }
                    Section("Base Game") {
                        missionTypeRows(MissionType.allCases.filter { !$0.isDoubleAction })
                    }
                    Section("Double Action – The New Frontier") {
                        missionTypeRows(MissionType.allCases.filter(\.isDoubleAction))
                    }
                }
                .pickerStyle(.navigationLink)

            }

            Section("Settings") {
                Stepper(value: $setup.missionLength, in: MissionSettings.missionLengthRange) {
                    LabeledContent("Mission Length", value: "\(setup.missionLength) min")
                }
                Stepper(value: $setup.threatLevel, in: setup.threatLevelRange) {
                    // The maximum changes with the mission length (4 in short missions).
                    LabeledContent("Threat Level", value: "\(setup.threatLevel)/\(setup.threatLevelRange.upperBound)")
                }
                // Solo players ignore these announcements, so they are hidden and left out.
                if setup.playerCount.hasCrewAnnouncements {
                    Stepper(value: $setup.incomingData, in: MissionSettings.incomingDataRange) {
                        LabeledContent("Incoming Data", value: setup.incomingData, format: .number)
                    }
                    Stepper(value: $setup.dataTransfer, in: MissionSettings.dataTransferRange) {
                        LabeledContent("Data Transfer", value: setup.dataTransfer, format: .number)
                    }
                    VStack {
                        LabeledContent("Communications Down", value: "\(setup.communicationsDown) s")
                        Slider(value: communicationsDown, in: sliderRange(MissionSettings.communicationsDownRange)) {
                            Text("Communications Down")
                        } minimumValueLabel: {
                            Text(verbatim: "\(MissionSettings.communicationsDownRange.lowerBound)")
                        } maximumValueLabel: {
                            Text(verbatim: "\(MissionSettings.communicationsDownRange.upperBound)")
                        }
                    }
                }
            }

            Section {
                Picker("Voice", selection: $setup.voice) {
                    ForEach(VoicePack.allCases) { voice in
                        Text(verbatim: voice.title).tag(voice)
                    }
                }
                .pickerStyle(.navigationLink)
            }
        }
        .navigationTitle("Prepare mission")
        .safeAreaInset(edge: .bottom) {
            Button(action: startMission) {
                HStack(spacing: 8) {
                    if isPreparing {
                        ProgressView()
                    }
                    Text(isPreparing ? "Preparing Mission…" : "Start Mission")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isPreparing)
            .padding()
        }
    }

    private func missionTypeRows(_ missionTypes: [MissionType]) -> some View {
        ForEach(missionTypes, id: \.self) { missionType in
            Text(missionType.title).tag(Optional(missionType))
        }
    }

    /// The slider works with `Double`; the setting is a whole number of seconds.
    /// Rounding here instead of `step: 1` avoids 101 tick marks under the slider.
    private var communicationsDown: Binding<Double> {
        Binding(
            get: { Double(setup.communicationsDown) },
            set: { setup.communicationsDown = Int($0.rounded()) }
        )
    }

    private func sliderRange(_ range: ClosedRange<Int>) -> ClosedRange<Double> {
        Double(range.lowerBound)...Double(range.upperBound)
    }
}

extension MissionType {
    /// Display name. "Easy" and "Standard" are the levels of the Double Action recordings.
    var title: LocalizedStringResource {
        switch self {
        case .training: "Training (2 Phases)"
        case .simulation: "Simulation"
        case .standard: "Standard"
        case .easyDoubleAction: "Easy Double Action"
        case .standardDoubleAction: "Standard Double Action"
        }
    }
}

extension PlayerCount {
    var title: LocalizedStringResource {
        switch self {
        case .five: "5 Players"
        case .twoToFour: "2–4 Players"
        case .one: "1 Player"
        }
    }
}

extension VoicePack {
    /// Display name, e.g. "English – Simone".
    var title: String {
        rawValue.replacingOccurrences(of: " -- ", with: " – ")
    }
}

#Preview {
    NavigationStack {
        SetupView(setup: MissionSetup(defaults: UserDefaults(suiteName: "preview") ?? .standard), startMission: {})
    }
}
