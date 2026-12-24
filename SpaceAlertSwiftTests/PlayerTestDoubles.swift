//
//  PlayerTestDoubles.swift
//  SpaceAlertSwiftTests
//

@testable import SpaceAlertSwift

/// A clock that only moves when the test calls `advance(by:)`.
///
/// `sleep` throws, so the player's update loop ends at once and tests call `update()` themselves.
final class TestClock: MissionClock {
    private(set) var now = Duration.zero

    func advance(by duration: Duration) {
        now += duration
    }

    func sleep(for duration: Duration) async throws {
        throw CancellationError()
    }
}

/// Records every call. `finish(_:)` lets the current sound on a channel end by itself.
final class FakeAudioOutput: MissionAudioOutput {

    enum Call: Equatable {
        case play(SoundCue, AudioChannel, loops: Bool, volume: Double)
        case stop(AudioChannel)
        case pause(AudioChannel)
        case resume(AudioChannel)
        case setVolume(Double, AudioChannel)
    }

    private(set) var calls: [Call] = []
    private var finishHandlers: [AudioChannel: @MainActor () -> Void] = [:]

    var systemPaused: (() -> Void)?

    /// The system pauses the sound, as for a phone call.
    func pauseBySystem() {
        systemPaused?()
    }

    /// The volume the alarm has now, from its last `play` or `setVolume`.
    private(set) var alarmVolume: Double?

    func play(_ cue: SoundCue, on channel: AudioChannel, loops: Bool, volume: Double,
              finished: @escaping @MainActor () -> Void) {
        calls.append(.play(cue, channel, loops: loops, volume: volume))
        finishHandlers[channel] = finished
        if channel == .alarm { alarmVolume = volume }
    }

    func stop(_ channel: AudioChannel) {
        calls.append(.stop(channel))
        finishHandlers[channel] = nil
        if channel == .alarm { alarmVolume = nil }
    }

    func pause(_ channel: AudioChannel) {
        calls.append(.pause(channel))
    }

    func resume(_ channel: AudioChannel) {
        calls.append(.resume(channel))
    }

    func setVolume(_ volume: Double, on channel: AudioChannel) {
        calls.append(.setVolume(volume, channel))
        if channel == .alarm { alarmVolume = volume }
    }

    /// The sound on `channel` ends by itself.
    func finish(_ channel: AudioChannel) {
        finishHandlers.removeValue(forKey: channel)?()
    }

    /// Calls for announcements only, without the alarm.
    var announcementCalls: [Call] {
        calls.filter { call in
            switch call {
            case .play(_, let channel, _, _), .stop(let channel), .pause(let channel),
                 .resume(let channel), .setVolume(_, let channel):
                channel == .announcement
            }
        }
    }

    /// The alarm cues in the order they were started.
    var alarmCues: [SoundCue] {
        calls.compactMap { call in
            if case .play(let cue, .alarm, _, _) = call { cue } else { nil }
        }
    }

    func removeAllCalls() {
        calls = []
    }
}

/// A small hand-made mission with round times. 10 minutes, both rolls 0:
/// p2 = 205 s, p3 = 385 s, end = 600 s.
enum PlayerTestMission {

    static let phases = PhaseTimes(missionLength: 10, secondPhaseRoll: .zero, thirdPhaseRoll: .zero)

    static let mission = Mission(
        settings: MissionSettings(missionLength: 10, threatLevel: 1, incomingData: 1, dataTransfer: 0,
                                  communicationsDown: 3),
        phases: phases,
        events: [
            MissionEvent(time: .zero, kind: .firstPhaseBegins,
                         sounds: [ScheduledSound(cue: .beginFirstPhase, start: .zero)]),
            MissionEvent(time: .seconds(10), kind: .incomingData,
                         sounds: [ScheduledSound(cue: .incomingData, start: .seconds(10))]),
            MissionEvent(time: .seconds(20), kind: .communicationsDown, sounds: [
                ScheduledSound(cue: .communicationsDown, start: .seconds(20)),
                ScheduledSound(cue: .whiteNoise, start: .seconds(22), loops: true, volume: 0.4),
            ]),
            MissionEvent(time: .seconds(30), kind: .communicationsRestored,
                         sounds: [ScheduledSound(cue: .communicationsRestored, start: .seconds(30))]),
            MissionEvent(time: .seconds(202), kind: .secondPhaseBegins, sounds: []),
            MissionEvent(time: .seconds(593), kind: .operationEndsIn7Seconds,
                         sounds: [ScheduledSound(cue: .operationEnds, start: .seconds(593))]),
            MissionEvent(time: .seconds(600), kind: .operationEnded, sounds: []),
            // After end: never fires.
            MissionEvent(time: .seconds(605), kind: .incomingData,
                         sounds: [ScheduledSound(cue: .incomingData, start: .seconds(605))]),
        ],
        threats: [],
        dropped: [],
        busyRanges: []
    )
}
