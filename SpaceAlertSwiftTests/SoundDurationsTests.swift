//
//  SoundDurationsTests.swift
//  SpaceAlertSwiftTests
//

import Testing
@testable import SpaceAlertSwift

struct SoundDurationsTests {

    @Test(arguments: VoicePack.allCases)
    func everyMeasuredCueHasPositiveLength(_ voice: VoicePack) async throws {
        let durations = try await SoundDurations.load(voice: voice)
        for cue in MissionGenerator.measuredCues {
            #expect(durations.duration(of: cue) > .zero, "\(cue.fileName) in \(voice.directoryName)")
        }
    }

    /// Sanity check against docs/missionsgenerator.md: "Data transfer" takes 9.1 to 13.5 s.
    /// The spec rounds to 0.1 s (Czech -- Ales measures 9.06 s), so the bounds are widened by 0.05 s.
    @Test(arguments: VoicePack.allCases)
    func dataTransferLengthIsPlausible(_ voice: VoicePack) async throws {
        let durations = try await SoundDurations.load(voice: voice)
        let length = durations.duration(of: .dataTransfer)
        #expect(length >= .milliseconds(9_050) && length <= .milliseconds(13_550),
                "\(voice.directoryName): \(length)")
    }

    @Test(arguments: VoicePack.allCases)
    func generatesMissionWithRealLengths(_ voice: VoicePack) async throws {
        let durations = try await SoundDurations.load(voice: voice)
        let settings = MissionPreset.advanced5Players.settings
        var generator = SeededGenerator(seed: 1)
        let mission = MissionGenerator.generate(settings: settings, soundDuration: durations.duration(of:),
                                                using: &generator)
        #expect(mission.phases.end == .seconds(60 * settings.missionLength))
        #expect(mission.events.contains { $0.kind == .operationEnded })
        #expect(!mission.threats.isEmpty)
    }

    /// `measuredCues` must list every cue the generator asks for, or `duration(of:)` stops the app.
    @Test(arguments: TestMissions.manySeeds)
    func measuredCuesCoverEveryRequestedCue(_ settings: MissionSettings) {
        for seed in TestMissions.seeds.prefix(50) {
            var requested: Set<SoundCue> = []
            var generator = SeededGenerator(seed: seed)
            _ = MissionGenerator.generate(settings: settings, soundDuration: { cue in
                requested.insert(cue)
                return TestMissions.soundDuration(cue)
            }, using: &generator)
            #expect(requested.isSubset(of: MissionGenerator.measuredCues),
                    "not listed: \(requested.subtracting(MissionGenerator.measuredCues).map(\.fileName))")
        }
    }
}
