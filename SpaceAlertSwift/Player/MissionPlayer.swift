//
//  MissionPlayer.swift
//  SpaceAlert
//

import Observation

/// Plays a `Mission`: logs each event when its time is reached, starts each sound at its own
/// start, and loops the background alarm from 0 to `end`.
///
/// The mission time is the real time since `start()`, minus pauses. An update loop checks it
/// every `tickInterval`; tests leave the loop out and call `update()` themselves.
@Observable
final class MissionPlayer {

    enum Status: Equatable, Sendable {
        /// Not started yet, or aborted.
        case ready
        case playing
        case paused
        /// `end` was reached. Nothing new starts; the sound that was playing plays to the end.
        case finished
    }

    /// How often the update loop checks the clock.
    static let tickInterval: Duration = .milliseconds(10)

    let mission: Mission

    private(set) var status = Status.ready
    /// Mission time in whole seconds, as shown on the clock. Use `clockText` for `m:ss`.
    private(set) var time = Duration.zero
    /// Fired events, oldest first. Each entry keeps its scheduled time for the `m:ss` prefix.
    private(set) var log: [MissionEvent] = []
    /// The newest event, shown separately.
    var currentEvent: MissionEvent? { log.last }

    @ObservationIgnored private let timeline: MissionTimeline
    @ObservationIgnored private let clock: any MissionClock
    @ObservationIgnored private let output: any MissionAudioOutput
    @ObservationIgnored private var tickTask: Task<Void, Never>?

    /// Mission time collected before the current run, that is, before the last pause.
    @ObservationIgnored private var elapsedBeforeRun = Duration.zero
    /// Clock time when the current run started; `nil` while the clock stands.
    @ObservationIgnored private var runningSince: Duration?

    @ObservationIgnored private var firedEventCount = 0
    @ObservationIgnored private var startedSoundCount = 0

    /// True from the start of an announcement sound until it ends by itself or is stopped.
    /// Stays true while paused. The alarm is ducked while this is true.
    @ObservationIgnored private var isSoundPlaying = false
    @ObservationIgnored private var isSoundPaused = false
    /// Tells a late `finished` callback of a replaced sound from the current one.
    @ObservationIgnored private var soundGeneration = 0

    @ObservationIgnored private var alarmCue: SoundCue?
    @ObservationIgnored private var alarmVolume: Double?

    init(mission: Mission, clock: any MissionClock, output: any MissionAudioOutput) {
        self.mission = mission
        self.timeline = MissionTimeline(mission: mission)
        self.clock = clock
        self.output = output
        output.systemPaused = { [weak self] in
            self?.pause()
        }
    }

    /// The exact mission time, at most `end`.
    var missionTime: Duration {
        let running = runningSince.map { clock.now - $0 } ?? .zero
        return min(elapsedBeforeRun + running, mission.phases.end)
    }

    /// `time` as `m:ss`.
    var clockText: String { MissionTimeline.clockText(time) }

    // MARK: Controls

    func start() {
        guard status == .ready else { return }
        status = .playing
        runningSince = clock.now
        update()
        startUpdateLoop()
    }

    /// Pauses the clock and every sound. The mission screen calls this when it goes away; the
    /// player calls it itself when the system pauses the audio.
    ///
    /// After `end` the clock already stands, but the running sound is paused anyway and stays
    /// paused, as in the original.
    func pause() {
        if isSoundPlaying && !isSoundPaused {
            output.pause(.announcement)
            isSoundPaused = true
        }
        guard status == .playing else { return }
        elapsedBeforeRun = missionTime
        runningSince = nil
        stopUpdateLoop()
        if alarmCue != nil {
            output.pause(.alarm)
        }
        status = .paused
    }

    /// Continues the clock and the sounds `pause()` paused.
    func resume() {
        guard status == .paused else { return }
        if isSoundPaused {
            output.resume(.announcement)
            isSoundPaused = false
        }
        if alarmCue != nil {
            output.resume(.alarm)
        }
        status = .playing
        runningSince = clock.now
        update()
        startUpdateLoop()
    }

    /// Stops everything and resets the player to before `start()`.
    func abort() {
        stopUpdateLoop()
        if startedSoundCount > 0 {
            output.stop(.announcement)
        }
        if alarmCue != nil {
            output.stop(.alarm)
        }
        status = .ready
        time = .zero
        log = []
        elapsedBeforeRun = .zero
        runningSince = nil
        firedEventCount = 0
        startedSoundCount = 0
        isSoundPlaying = false
        isSoundPaused = false
        soundGeneration += 1
        alarmCue = nil
        alarmVolume = nil
    }

    // MARK: Update

    /// Brings events, sounds, alarm and `time` up to the current mission time.
    func update() {
        guard status == .playing else { return }
        let now = missionTime

        let events = timeline.firedEventCount(at: now)
        if events > firedEventCount {
            log += timeline.events[firedEventCount..<events]
            firedEventCount = events
        }

        // Each sound stops the one before, so after a late update only the newest one plays.
        let sounds = timeline.startedSoundCount(at: now)
        if sounds > startedSoundCount {
            startSound(timeline.sounds[sounds - 1])
            startedSoundCount = sounds
        }

        let wholeSeconds = Duration.seconds(now.components.seconds)
        if time != wholeSeconds {
            time = wholeSeconds
        }

        if now >= mission.phases.end {
            finish()
        } else {
            updateAlarm(at: now)
        }
    }

    private func startSound(_ sound: ScheduledSound) {
        if isSoundPlaying {
            output.stop(.announcement)
        }
        soundGeneration += 1
        let generation = soundGeneration
        isSoundPlaying = true
        isSoundPaused = false
        output.play(sound.cue, on: .announcement, loops: sound.loops, volume: sound.volume) { [weak self] in
            self?.soundFinished(generation: generation)
        }
    }

    private func soundFinished(generation: Int) {
        guard generation == soundGeneration, isSoundPlaying else { return }
        isSoundPlaying = false
        isSoundPaused = false
        if status == .playing {
            updateAlarm(at: missionTime)
        }
    }

    /// Starts, switches or adjusts the alarm so it matches the timeline.
    private func updateAlarm(at now: Duration) {
        guard let alarm = timeline.alarm(at: now, isDucked: isSoundPlaying) else { return }
        if alarm.cue != alarmCue {
            output.play(alarm.cue, on: .alarm, loops: true, volume: alarm.volume) {}
        } else if alarm.volume != alarmVolume {
            output.setVolume(alarm.volume, on: .alarm)
        }
        alarmCue = alarm.cue
        alarmVolume = alarm.volume
    }

    private func finish() {
        status = .finished
        runningSince = nil
        elapsedBeforeRun = mission.phases.end
        stopUpdateLoop()
        if alarmCue != nil {
            output.stop(.alarm)
            alarmCue = nil
            alarmVolume = nil
        }
    }

    // MARK: Update loop

    private func startUpdateLoop() {
        stopUpdateLoop()
        tickTask = Task { [weak self, clock] in
            while true {
                do {
                    try await clock.sleep(for: Self.tickInterval)
                } catch {
                    return
                }
                guard let self, !Task.isCancelled else { return }
                self.update()
            }
        }
    }

    private func stopUpdateLoop() {
        tickTask?.cancel()
        tickTask = nil
    }
}
