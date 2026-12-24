//
//  ThreatTimesTests.swift
//  SpaceAlertSwiftTests
//

import Testing
@testable import SpaceAlertSwift

struct ThreatTimesTests {

    private func normal(_ turn: Int, _ zone: Zone = .red) -> Threat {
        Threat(turn: turn, isSerious: false, zone: zone)
    }

    /// Times without jitter. `ambush` answers every ambush roll.
    private func times(_ threats: [Threat], phases: PhaseTimes, isShort: Bool = false,
                       ambush: Bool = false) -> [ScheduledThreat] {
        ThreatTimes.schedule(threats, phases: phases, isShort: isShort,
                             rollAmbush: { ambush }, jitter: { .zero })
    }

    // MARK: Threat time table from docs/missionsgenerator.md, in microseconds

    @Test(arguments: [
        (10, 0, 0,
         [12_812_500, 38_437_500, 64_062_500, 89_687_500, 216_250_000, 238_750_000, 261_250_000, 283_750_000],
         [155_000_000, 335_000_000]),
        (10, 35_990, 45_990,
         [15_061_875, 45_185_625, 75_309_375, 105_433_125, 255_114_375, 283_363_125, 311_611_875, 339_860_625],
         [190_990_000, 416_980_000]),
        (14, 0, 0,
         [17_812_500, 53_437_500, 89_062_500, 124_687_500, 296_250_000, 318_750_000, 341_250_000, 363_750_000],
         [235_000_000, 415_000_000]),
    ])
    func threatTimesMatchSpec(length: Int, rollP2: Int, rollP3: Int, expected: [Int], ambush: [Int]) {
        let phases = PhaseTimes(missionLength: length, secondPhaseRoll: .milliseconds(rollP2),
                                thirdPhaseRoll: .milliseconds(rollP3))
        let scheduled = times((1...8).map { normal($0) }, phases: phases)
        #expect(scheduled.map(\.time) == expected.map { .microseconds($0) })
        #expect(ThreatTimes.ambushTime(turn: 4, phases: phases) == .microseconds(ambush[0]))
        #expect(ThreatTimes.ambushTime(turn: 8, phases: phases) == .microseconds(ambush[1]))
    }

    // MARK: Rules

    private let phases = PhaseTimes(missionLength: 10, secondPhaseRoll: .zero, thirdPhaseRoll: .zero)

    @Test func kCountsOnlyOccupiedSlotsAndRestartsInPhase2() {
        let scheduled = times([normal(2), normal(3), normal(7)], phases: phases)
        // Phase 1: k = 0, 1. Phase 2: k = 0.
        #expect(scheduled.map(\.time) == [.microseconds(12_812_500), .microseconds(38_437_500),
                                          .microseconds(216_250_000)])
    }

    @Test func onlyTheFirstCandidateBecomesAnAmbush() {
        let scheduled = times([normal(4), normal(8)], phases: phases, ambush: true)
        #expect(scheduled.map(\.isAmbush) == [true, false])
        #expect(scheduled[0].time == .seconds(155))
        #expect(scheduled[1].time == .microseconds(216_250_000))
    }

    @Test func failedRollLeavesTheNextCandidate() {
        var answers = [false, true]
        let scheduled = ThreatTimes.schedule([normal(4), normal(8)], phases: phases, isShort: false,
                                             rollAmbush: { answers.removeFirst() }, jitter: { .zero })
        #expect(scheduled.map(\.isAmbush) == [false, true])
        #expect(scheduled[1].time == .seconds(335))
    }

    @Test(arguments: [
        Threat(turn: 4, isSerious: true, zone: .red),
        Threat(turn: 4, isSerious: false, zone: .internal),
        Threat(turn: 3, isSerious: false, zone: .red),
        Threat(turn: 5, isSerious: false, zone: .red),
    ])
    func noAmbushForOtherThreats(_ threat: Threat) {
        var rolls = 0
        let scheduled = ThreatTimes.schedule([threat], phases: phases, isShort: false,
                                             rollAmbush: { rolls += 1; return true }, jitter: { .zero })
        #expect(!scheduled[0].isAmbush)
        #expect(rolls == 0, "the 1/3 roll is only made for candidates")
    }

    @Test func noAmbushInShortMissions() {
        #expect(!times([normal(4)], phases: phases, isShort: true, ambush: true)[0].isAmbush)
    }

    @Test func jitterIsAddedToAmbushToo() {
        let scheduled = ThreatTimes.schedule([normal(4)], phases: phases, isShort: false,
                                             rollAmbush: { true }, jitter: { .seconds(3) })
        #expect(scheduled[0].time == .seconds(158))
    }

    // MARK: Sounds

    @Test func externalThreatSounds() {
        var builder = ScheduleBuilder(soundDuration: { _ in .seconds(1) })
        let threat = Threat(turn: 3, isSerious: true, zone: .blue)
        builder.addThreats([ScheduledThreat(threat: threat, time: .seconds(40), isAmbush: false)])
        #expect(builder.events.map(\.kind) == [.threat(threat)])
        #expect(builder.events[0].sounds.map(\.cue) == [
            .alert, .turn(3), .seriousThreat, .zoneBlue, .repeat, .turn(3), .seriousThreat, .zoneBlue,
        ])
    }

    @Test func internalThreatSoundsHaveNoZone() {
        #expect(Threat(turn: 5, isSerious: false, zone: .internal).announcement == [.turn(5), .internalThreat])
        #expect(Threat(turn: 2, isSerious: true, zone: .internal).announcement == [.turn(2), .seriousInternalThreat])
    }

    // MARK: Over many seeds

    private func ambushCount(_ settings: MissionSettings, seed: UInt64) -> Int {
        var generator = SeededGenerator(seed: seed)
        let phases = PhaseTimes(missionLength: settings.missionLength, using: &generator)
        let points = ThreatPoints.distribute(settings: settings, using: &generator)
        let order = ThreatZones.zoneOrder(isShort: settings.isShort, using: &generator)
        let threats = ThreatZones.assign(points: points, order: order)
        let scheduled = ThreatTimes.schedule(threats, phases: phases, isShort: settings.isShort, using: &generator)
        return scheduled.filter(\.isAmbush).count
    }

    @Test(arguments: MissionPreset.allCases.map(\.settings) + [
        MissionSettings(missionLength: 14, threatLevel: 16, incomingData: 0, dataTransfer: 0, communicationsDown: 0),
    ])
    func atMostOneAmbushAndNoneInShortMissions(_ settings: MissionSettings) {
        for seed in 0..<500 as Range<UInt64> {
            #expect(ambushCount(settings, seed: seed) <= (settings.isShort ? 0 : 1))
        }
    }

    /// The spec expects about 20.6 % for "Standard, 4 Spieler".
    @Test func ambushShareMatchesSpec() {
        let settings = MissionPreset.standard4Players.settings
        let missions = 5_000
        let withAmbush = (0..<UInt64(missions)).filter { ambushCount(settings, seed: $0) > 0 }.count
        let share = Double(withAmbush) / Double(missions)
        #expect((0.18...0.23).contains(share), "ambush share \(share)")
    }
}
