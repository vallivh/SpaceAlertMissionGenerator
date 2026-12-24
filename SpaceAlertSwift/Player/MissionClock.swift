//
//  MissionClock.swift
//  SpaceAlert
//

/// The time source of `MissionPlayer`.
protocol MissionClock: AnyObject {
    /// Time since an arbitrary fixed point. Only differences matter.
    var now: Duration { get }
    /// Waits between two updates of the player. Throwing ends the player's update loop.
    func sleep(for duration: Duration) async throws
}

/// Real time, also while the device sleeps.
final class ContinuousMissionClock: MissionClock {
    private let clock = ContinuousClock()
    private let origin: ContinuousClock.Instant

    init() {
        origin = clock.now
    }

    var now: Duration {
        origin.duration(to: clock.now)
    }

    func sleep(for duration: Duration) async throws {
        try await clock.sleep(for: duration)
    }
}
