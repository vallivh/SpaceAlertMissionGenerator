//
//  MissionTimeline.swift
//  SpaceAlert
//

/// What a mission plays at a given mission time, without any clock or audio.
///
/// Nothing starts after `end`: events and sounds scheduled later are left out. An event or sound
/// exactly at `end` still counts, like `operationEnded` itself.
nonisolated struct MissionTimeline: Sendable {

    let phases: PhaseTimes
    /// Events up to `end`, sorted by time, in the mission's order.
    let events: [MissionEvent]
    /// The sounds of `events` up to `end`, sorted by their own start, stable for equal starts.
    let sounds: [ScheduledSound]

    init(mission: Mission) {
        let end = mission.phases.end
        phases = mission.phases
        events = mission.events.filter { $0.time <= end }
        sounds = mission.events
            .flatMap(\.sounds)
            .enumerated()
            .sorted { ($0.element.start, $0.offset) < ($1.element.start, $1.offset) }
            .map(\.element)
            .filter { $0.start <= end }
    }

    /// The number of events that have fired by `time`.
    func firedEventCount(at time: Duration) -> Int {
        events.firstIndex { $0.time > time } ?? events.count
    }

    /// The number of sounds that have started by `time`.
    func startedSoundCount(at time: Duration) -> Int {
        sounds.firstIndex { $0.start > time } ?? sounds.count
    }

    /// The sound started last by `time`. Each sound stops the one before, so this is the only one
    /// that can still be playing. Whether it has already ended depends on its length, which only
    /// the audio output knows.
    func latestSound(at time: Duration) -> ScheduledSound? {
        let count = startedSoundCount(at: time)
        return count > 0 ? sounds[count - 1] : nil
    }

    /// The background alarm at `time`, or `nil` from `end` on.
    /// `isDucked` is true while another sound plays.
    func alarm(at time: Duration, isDucked: Bool) -> (cue: SoundCue, volume: Double)? {
        guard time < phases.end else { return nil }
        return (BackgroundAlert.cue(at: time, phases: phases),
                BackgroundAlert.volume(at: time, end: phases.end, isDucked: isDucked))
    }

    /// Mission time as shown on the clock and in the log: whole minutes and seconds, cut off,
    /// for example `3:07`.
    static func clockText(_ time: Duration) -> String {
        let seconds = Int(time.components.seconds)
        let remainder = seconds % 60
        return "\(seconds / 60):\(remainder < 10 ? "0" : "")\(remainder)"
    }
}
