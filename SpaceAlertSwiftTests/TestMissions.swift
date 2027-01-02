//
//  TestMissions.swift
//  SpaceAlertSwiftTests
//

@testable import SpaceAlertSwift

enum TestMissions {
    /// Settings for the many-seeds tests: all distinct presets, the extremes from
    /// docs/mission-generator.md, and the threat level boundary 4/5 in a long mission.
    static let manySeeds: [MissionSettings] = presets + [
        MissionSettings(missionLength: 7, threatLevel: 16, incomingData: 5, dataTransfer: 10, communicationsDown: 100),
        MissionSettings(missionLength: 14, threatLevel: 16, incomingData: 0, dataTransfer: 0, communicationsDown: 0),
        MissionSettings(missionLength: 9, threatLevel: 4, incomingData: 0, dataTransfer: 0, communicationsDown: 0),
        MissionSettings(missionLength: 9, threatLevel: 5, incomingData: 0, dataTransfer: 0, communicationsDown: 0),
    ]

    /// Every mission type with every player count, without duplicates (Training is the same
    /// for 5 and 2–4 players).
    private static var presets: [MissionSettings] {
        var seen: Set<MissionSettings> = []
        return MissionType.allCases
            .flatMap { missionType in PlayerCount.allCases.map { missionType.settings(for: $0) } }
            .filter { seen.insert($0).inserted }
    }

    /// Seeds per settings in the many-seeds tests.
    static let seeds: Range<UInt64> = 0..<500

    /// Fixed sound lengths as suggested in docs/mission-generator.md.
    static func soundDuration(_ cue: SoundCue) -> Duration {
        switch cue {
        case .dataTransfer: .milliseconds(10_210)
        case .incomingData: .milliseconds(3_810)
        case .firstPhaseEnds, .secondPhaseEnds, .operationEnds: .seconds(9)
        default: .seconds(2)
        }
    }

    /// The mission the real generator makes for `settings` and `seed`.
    static func mission(_ settings: MissionSettings, seed: UInt64) -> Mission {
        var generator = SeededGenerator(seed: seed)
        return MissionGenerator.generate(settings: settings, soundDuration: soundDuration, using: &generator)
    }
}
