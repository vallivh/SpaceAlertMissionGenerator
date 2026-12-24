//
//  Duration+Random.swift
//  SpaceAlert
//

extension Duration {
    /// Resolution of the original's random rolls (its clock ticked in hundredths of a second).
    nonisolated static let rollStep: Duration = .milliseconds(10)

    /// Random duration in `0..<upperBound`, in steps of `rollStep`.
    nonisolated static func random(below upperBound: Duration,
                                   using generator: inout some RandomNumberGenerator) -> Duration {
        let steps = Int(upperBound / rollStep)
        precondition(steps > 0, "upperBound must be at least one roll step")
        return rollStep * Int.random(in: 0..<steps, using: &generator)
    }
}
