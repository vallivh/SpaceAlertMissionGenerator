//
//  MissionGeneratorTests.swift
//  SpaceAlertSwiftTests
//

import Testing
@testable import SpaceAlertSwift

struct MissionGeneratorTests {

    private static let phase3Kinds: [MissionEventKind] = [
        .secondPhaseEndsIn1Minute, .secondPhaseEndsIn20Seconds, .secondPhaseEndsIn7Seconds, .thirdPhaseBegins,
    ]

    @Test(arguments: TestMissions.manySeeds)
    func sameSeedGivesSameMission(_ settings: MissionSettings) {
        for seed in TestMissions.seeds.prefix(20) {
            #expect(TestMissions.mission(settings, seed: seed) == TestMissions.mission(settings, seed: seed))
        }
    }

    @Test func differentSeedsGiveDifferentMissions() {
        let settings = MissionType.standard.settings(for: .twoToFour)
        #expect(TestMissions.mission(settings, seed: 1) != TestMissions.mission(settings, seed: 2))
    }

    @Test(arguments: TestMissions.manySeeds)
    func propertiesHoldForManySeeds(_ settings: MissionSettings) {
        for seed in TestMissions.seeds {
            let mission = TestMissions.mission(settings, seed: seed)
            let kinds = mission.events.map(\.kind)

            #expect(mission.settings == settings)
            #expect(mission.phases.end == .seconds(60 * settings.missionLength))
            #expect(mission.events.map(\.time) == mission.events.map(\.time).sorted(), "seed \(seed)")
            #expect(mission.events.allSatisfy { $0.time >= .zero })

            // Every threat has its announcement, and there are no others.
            let threatEvents = mission.events.compactMap { event -> Threat? in
                if case .threat(let threat) = event.kind { threat } else { nil }
            }
            #expect(Set(threatEvents) == Set(mission.threats.map(\.threat)))
            #expect(threatEvents.count == mission.threats.count)

            #expect(kinds.filter { $0 == .operationEnded }.count == 1)
            if settings.isShort {
                #expect(!kinds.contains { Self.phase3Kinds.contains($0) }, "seed \(seed)")
            } else {
                #expect(Self.phase3Kinds.allSatisfy { kinds.contains($0) })
            }
        }
    }
}
