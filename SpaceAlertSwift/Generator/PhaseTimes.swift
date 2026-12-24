//
//  PhaseTimes.swift
//  SpaceAlert
//

/// Phase boundaries of a mission.
///
/// Short missions compute `thirdPhase` too: it bounds the windows for data, transfers and
/// background sound, and may lie after `end`.
nonisolated struct PhaseTimes: Equatable, Sendable {

    /// The roll for phase 2 lies in `0..<secondPhaseRollLimit`.
    static let secondPhaseRollLimit: Duration = .seconds(36)
    /// The roll for phase 3 lies in `0..<thirdPhaseRollLimit`.
    static let thirdPhaseRollLimit: Duration = .seconds(46)

    let secondPhase: Duration
    let thirdPhase: Duration
    let end: Duration

    /// Computes the boundaries from the two rolls.
    init(missionLength: Int, secondPhaseRoll: Duration, thirdPhaseRoll: Duration) {
        precondition(secondPhaseRoll >= .zero && secondPhaseRoll < Self.secondPhaseRollLimit,
                     "secondPhaseRoll out of range")
        precondition(thirdPhaseRoll >= .zero && thirdPhaseRoll < Self.thirdPhaseRollLimit,
                     "thirdPhaseRoll out of range")

        var secondPhase = .seconds(205) + secondPhaseRoll
        var thirdPhase = secondPhase + .seconds(180) + thirdPhaseRoll
        // From 11 minutes on, phases 1 and 3 get 20 s longer per minute; phase 2 keeps its length.
        if missionLength > 10 {
            secondPhase += .seconds(20 * (missionLength - 10))
            thirdPhase += .seconds(20 * (missionLength - 10))
        }
        self.secondPhase = secondPhase
        self.thirdPhase = thirdPhase
        self.end = .seconds(60 * missionLength)
    }

    /// Rolls phase 2 first, then phase 3, like the original.
    init(missionLength: Int, using generator: inout some RandomNumberGenerator) {
        let secondPhaseRoll = Duration.random(below: Self.secondPhaseRollLimit, using: &generator)
        let thirdPhaseRoll = Duration.random(below: Self.thirdPhaseRollLimit, using: &generator)
        self.init(missionLength: missionLength, secondPhaseRoll: secondPhaseRoll, thirdPhaseRoll: thirdPhaseRoll)
    }
}
