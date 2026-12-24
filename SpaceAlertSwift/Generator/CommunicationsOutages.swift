//
//  CommunicationsOutages.swift
//  SpaceAlert
//

nonisolated enum CommunicationsOutages {

    /// Outages only continue while more than this is left. A smaller rest is lost.
    static let minimumLength: Duration = .seconds(2)
    /// Each of the two rolls added to `minimumLength` lies in `0..<rollLimit`.
    static let rollLimit: Duration = .seconds(6)
    /// Outages start no earlier than this.
    static let earliestStart: Duration = .seconds(60)
    static let whiteNoiseVolume = 0.4

    /// Splits `communicationsDown` seconds into outages of 2 to 13.98 s.
    ///
    /// `roll` returns a value in `0..<rollLimit`; each outage takes two. If less is left
    /// than rolled, the outage gets the rest.
    static func lengths(communicationsDown: Int, roll: () -> Duration) -> [Duration] {
        var rest = Duration.seconds(communicationsDown)
        var lengths: [Duration] = []
        while rest > minimumLength {
            var length = minimumLength + roll() + roll()
            if rest < length {
                length = rest
                rest = .zero
            } else {
                rest -= length
            }
            lengths.append(length)
        }
        return lengths
    }

    static func lengths(communicationsDown: Int, using generator: inout some RandomNumberGenerator) -> [Duration] {
        lengths(communicationsDown: communicationsDown) { Duration.random(below: rollLimit, using: &generator) }
    }
}

nonisolated extension ScheduleBuilder {

    /// Places one outage per length in `[60 s, end]`.
    ///
    /// Each outage is "communications down", white noise in a loop and "communications restored",
    /// marked as one busy range. The search uses the bare sound lengths, like the original.
    /// Outages without room are recorded in `dropped`.
    mutating func addCommunicationsOutages(lengths: [Duration], end: Duration,
                                           using generator: inout some RandomNumberGenerator) {
        let down = soundDuration(.communicationsDown)
        let restored = soundDuration(.communicationsRestored)
        for length in lengths {
            guard let start = FreeSlot.find(from: CommunicationsOutages.earliestStart, to: end,
                                            duration: down + length + restored,
                                            busy: busyRanges, using: &generator) else {
                recordDropped(.communicationsDown)
                continue
            }
            let noiseStart = start + down + Self.soundGap
            let restoredStart = noiseStart + length
            insert(MissionEvent(time: start, kind: .communicationsDown, sounds: [
                ScheduledSound(cue: .communicationsDown, start: start),
                ScheduledSound(cue: .whiteNoise, start: noiseStart, loops: true,
                               volume: CommunicationsOutages.whiteNoiseVolume),
            ]))
            insert(MissionEvent(time: restoredStart, kind: .communicationsRestored, sounds: [
                ScheduledSound(cue: .communicationsRestored, start: restoredStart),
            ]))
            markBusy(start...(restoredStart + restored + Self.soundGap))
        }
    }
}
