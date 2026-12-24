//
//  TestMissions.swift
//  SpaceAlertSwiftTests
//

@testable import SpaceAlertSwift

enum TestMissions {
    /// Settings for the many-seeds tests: all presets, the extremes from docs/missionsgenerator.md,
    /// and the threat level boundary 4/5 in a long mission.
    static let manySeeds: [MissionSettings] = MissionPreset.allCases.map(\.settings) + [
        MissionSettings(missionLength: 7, threatLevel: 16, incomingData: 5, dataTransfer: 10, communicationsDown: 100),
        MissionSettings(missionLength: 14, threatLevel: 16, incomingData: 0, dataTransfer: 0, communicationsDown: 0),
        MissionSettings(missionLength: 9, threatLevel: 4, incomingData: 0, dataTransfer: 0, communicationsDown: 0),
        MissionSettings(missionLength: 9, threatLevel: 5, incomingData: 0, dataTransfer: 0, communicationsDown: 0),
    ]

    /// Seeds per settings in the many-seeds tests.
    static let seeds: Range<UInt64> = 0..<500
}
