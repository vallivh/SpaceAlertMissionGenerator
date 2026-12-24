//
//  ThreatPoints.swift
//  SpaceAlert
//

/// Spreads the threat points over the eight slots T+1 to T+8.
///
/// T+1 to T+4 belong to phase 1, T+5 to T+8 to phase 2. One point is a normal threat, two a serious one.
nonisolated enum ThreatPoints {

    static let slotCount = 8
    static let slotsPerPhase = 4

    /// Returns the points per slot, index 0 is T+1.
    ///
    /// `roll(n)` must return a number in `0..<n`. The first point goes to any slot, every further
    /// point to the other phase. Short missions only use phase 1. A full slot is rolled again
    /// in the same phase.
    static func distribute(settings: MissionSettings, roll: (Int) -> Int) -> [Int] {
        let threatLevel = settings.effectiveThreatLevel
        let maximumPerSlot = threatLevel > 4 ? 2 : 1
        var points = Array(repeating: 0, count: slotCount)
        // Index of the phase (0 or 1) the next point goes to. Nil until the first point is placed.
        var nextPhase: Int?

        for _ in 0..<threatLevel {
            while true {
                let slot: Int
                if settings.isShort {
                    slot = roll(slotsPerPhase)
                } else if let phase = nextPhase {
                    slot = phase * slotsPerPhase + roll(slotsPerPhase)
                } else {
                    slot = roll(slotCount)
                }
                guard points[slot] < maximumPerSlot else { continue }
                points[slot] += 1
                nextPhase = slot < slotsPerPhase ? 1 : 0
                break
            }
        }
        return points
    }

    static func distribute(settings: MissionSettings, using generator: inout some RandomNumberGenerator) -> [Int] {
        distribute(settings: settings) { Int.random(in: 0..<$0, using: &generator) }
    }
}
