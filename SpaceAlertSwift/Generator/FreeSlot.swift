//
//  FreeSlot.swift
//  SpaceAlert
//

/// Finds a random start time in a window that touches no busy range.
///
/// The original rolls up to 22 times and gives up even if there is room. This computes the
/// free start times instead and picks one of them evenly, which gives the same distribution
/// as the original whenever the original finds a slot.
nonisolated enum FreeSlot {

    /// Start time for something lasting `duration` in the window `start...end`, or nil if there is no room.
    ///
    /// Candidates are `start + i × rollStep` for every `i` the original could roll, so the event
    /// ends before `end`. A candidate `t` collides with a busy range `x...y` if `t + duration >= x`
    /// and `t <= y`; touching counts. `roll(n)` must return a number in `0..<n` and is only
    /// called if there is room.
    static func find(from start: Duration, to end: Duration, duration: Duration,
                     busy: [ClosedRange<Duration>], roll: (Int) -> Int) -> Duration? {
        let candidateCount = floorSteps(end - duration - start)
        guard candidateCount > 0 else { return nil }

        // Ruled-out candidate indices per busy range, clipped to the candidates.
        let blocked = busy
            .compactMap { range -> ClosedRange<Int>? in
                let first = max(ceilSteps(range.lowerBound - duration - start), 0)
                let last = min(floorSteps(range.upperBound - start), candidateCount - 1)
                return first <= last ? first...last : nil
            }
            .sorted { $0.lowerBound < $1.lowerBound }

        // Free candidate indices as half-open ranges.
        var free: [Range<Int>] = []
        var next = 0
        for range in blocked {
            if range.lowerBound > next {
                free.append(next..<range.lowerBound)
            }
            next = max(next, range.upperBound + 1)
        }
        if next < candidateCount {
            free.append(next..<candidateCount)
        }

        let freeCount = free.reduce(0) { $0 + $1.count }
        guard freeCount > 0 else { return nil }

        var pick = roll(freeCount)
        for range in free {
            if pick < range.count {
                return start + Duration.rollStep * (range.lowerBound + pick)
            }
            pick -= range.count
        }
        preconditionFailure("pick exceeds the free candidates")
    }

    static func find(from start: Duration, to end: Duration, duration: Duration,
                     busy: [ClosedRange<Duration>], using generator: inout some RandomNumberGenerator) -> Duration? {
        find(from: start, to: end, duration: duration, busy: busy) { Int.random(in: 0..<$0, using: &generator) }
    }

    // MARK: Whole roll steps, exact

    private static let attosecondsPerStep: Int64 = 10_000_000_000_000_000

    /// Number of whole `rollStep`s in `value`, rounded down, also for negative values.
    private static func floorSteps(_ value: Duration) -> Int {
        let (steps, _) = stepsAndRemainder(value)
        return steps
    }

    /// Number of whole `rollStep`s in `value`, rounded up, also for negative values.
    private static func ceilSteps(_ value: Duration) -> Int {
        let (steps, remainder) = stepsAndRemainder(value)
        return remainder > 0 ? steps + 1 : steps
    }

    private static func stepsAndRemainder(_ value: Duration) -> (steps: Int, remainder: Int64) {
        var (seconds, attoseconds) = value.components
        if attoseconds < 0 {
            seconds -= 1
            attoseconds += 1_000_000_000_000_000_000
        }
        let steps = Int(seconds) * 100 + Int(attoseconds / attosecondsPerStep)
        return (steps, attoseconds % attosecondsPerStep)
    }
}

nonisolated extension ScheduleBuilder {

    /// Places an event with one sound at a random free time in `start...end` and marks it busy.
    ///
    /// The search uses the bare sound length, like the original; the event then marks
    /// `length + soundGap`. Without room the event is recorded in `dropped`. Returns the start time.
    @discardableResult
    mutating func addAtFreeSlot(_ kind: MissionEventKind, sound: SoundCue, from start: Duration, to end: Duration,
                                using generator: inout some RandomNumberGenerator) -> Duration? {
        guard let time = FreeSlot.find(from: start, to: end, duration: soundDuration(sound),
                                       busy: busyRanges, using: &generator) else {
            recordDropped(kind)
            return nil
        }
        add(kind, at: time, sounds: [sound])
        return time
    }
}
