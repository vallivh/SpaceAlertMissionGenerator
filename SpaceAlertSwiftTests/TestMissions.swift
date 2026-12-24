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

    /// Fixed sound lengths as suggested in docs/missionsgenerator.md.
    static func soundDuration(_ cue: SoundCue) -> Duration {
        switch cue {
        case .dataTransfer: .milliseconds(10_210)
        case .incomingData: .milliseconds(3_810)
        case .firstPhaseEnds, .secondPhaseEnds, .operationEnds: .seconds(9)
        default: .seconds(2)
        }
    }

    /// Runs every generator step built so far, in the order of the original.
    static func schedule(_ settings: MissionSettings, seed: UInt64)
        -> (builder: ScheduleBuilder, phases: PhaseTimes, outageLengths: [Duration]) {
        var generator = SeededGenerator(seed: seed)
        let phases = PhaseTimes(missionLength: settings.missionLength, using: &generator)
        var builder = ScheduleBuilder(soundDuration: soundDuration)
        builder.addFixedAnnouncements(phases: phases, isShort: settings.isShort)

        let points = ThreatPoints.distribute(settings: settings, using: &generator)
        let order = ThreatZones.zoneOrder(isShort: settings.isShort, using: &generator)
        let threats = ThreatZones.assign(points: points, order: order)
        builder.addThreats(ThreatTimes.schedule(threats, phases: phases, isShort: settings.isShort, using: &generator))

        builder.addIncomingData(count: settings.incomingData, phases: phases, using: &generator)
        builder.addDataTransfers(count: settings.dataTransfer, phases: phases, using: &generator)

        let lengths = CommunicationsOutages.lengths(communicationsDown: settings.communicationsDown, using: &generator)
        builder.addCommunicationsOutages(lengths: lengths, end: phases.end, using: &generator)
        return (builder, phases, lengths)
    }
}
