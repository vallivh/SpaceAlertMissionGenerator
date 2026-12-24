//
//  ThreatPointsTests.swift
//  SpaceAlertSwiftTests
//

import Testing
@testable import SpaceAlertSwift

struct ThreatPointsTests {

    private func settings(length: Int, threatLevel: Int) -> MissionSettings {
        MissionSettings(missionLength: length, threatLevel: threatLevel, incomingData: 0,
                        dataTransfer: 0, communicationsDown: 0)
    }

    /// Runs `distribute` with fixed rolls and records the range of every roll.
    private func distribute(_ settings: MissionSettings, rolls: [Int]) -> (points: [Int], ranges: [Int]) {
        var remaining = rolls
        var ranges: [Int] = []
        let points = ThreatPoints.distribute(settings: settings) { upperBound in
            ranges.append(upperBound)
            return remaining.removeFirst()
        }
        #expect(remaining.isEmpty, "not all rolls used")
        return (points, ranges)
    }

    // MARK: Fixed rolls

    @Test func pointsAlternateBetweenPhases() {
        // T+3, then phase 2 slot 1 (T+6), then phase 1 slot 0 (T+1).
        let result = distribute(settings(length: 10, threatLevel: 3), rolls: [2, 1, 0])
        #expect(result.points == [1, 0, 1, 0, 0, 1, 0, 0])
        #expect(result.ranges == [8, 4, 4])
    }

    @Test func firstPointInPhase2SwitchesToPhase1() {
        let result = distribute(settings(length: 10, threatLevel: 2), rolls: [7, 3])
        #expect(result.points == [0, 0, 0, 1, 0, 0, 0, 1])
    }

    @Test func fullSlotIsRolledAgainInSamePhase() {
        // Max 1 per slot. Third point hits the full T+3, the retry stays in phase 1.
        let result = distribute(settings(length: 10, threatLevel: 3), rolls: [2, 1, 2, 3])
        #expect(result.points == [0, 0, 1, 1, 0, 1, 0, 0])
        #expect(result.ranges == [8, 4, 4, 4])
    }

    @Test func aboveFourASlotTakesTwoPoints() {
        // T+1, T+5, T+1, T+5, then T+1 is full and the retry lands on T+2.
        let result = distribute(settings(length: 10, threatLevel: 5), rolls: [0, 0, 0, 0, 0, 1])
        #expect(result.points == [2, 1, 0, 0, 2, 0, 0, 0])
        #expect(result.ranges == [8, 4, 4, 4, 4, 4])
    }

    @Test func shortMissionStaysInPhase1() {
        let result = distribute(settings(length: 8, threatLevel: 3), rolls: [3, 3, 0, 1])
        #expect(result.points == [1, 1, 0, 1, 0, 0, 0, 0])
        #expect(result.ranges == [4, 4, 4, 4])
    }

    @Test func shortMissionCapsThreatLevelBeforeSlotMaximum() {
        // Threat level 9 is capped to 4, so every slot holds at most 1 point.
        let result = distribute(settings(length: 7, threatLevel: 9), rolls: [0, 0, 1, 1, 2, 3])
        #expect(result.points == [1, 1, 1, 1, 0, 0, 0, 0])
    }

    // MARK: Properties over many seeds

    private static let cases: [MissionSettings] = MissionPreset.allCases.map(\.settings) + [
        MissionSettings(missionLength: 7, threatLevel: 16, incomingData: 5, dataTransfer: 10, communicationsDown: 100),
        MissionSettings(missionLength: 14, threatLevel: 16, incomingData: 0, dataTransfer: 0, communicationsDown: 0),
        MissionSettings(missionLength: 9, threatLevel: 4, incomingData: 0, dataTransfer: 0, communicationsDown: 0),
        MissionSettings(missionLength: 9, threatLevel: 5, incomingData: 0, dataTransfer: 0, communicationsDown: 0),
    ]

    @Test(arguments: cases)
    func propertiesHoldForManySeeds(_ settings: MissionSettings) {
        for seed in 0..<500 as Range<UInt64> {
            var generator = SeededGenerator(seed: seed)
            let points = ThreatPoints.distribute(settings: settings, using: &generator)
            let phase1 = points[0..<4].reduce(0, +)
            let phase2 = points[4..<8].reduce(0, +)

            #expect(phase1 + phase2 == settings.effectiveThreatLevel)
            #expect(points.allSatisfy { $0 <= (settings.effectiveThreatLevel > 4 ? 2 : 1) })
            if settings.isShort {
                #expect(phase2 == 0)
            } else {
                #expect(abs(phase1 - phase2) <= 1)
            }
        }
    }

    @Test func threatLevel16FillsEverySlotWithTwo() {
        var generator = SeededGenerator(seed: 7)
        #expect(ThreatPoints.distribute(settings: settings(length: 14, threatLevel: 16), using: &generator)
                == Array(repeating: 2, count: 8))
    }

    @Test func sameSeedGivesSamePoints() {
        var first = SeededGenerator(seed: 3)
        var second = SeededGenerator(seed: 3)
        let settings = MissionPreset.advanced5Players.settings
        #expect(ThreatPoints.distribute(settings: settings, using: &first)
                == ThreatPoints.distribute(settings: settings, using: &second))
    }
}
