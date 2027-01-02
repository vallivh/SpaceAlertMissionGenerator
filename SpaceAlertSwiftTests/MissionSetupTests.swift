//
//  MissionSetupTests.swift
//  SpaceAlertSwiftTests
//

import Foundation
import Testing
@testable import SpaceAlertSwift

@MainActor
struct MissionSetupTests {

    /// A fresh, empty defaults domain per test.
    private func makeDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "MissionSetupTests.\(UUID().uuidString)"))
    }

    @Test func startsWithStandardMissionFor5PlayersAndDefaultVoice() throws {
        let setup = MissionSetup(defaults: try makeDefaults())
        #expect(setup.missionType == .standard)
        #expect(setup.playerCount == .five)
        #expect(setup.settings == MissionType.standard.settings(for: .five))
        #expect(setup.voice == .englishSimone)
    }

    @Test(arguments: MissionType.allCases, PlayerCount.allCases)
    func choosingAPresetSetsAllValues(_ missionType: MissionType, _ players: PlayerCount) throws {
        let setup = MissionSetup(defaults: try makeDefaults())
        setup.missionType = missionType
        setup.playerCount = players
        #expect(setup.settings == missionType.settings(for: players))
        #expect(setup.missionType == missionType)
    }

    @Test func choosingThePlayerCountFirstWorksToo() throws {
        let setup = MissionSetup(defaults: try makeDefaults())
        setup.playerCount = .twoToFour
        setup.missionType = .easyDoubleAction
        #expect(setup.settings == MissionType.easyDoubleAction.settings(for: .twoToFour))
    }

    @Test func choosingCustomKeepsTheValues() throws {
        let setup = MissionSetup(defaults: try makeDefaults())
        setup.missionType = .standardDoubleAction
        setup.missionType = nil
        #expect(setup.settings == MissionType.standardDoubleAction.settings(for: .five))
    }

    @Test func changingThePlayerCountKeepsCustomValues() throws {
        let setup = MissionSetup(defaults: try makeDefaults())
        setup.threatLevel = 11
        setup.playerCount = .twoToFour
        #expect(setup.missionType == nil)
        #expect(setup.threatLevel == 11)
    }

    @Test func changingAValueSwitchesToCustom() throws {
        let changes: [(MissionSetup) -> Void] = [
            { $0.missionLength = 12 },
            { $0.threatLevel = 9 },
            { $0.incomingData = 3 },
            { $0.dataTransfer = 4 },
            { $0.communicationsDown = 30 },
        ]
        for change in changes {
            let setup = MissionSetup(defaults: try makeDefaults())
            setup.playerCount = .twoToFour
            change(setup)
            #expect(setup.missionType == nil)
            #expect(setup.playerCount == .twoToFour)
        }
    }

    @Test func matchingAPresetByHandStaysCustom() throws {
        let setup = MissionSetup(defaults: try makeDefaults())
        setup.threatLevel = 7
        #expect(setup.settings == MissionType.standard.settings(for: .twoToFour))
        #expect(setup.missionType == nil)
    }

    // MARK: 1 player

    @Test func soloMissionsLeaveOutCrewAnnouncements() throws {
        let setup = MissionSetup(defaults: try makeDefaults())
        setup.playerCount = .one
        #expect(setup.missionSettings.incomingData == 0)
        #expect(setup.missionSettings.dataTransfer == 0)
        #expect(setup.missionSettings.communicationsDown == 0)
        #expect(setup.missionSettings.threatLevel == 7)
    }

    @Test func soloCustomMissionKeepsStoredValuesForLater() throws {
        let setup = MissionSetup(defaults: try makeDefaults())
        setup.dataTransfer = 5
        setup.playerCount = .one
        #expect(setup.missionSettings.dataTransfer == 0)
        #expect(setup.dataTransfer == 5)

        setup.playerCount = .five
        #expect(setup.missionSettings.dataTransfer == 5)
    }

    @Test func missionSettingsMatchSettingsWithMorePlayers() throws {
        let setup = MissionSetup(defaults: try makeDefaults())
        setup.playerCount = .twoToFour
        #expect(setup.missionSettings == setup.settings)
    }

    // MARK: Short missions

    @Test func shorteningTheMissionLowersTheThreatLevelTo4() throws {
        let setup = MissionSetup(defaults: try makeDefaults())
        setup.missionLength = 8
        #expect(setup.threatLevel == 4)
        #expect(setup.threatLevelRange == 1...4)
    }

    @Test func lengtheningTheMissionAgainKeepsThreatLevel4() throws {
        let setup = MissionSetup(defaults: try makeDefaults())
        setup.missionLength = 8
        setup.missionLength = 10
        #expect(setup.threatLevel == 4)
        #expect(setup.threatLevelRange == 1...16)
    }

    @Test func threatLevelIsAtMost4InShortMissions() throws {
        let setup = MissionSetup(defaults: try makeDefaults())
        setup.missionType = .training
        setup.threatLevel = 6
        #expect(setup.threatLevel == 4)
    }

    @Test func threatLevelIsNotCappedAtLength9() throws {
        let setup = MissionSetup(defaults: try makeDefaults())
        setup.missionLength = 9
        #expect(setup.threatLevel == 8)
    }

    // MARK: Saving

    @Test func restoresCustomSettingsPlayerCountAndVoice() throws {
        let defaults = try makeDefaults()
        let first = MissionSetup(defaults: defaults)
        first.missionLength = 12
        first.communicationsDown = 33
        first.playerCount = .one
        first.voice = .germanClaudia

        let second = MissionSetup(defaults: defaults)
        #expect(second.missionType == nil)
        #expect(second.playerCount == .one)
        #expect(second.missionLength == 12)
        #expect(second.communicationsDown == 33)
        #expect(second.voice == .germanClaudia)
    }

    @Test func restoresPreset() throws {
        let defaults = try makeDefaults()
        let first = MissionSetup(defaults: defaults)
        first.missionType = .simulation
        first.playerCount = .twoToFour

        let second = MissionSetup(defaults: defaults)
        #expect(second.missionType == .simulation)
        #expect(second.playerCount == .twoToFour)
        #expect(second.settings == MissionType.simulation.settings(for: .twoToFour))
    }

    @Test func presetValuesComeFromTheCurrentTableNotFromStorage() throws {
        let defaults = try makeDefaults()
        defaults.set("standard", forKey: "setup.missionType")
        defaults.set("five", forKey: "setup.playerCount")
        defaults.set(1, forKey: "setup.communicationsDown")

        let setup = MissionSetup(defaults: defaults)
        #expect(setup.settings == MissionType.standard.settings(for: .five))
    }

    @Test func ignoresInvalidStoredValues() throws {
        let defaults = try makeDefaults()
        defaults.set("not a mission type", forKey: "setup.missionType")
        defaults.set("eleven", forKey: "setup.playerCount")
        defaults.set(99, forKey: "setup.missionLength")
        defaults.set("Klingon -- Worf", forKey: "setup.voice")

        let setup = MissionSetup(defaults: defaults)
        #expect(setup.missionType == nil)
        #expect(setup.playerCount == .five)
        #expect(setup.missionLength == 14)
        #expect(setup.voice == .default)
    }

    // MARK: Migration from version 2.0

    @Test(arguments: [
        ("standard4Players", MissionType?.some(.standard), PlayerCount.twoToFour),
        ("standard5Players", .standard, .five),
        ("advanced4Players", nil, .twoToFour),
        ("advanced5Players", nil, .five),
        ("loneWolf", .standard, .one),
        ("training", .training, .five),
        ("custom", nil, .five),
    ])
    func migratesMissionTypesOfVersion2(_ legacy: String, _ missionType: MissionType?, _ players: PlayerCount) throws {
        let defaults = try makeDefaults()
        defaults.set(legacy, forKey: "setup.preset")

        let setup = MissionSetup(defaults: defaults)
        #expect(setup.missionType == missionType)
        #expect(setup.playerCount == players)
        #expect(defaults.string(forKey: "setup.preset") == nil)

        let restored = MissionSetup(defaults: defaults)
        #expect(restored.missionType == missionType)
        #expect(restored.playerCount == players)
    }

    @Test func advancedMissionKeepsItsValuesAsCustom() throws {
        let defaults = try makeDefaults()
        defaults.set("advanced5Players", forKey: "setup.preset")
        defaults.set(14, forKey: "setup.missionLength")
        defaults.set(12, forKey: "setup.threatLevel")
        defaults.set(2, forKey: "setup.incomingData")
        defaults.set(6, forKey: "setup.dataTransfer")
        defaults.set(50, forKey: "setup.communicationsDown")

        let setup = MissionSetup(defaults: defaults)
        #expect(setup.missionType == nil)
        #expect(setup.settings == MissionSettings(missionLength: 14, threatLevel: 12, incomingData: 2,
                                                  dataTransfer: 6, communicationsDown: 50))
    }
}
