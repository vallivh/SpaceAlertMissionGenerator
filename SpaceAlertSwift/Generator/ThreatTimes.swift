//
//  ThreatTimes.swift
//  SpaceAlert
//

/// A threat with the time of its announcement.
nonisolated struct ScheduledThreat: Hashable, Sendable {
    let threat: Threat
    let time: Duration
    let isAmbush: Bool
}

nonisolated enum ThreatTimes {

    /// Random offset added to every threat time, `0..<jitterLimit`.
    static let jitterLimit: Duration = .seconds(10)
    /// An ambush comes this long before the end of its phase, plus jitter.
    static let ambushLeadTime: Duration = .seconds(50)

    /// Time without jitter. `k` counts the occupied slots in the phase before this one.
    static func baseTime(turn: Int, k: Int, phases: PhaseTimes) -> Duration {
        if turn <= ThreatPoints.slotsPerPhase {
            return phases.secondPhase * (2 * k + 1) / 16
        }
        let phase2Length = phases.thirdPhase - phases.secondPhase
        return phases.secondPhase + phase2Length * (2 * k + 1) / 16
    }

    /// Time of an ambush on T+4 or T+8, without jitter.
    static func ambushTime(turn: Int, phases: PhaseTimes) -> Duration {
        let phaseEnd = turn <= ThreatPoints.slotsPerPhase ? phases.secondPhase : phases.thirdPhase
        return phaseEnd - ambushLeadTime
    }

    /// Whether a threat may become an ambush, before the 1/3 roll.
    static func isAmbushCandidate(_ threat: Threat, isShort: Bool, ambushFound: Bool) -> Bool {
        (threat.turn == 4 || threat.turn == 8) && !threat.isSerious && threat.zone != .internal
            && !ambushFound && !isShort
    }

    /// Times the threats, given in slot order.
    ///
    /// `rollAmbush` is only called for candidates and decides the 1/3 chance. `jitter` returns a
    /// value in `0..<jitterLimit` and is called once per threat, after `rollAmbush`.
    static func schedule(_ threats: [Threat], phases: PhaseTimes, isShort: Bool,
                         rollAmbush: () -> Bool, jitter: () -> Duration) -> [ScheduledThreat] {
        var ambushFound = false
        var k = 0
        var phaseOfLastThreat = 1
        var scheduled: [ScheduledThreat] = []
        for threat in threats {
            let phase = threat.turn <= ThreatPoints.slotsPerPhase ? 1 : 2
            if phase != phaseOfLastThreat {
                k = 0
                phaseOfLastThreat = phase
            }
            var time = baseTime(turn: threat.turn, k: k, phases: phases)
            k += 1

            let isAmbush = isAmbushCandidate(threat, isShort: isShort, ambushFound: ambushFound) && rollAmbush()
            if isAmbush {
                time = ambushTime(turn: threat.turn, phases: phases)
                ambushFound = true
            }
            time += jitter()
            scheduled.append(ScheduledThreat(threat: threat, time: time, isAmbush: isAmbush))
        }
        return scheduled
    }

    static func schedule(_ threats: [Threat], phases: PhaseTimes, isShort: Bool,
                         using generator: inout some RandomNumberGenerator) -> [ScheduledThreat] {
        schedule(threats, phases: phases, isShort: isShort,
                 rollAmbush: { Int.random(in: 0..<6, using: &generator) < 2 },
                 jitter: { Duration.random(below: jitterLimit, using: &generator) })
    }
}

nonisolated extension Threat {
    /// "Time T plus n", then the kind of threat and, for external threats, the zone.
    var announcement: [SoundCue] {
        switch (zone, isSerious) {
        case (.internal, false): [.turn(turn), .internalThreat]
        case (.internal, true): [.turn(turn), .seriousInternalThreat]
        case (.white, _): [.turn(turn), isSerious ? .seriousThreat : .threat, .zoneWhite]
        case (.red, _): [.turn(turn), isSerious ? .seriousThreat : .threat, .zoneRed]
        case (.blue, _): [.turn(turn), isSerious ? .seriousThreat : .threat, .zoneBlue]
        }
    }
}

nonisolated extension ScheduleBuilder {

    /// Adds every threat with its sounds: alert, announcement, repeat, announcement.
    mutating func addThreats(_ threats: [ScheduledThreat]) {
        for scheduled in threats {
            let announcement = scheduled.threat.announcement
            add(.threat(scheduled.threat), at: scheduled.time,
                sounds: [.alert] + announcement + [.repeat] + announcement)
        }
    }
}
