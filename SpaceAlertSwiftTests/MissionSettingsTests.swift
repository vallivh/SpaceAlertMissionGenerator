//
//  MissionSettingsTests.swift
//  SpaceAlertSwiftTests
//

import Testing
@testable import SpaceAlertSwift

struct MissionSettingsTests {

    /// Preset table from docs/missionsgenerator.md: length, threat, data, transfers, comms down.
    @Test(arguments: [
        (MissionPreset.training, [7, 3, 2, 2, 0]),
        (.standard4Players, [10, 7, 2, 3, 45]),
        (.standard5Players, [10, 8, 2, 3, 45]),
        (.advanced4Players, [14, 10, 2, 6, 50]),
        (.advanced5Players, [14, 12, 2, 6, 50]),
        (.loneWolf, [10, 7, 0, 0, 0]),
    ])
    func presetMatchesSpec(_ preset: MissionPreset, _ expected: [Int]) {
        let settings = preset.settings
        #expect([settings.missionLength, settings.threatLevel, settings.incomingData,
                 settings.dataTransfer, settings.communicationsDown] == expected)
    }

    @Test func everyPresetIsInTheTable() {
        #expect(MissionPreset.allCases.count == 6)
    }

    @Test(arguments: [(7, true), (8, true), (9, false), (14, false)])
    func shortMissionsLastAtMostEightMinutes(_ length: Int, _ isShort: Bool) {
        let settings = MissionSettings(missionLength: length, threatLevel: 4, incomingData: 0,
                                       dataTransfer: 0, communicationsDown: 0)
        #expect(settings.isShort == isShort)
    }

    @Test func shortMissionClampsThreatLevelWithoutWritingBack() {
        let settings = MissionSettings(missionLength: 8, threatLevel: 9, incomingData: 0,
                                       dataTransfer: 0, communicationsDown: 0)
        #expect(settings.effectiveThreatLevel == 4)
        #expect(settings.threatLevel == 9)
    }

    @Test func shortMissionKeepsLowThreatLevel() {
        #expect(MissionPreset.training.settings.effectiveThreatLevel == 3)
    }

    @Test func longMissionKeepsThreatLevel() {
        let settings = MissionSettings(missionLength: 9, threatLevel: 16, incomingData: 0,
                                       dataTransfer: 0, communicationsDown: 0)
        #expect(settings.effectiveThreatLevel == 16)
    }

    @Test func inputsAreClampedToSliderRanges() {
        let low = MissionSettings(missionLength: 0, threatLevel: 0, incomingData: -1,
                                  dataTransfer: -1, communicationsDown: -1)
        #expect(low == MissionSettings(missionLength: 7, threatLevel: 1, incomingData: 0,
                                       dataTransfer: 0, communicationsDown: 0))
        let high = MissionSettings(missionLength: 20, threatLevel: 20, incomingData: 9,
                                   dataTransfer: 20, communicationsDown: 200)
        #expect(high == MissionSettings(missionLength: 14, threatLevel: 16, incomingData: 5,
                                        dataTransfer: 10, communicationsDown: 100))
    }
}

struct PhaseTimesTests {

    /// Phase table from docs/missionsgenerator.md, all values in milliseconds:
    /// length (minutes), roll p2, roll p3, p2, p3, end.
    @Test(arguments: [
        [7, 0, 0, 205_000, 385_000, 420_000],
        [10, 0, 0, 205_000, 385_000, 600_000],
        [10, 35_990, 45_990, 240_990, 466_980, 600_000],
        [12, 1_000, 2_000, 246_000, 428_000, 720_000],
        [14, 0, 0, 285_000, 465_000, 840_000],
    ])
    func phaseTableMatchesSpec(_ row: [Int]) {
        let phases = PhaseTimes(missionLength: row[0],
                                secondPhaseRoll: .milliseconds(row[1]),
                                thirdPhaseRoll: .milliseconds(row[2]))
        #expect(phases.secondPhase == .milliseconds(row[3]))
        #expect(phases.thirdPhase == .milliseconds(row[4]))
        #expect(phases.end == .milliseconds(row[5]))
    }

    @Test func randomPhasesStayWithinRollBounds() {
        var generator = SeededGenerator(seed: 1)
        for _ in 0..<500 {
            let phases = PhaseTimes(missionLength: 10, using: &generator)
            #expect((Duration.milliseconds(205_000)...Duration.milliseconds(240_990)).contains(phases.secondPhase))
            let phase2Length = phases.thirdPhase - phases.secondPhase
            #expect((Duration.milliseconds(180_000)...Duration.milliseconds(225_990)).contains(phase2Length))
            #expect(phases.secondPhase.components.attoseconds % 10_000_000_000_000_000 == 0,
                    "rolls must stay in 10 ms steps")
        }
    }

    @Test func sameSeedGivesSamePhases() {
        var first = SeededGenerator(seed: 42)
        var second = SeededGenerator(seed: 42)
        #expect(PhaseTimes(missionLength: 12, using: &first) == PhaseTimes(missionLength: 12, using: &second))
    }
}
