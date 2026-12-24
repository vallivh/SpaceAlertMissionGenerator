//
//  ScheduleBuilder.swift
//  SpaceAlert
//

/// Collects the events of a mission while it is generated, together with the busy time ranges.
nonisolated struct ScheduleBuilder {

    /// Gap the original leaves after every sound.
    static let soundGap: Duration = .milliseconds(100)

    /// Sorted by time. Events at the same time keep the order they were added in.
    private(set) var events: [MissionEvent] = []
    /// Time taken by announcements, from the start of the first sound to the end of the last
    /// sound plus `soundGap`. In the order they were added, like the original.
    private(set) var busyRanges: [ClosedRange<Duration>] = []
    /// Events that found no room, in the order they were tried. The original drops them silently.
    private(set) var dropped: [MissionEventKind] = []

    let soundDuration: (SoundCue) -> Duration

    init(soundDuration: @escaping (SoundCue) -> Duration) {
        self.soundDuration = soundDuration
    }

    /// Adds an event whose sounds play one after another, each followed by `soundGap`,
    /// and marks that time as busy. Text-only events mark nothing.
    mutating func add(_ kind: MissionEventKind, at time: Duration, sounds cues: [SoundCue] = []) {
        var start = time
        var sounds: [ScheduledSound] = []
        for cue in cues {
            sounds.append(ScheduledSound(cue: cue, start: start))
            start += soundDuration(cue) + Self.soundGap
        }
        if !sounds.isEmpty {
            markBusy(time...start)
        }
        insert(MissionEvent(time: time, kind: kind, sounds: sounds))
    }

    /// Inserts an event with ready-made sounds at its place in time. Marks nothing as busy.
    mutating func insert(_ event: MissionEvent) {
        let index = events.firstIndex { $0.time > event.time } ?? events.endIndex
        events.insert(event, at: index)
    }

    mutating func markBusy(_ range: ClosedRange<Duration>) {
        busyRanges.append(range)
    }

    /// Records an event that found no room.
    mutating func recordDropped(_ kind: MissionEventKind) {
        dropped.append(kind)
    }
}
