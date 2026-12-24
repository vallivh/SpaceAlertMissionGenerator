//
//  MissionPlayerTests.swift
//  SpaceAlertSwiftTests
//

import Testing
@testable import SpaceAlertSwift

@MainActor
struct MissionPlayerTests {

    let clock = TestClock()
    let output = FakeAudioOutput()
    let player: MissionPlayer

    init() {
        player = MissionPlayer(mission: PlayerTestMission.mission, clock: clock, output: output)
    }

    /// Moves the clock on by `duration` and updates the player.
    private func advance(_ duration: Duration) {
        clock.advance(by: duration)
        player.update()
    }

    private func isClose(_ a: Double?, _ b: Double) -> Bool {
        guard let a else { return false }
        return abs(a - b) < 1e-9
    }

    // MARK: Events and sounds

    @Test func eventsFireAtTheirTimes() {
        player.start()
        #expect(player.log.map(\.kind) == [.firstPhaseBegins])

        advance(.milliseconds(9_990))
        #expect(player.log.count == 1)

        advance(.milliseconds(10))
        #expect(player.log.map(\.kind) == [.firstPhaseBegins, .incomingData])
        #expect(player.currentEvent?.kind == .incomingData)
        #expect(player.log.map { MissionTimeline.clockText($0.time) } == ["0:00", "0:10"])
        #expect(player.clockText == "0:10")
    }

    @Test func soundsStartAtTheirOwnStart() {
        player.start()
        #expect(output.announcementCalls == [.play(.beginFirstPhase, .announcement, loops: false, volume: 1)])

        advance(.seconds(20))
        output.finish(.announcement)
        output.removeAllCalls()

        // White noise belongs to the event at 20 s but starts at 22 s.
        advance(.milliseconds(1_990))
        #expect(output.announcementCalls.isEmpty)
        advance(.milliseconds(10))
        #expect(output.announcementCalls == [.play(.whiteNoise, .announcement, loops: true, volume: 0.4)])
        #expect(player.log.last?.kind == .communicationsDown)
    }

    @Test func newSoundStopsThePlayingOne() {
        player.start()
        advance(.seconds(10))
        #expect(output.announcementCalls == [
            .play(.beginFirstPhase, .announcement, loops: false, volume: 1),
            .stop(.announcement),
            .play(.incomingData, .announcement, loops: false, volume: 1),
        ])
    }

    @Test func soundThatEndedIsNotStopped() {
        player.start()
        output.finish(.announcement)
        advance(.seconds(10))
        #expect(output.announcementCalls == [
            .play(.beginFirstPhase, .announcement, loops: false, volume: 1),
            .play(.incomingData, .announcement, loops: false, volume: 1),
        ])
    }

    @Test func whiteNoiseEndsAtCommunicationsRestored() {
        player.start()
        advance(.seconds(22))
        output.removeAllCalls()

        advance(.milliseconds(7_990))
        #expect(output.announcementCalls.isEmpty)
        advance(.milliseconds(10))
        #expect(output.announcementCalls == [
            .stop(.announcement),
            .play(.communicationsRestored, .announcement, loops: false, volume: 1),
        ])
    }

    @Test func lateUpdatePlaysOnlyTheNewestSound() {
        player.start()
        output.removeAllCalls()

        // One update covers 10 s, 20 s and 22 s.
        advance(.seconds(25))
        #expect(output.announcementCalls == [
            .stop(.announcement),
            .play(.whiteNoise, .announcement, loops: true, volume: 0.4),
        ])
        #expect(player.log.map(\.kind) == [.firstPhaseBegins, .incomingData, .communicationsDown])
    }

    // MARK: Pause and resume

    @Test func pauseAndResumeShiftLaterTimes() {
        player.start()
        advance(.seconds(5))
        player.pause()
        #expect(player.status == .paused)

        advance(.seconds(100))
        #expect(player.missionTime == .seconds(5))
        #expect(player.log.count == 1)

        player.resume()
        #expect(player.status == .playing)
        advance(.milliseconds(4_990))
        #expect(player.log.count == 1)
        advance(.milliseconds(10))
        #expect(player.log.last?.kind == .incomingData)
        #expect(player.missionTime == .seconds(10))
    }

    @Test func pausePausesTheSoundAndTheAlarm() {
        player.start()
        output.removeAllCalls()

        player.pause()
        #expect(output.calls == [.pause(.announcement), .pause(.alarm)])

        output.removeAllCalls()
        player.resume()
        #expect(output.calls.prefix(2) == [.resume(.announcement), .resume(.alarm)])
    }

    @Test func resumeDoesNotRestartASoundThatHadEnded() {
        player.start()
        output.finish(.announcement)
        output.removeAllCalls()

        player.pause()
        player.resume()
        #expect(output.announcementCalls.isEmpty)
        #expect(output.calls.prefix(2) == [.pause(.alarm), .resume(.alarm)])
    }

    @Test func systemPausePausesTheMission() {
        player.start()
        advance(.seconds(5))
        output.removeAllCalls()

        output.pauseBySystem()
        #expect(player.status == .paused)
        #expect(output.calls == [.pause(.announcement), .pause(.alarm)])

        // The clock stands until the mission is resumed by hand.
        advance(.seconds(60))
        #expect(player.missionTime == .seconds(5))
        #expect(player.log.count == 1)

        player.resume()
        advance(.seconds(5))
        #expect(player.log.last?.kind == .incomingData)
    }

    @Test func systemPauseBeforeStartDoesNothing() {
        output.pauseBySystem()
        #expect(player.status == .ready)
        #expect(output.calls.isEmpty)
    }

    // MARK: End

    @Test func nothingNewStartsAfterEnd() {
        player.start()
        advance(.seconds(593))
        output.removeAllCalls()

        advance(.seconds(7))
        #expect(player.status == .finished)
        #expect(player.log.last?.kind == .operationEnded)
        #expect(player.clockText == "10:00")
        // operation_ends keeps playing; only the alarm stops.
        #expect(output.calls == [.stop(.alarm)])

        output.removeAllCalls()
        advance(.seconds(10))
        #expect(output.calls.isEmpty)
        #expect(player.log.last?.kind == .operationEnded)
        #expect(player.missionTime == .seconds(600))
    }

    @Test func lateUpdateStopsAtEnd() {
        player.start()
        advance(.seconds(700))
        #expect(player.status == .finished)
        #expect(player.log.last?.kind == .operationEnded)
        #expect(output.announcementCalls.last == .play(.operationEnds, .announcement, loops: false, volume: 1))
    }

    @Test func pauseAfterEndPausesTheSoundForGood() {
        player.start()
        advance(.seconds(600))
        output.removeAllCalls()

        player.pause()
        player.resume()
        #expect(player.status == .finished)
        #expect(output.calls == [.pause(.announcement)])
    }

    // MARK: Alarm

    @Test func alarmSwitchesExactlyAtSecondAndThirdPhase() {
        player.start()
        #expect(output.alarmCues == [.redAlert(phase: 1)])

        advance(.milliseconds(204_990))
        #expect(output.alarmCues == [.redAlert(phase: 1)])
        advance(.milliseconds(10))
        #expect(output.alarmCues == [.redAlert(phase: 1), .redAlert(phase: 2)])

        advance(.milliseconds(179_990))
        #expect(output.alarmCues.count == 2)
        advance(.milliseconds(10))
        #expect(output.alarmCues == [.redAlert(phase: 1), .redAlert(phase: 2), .redAlert(phase: 3)])
    }

    @Test func alarmLoops() {
        player.start()
        #expect(output.calls.contains { call in
            if case .play(.redAlert(1), .alarm, loops: true, _) = call { true } else { false }
        })
    }

    @Test func alarmVolumeFollowsTheFormula() {
        player.start()
        output.finish(.announcement)
        #expect(isClose(output.alarmVolume, 0.2))

        advance(.seconds(300))
        output.finish(.announcement)
        #expect(isClose(output.alarmVolume, 0.2 + 0.7 * 300 / 600))

        advance(.milliseconds(123_450))
        #expect(isClose(output.alarmVolume, 0.2 + 0.7 * 423.45 / 600))
    }

    @Test func alarmIsDuckedExactlyWhileAnotherSoundPlays() {
        player.start()
        // begin_first_phase plays.
        #expect(isClose(output.alarmVolume, 0.2 * BackgroundAlert.duckFactor))

        advance(.seconds(6))
        output.finish(.announcement)
        #expect(isClose(output.alarmVolume, 0.2 + 0.7 * 6 / 600))

        advance(.seconds(4))
        // incoming_data plays.
        #expect(isClose(output.alarmVolume, (0.2 + 0.7 * 10 / 600) * BackgroundAlert.duckFactor))
        output.finish(.announcement)
        #expect(isClose(output.alarmVolume, 0.2 + 0.7 * 10 / 600))
    }

    @Test func alarmIsDuckedUnderWhiteNoise() {
        player.start()
        // White noise starts at 22 s and loops, so it never ends by itself.
        advance(.seconds(22))
        advance(.seconds(5))
        #expect(isClose(output.alarmVolume, (0.2 + 0.7 * 27 / 600) * BackgroundAlert.duckFactor))
    }

    @Test func lateFinishOfAReplacedSoundIsIgnored() {
        let recorder = HandlerRecorder()
        let player = MissionPlayer(mission: PlayerTestMission.mission, clock: clock, output: recorder)
        player.start()
        let finishBeginFirstPhase = recorder.lastAnnouncementHandler

        clock.advance(by: .seconds(10))
        player.update()
        // begin_first_phase reports its end after incoming_data has started.
        finishBeginFirstPhase?()
        #expect(isClose(recorder.alarmVolume, (0.2 + 0.7 * 10 / 600) * BackgroundAlert.duckFactor))
    }

    // MARK: Abort

    @Test func abortStopsEverythingAndResets() {
        player.start()
        advance(.seconds(12))
        output.removeAllCalls()

        player.abort()
        #expect(output.calls == [.stop(.announcement), .stop(.alarm)])
        #expect(player.status == .ready)
        #expect(player.log.isEmpty)
        #expect(player.time == .zero)
        #expect(player.missionTime == .zero)

        output.removeAllCalls()
        advance(.seconds(10))
        output.finish(.announcement)
        #expect(output.calls.isEmpty)
    }

    @Test func abortWhilePausedStopsEverything() {
        player.start()
        player.pause()
        output.removeAllCalls()

        player.abort()
        #expect(output.calls == [.stop(.announcement), .stop(.alarm)])
        #expect(player.status == .ready)
    }
}

/// Keeps every finish handler, so a test can call an old one late.
@MainActor
private final class HandlerRecorder: MissionAudioOutput {
    private(set) var lastAnnouncementHandler: (@MainActor () -> Void)?
    private(set) var alarmVolume: Double?
    var systemPaused: (() -> Void)?

    func play(_ cue: SoundCue, on channel: AudioChannel, loops: Bool, volume: Double,
              finished: @escaping @MainActor () -> Void) {
        if channel == .announcement { lastAnnouncementHandler = finished } else { alarmVolume = volume }
    }

    func stop(_ channel: AudioChannel) {}
    func pause(_ channel: AudioChannel) {}
    func resume(_ channel: AudioChannel) {}

    func setVolume(_ volume: Double, on channel: AudioChannel) {
        if channel == .alarm { alarmVolume = volume }
    }
}

struct MissionTimelineTests {

    @Test(arguments: [(0, "0:00"), (9_990, "0:09"), (187_990, "3:07"), (600_000, "10:00")])
    func clockTextCutsOffToWholeSeconds(milliseconds: Int, text: String) {
        #expect(MissionTimeline.clockText(.milliseconds(milliseconds)) == text)
    }

    @Test func leavesOutEverythingAfterEnd() {
        let timeline = MissionTimeline(mission: PlayerTestMission.mission)
        #expect(timeline.events.last?.kind == .operationEnded)
        #expect(timeline.sounds.allSatisfy { $0.start <= .seconds(600) })
    }

    @Test(arguments: TestMissions.manySeeds)
    func soundsAreSortedByStart(settings: MissionSettings) {
        for seed in UInt64(0)..<50 {
            let timeline = MissionTimeline(mission: TestMissions.mission(settings, seed: seed))
            #expect(zip(timeline.sounds, timeline.sounds.dropFirst()).allSatisfy { $0.start <= $1.start })
            #expect(timeline.events.allSatisfy { $0.time <= timeline.phases.end })
        }
    }

    @Test func latestSoundAndAlarm() {
        let timeline = MissionTimeline(mission: PlayerTestMission.mission)
        #expect(timeline.latestSound(at: .milliseconds(21_990))?.cue == .communicationsDown)
        #expect(timeline.latestSound(at: .seconds(22))?.cue == .whiteNoise)
        #expect(timeline.alarm(at: .seconds(205), isDucked: false)?.cue == .redAlert(phase: 2))
        #expect(timeline.alarm(at: .seconds(600), isDucked: false) == nil)
    }
}
