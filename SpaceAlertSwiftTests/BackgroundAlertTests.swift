//
//  BackgroundAlertTests.swift
//  SpaceAlertSwiftTests
//

import Testing
@testable import SpaceAlertSwift

struct BackgroundAlertTests {

    /// 10 minutes with both rolls 0: p2 = 205 s, p3 = 385 s, end = 600 s.
    private let phases = PhaseTimes(missionLength: 10, secondPhaseRoll: .zero, thirdPhaseRoll: .zero)

    @Test(arguments: [
        (0, 1), (204_990, 1), (205_000, 2), (384_990, 2), (385_000, 3), (599_990, 3),
    ])
    func alarmSwitchesExactlyAtPhaseStart(milliseconds: Int, phase: Int) {
        #expect(BackgroundAlert.cue(at: .milliseconds(milliseconds), phases: phases) == .redAlert(phase: phase))
    }

    @Test func shortMissionSwitchesAtThirdPhaseToo() {
        // 7 minutes: p3 = 385 s lies before end = 420 s.
        let short = PhaseTimes(missionLength: 7, secondPhaseRoll: .zero, thirdPhaseRoll: .zero)
        #expect(BackgroundAlert.cue(at: .seconds(400), phases: short) == .redAlert(phase: 3))
    }

    @Test(arguments: [(0, 0.2), (300, 0.55), (600, 0.9)])
    func volumeRisesOverTheMission(seconds: Int, volume: Double) {
        let actual = BackgroundAlert.volume(at: .seconds(seconds), end: .seconds(600), isDucked: false)
        #expect(abs(actual - volume) < 1e-9)
    }

    @Test func duckedVolumeIsAShareOfTheNormalVolume() {
        let normal = BackgroundAlert.volume(at: .seconds(300), end: .seconds(600), isDucked: false)
        let ducked = BackgroundAlert.volume(at: .seconds(300), end: .seconds(600), isDucked: true)
        #expect(abs(ducked - normal * BackgroundAlert.duckFactor) < 1e-9)
    }
}
