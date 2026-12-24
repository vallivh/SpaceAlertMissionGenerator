//
//  FixedAnnouncements.swift
//  SpaceAlert
//

nonisolated extension ScheduleBuilder {

    /// Adds the phase and mission-end announcements. Short missions have none for phase 3.
    mutating func addFixedAnnouncements(phases: PhaseTimes, isShort: Bool) {
        let p2 = phases.secondPhase
        let p3 = phases.thirdPhase
        let end = phases.end

        add(.firstPhaseBegins, at: .zero, sounds: [.beginFirstPhase])
        add(.firstPhaseEndsIn1Minute, at: p2 - .seconds(63), sounds: [.firstPhaseEndsIn1Minute])
        add(.firstPhaseEndsIn20Seconds, at: p2 - .seconds(23), sounds: [.firstPhaseEndsIn20Seconds])
        add(.firstPhaseEndsIn7Seconds, at: p2 - .seconds(10), sounds: [.firstPhaseEnds, .secondPhaseBegins])
        add(.secondPhaseBegins, at: p2 - .seconds(3))

        if !isShort {
            add(.secondPhaseEndsIn1Minute, at: p3 - .seconds(63), sounds: [.secondPhaseEndsIn1Minute])
            add(.secondPhaseEndsIn20Seconds, at: p3 - .seconds(23), sounds: [.secondPhaseEndsIn20Seconds])
            // 11 s, not 10 s as in phase 1: taken over from the original. See
            // "Countdown an der Phasengrenze ausrichten" in docs/missionsgenerator.md.
            add(.secondPhaseEndsIn7Seconds, at: p3 - .seconds(11), sounds: [.secondPhaseEnds, .thirdPhaseBegins])
            add(.thirdPhaseBegins, at: p3 - .seconds(3))
        }

        add(.operationEndsIn1Minute, at: end - .seconds(60), sounds: [.operationEndsIn1Minute])
        add(.operationEndsIn20Seconds, at: end - .seconds(20), sounds: [.operationEndsIn20Seconds])
        add(.operationEndsIn7Seconds, at: end - .seconds(7), sounds: [.operationEnds])
        add(.operationEnded, at: end)
    }
}
