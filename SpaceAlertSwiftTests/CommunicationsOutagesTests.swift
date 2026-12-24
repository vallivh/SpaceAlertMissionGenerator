//
//  CommunicationsOutagesTests.swift
//  SpaceAlertSwiftTests
//

import Testing
@testable import SpaceAlertSwift

struct CommunicationsOutagesTests {

    /// Runs `lengths` with fixed rolls, given in milliseconds.
    private func lengths(_ communicationsDown: Int, rolls: [Int]) -> [Duration] {
        var remaining = rolls
        let result = CommunicationsOutages.lengths(communicationsDown: communicationsDown) {
            .milliseconds(remaining.removeFirst())
        }
        #expect(remaining.isEmpty, "not all rolls used")
        return result
    }

    // MARK: Lengths, spec cases

    @Test(arguments: [0, 1, 2])
    func upToTwoSecondsGiveNoOutage(_ seconds: Int) {
        #expect(lengths(seconds, rolls: []) == [])
    }

    @Test func threeSecondsGiveOneShortOutage() {
        // 2 s rolled, 1 s rest is lost.
        #expect(lengths(3, rolls: [0, 0]) == [.seconds(2)])
        // 13.98 s rolled, more than the 3 s left: the outage gets the rest.
        #expect(lengths(3, rolls: [5_990, 5_990]) == [.seconds(3)])
    }

    // MARK: Lengths, rules

    @Test func outagesContinueWhileMoreThanTwoSecondsAreLeft() {
        // 4 s each: 45 → 41 → … → 5 → 1, so 11 outages and 1 s lost.
        let result = lengths(45, rolls: Array(repeating: 1_000, count: 22))
        #expect(result == Array(repeating: .seconds(4), count: 11))
    }

    @Test func lastOutageTakesTheRest() {
        // 6 s, leaving 4 s; then 8 s rolled, so the outage gets the 4 s.
        #expect(lengths(10, rolls: [2_000, 2_000, 3_000, 3_000]) == [.seconds(6), .seconds(4)])
    }

    @Test(arguments: [3, 45, 50, 100])
    func lengthsStayInRangeForManySeeds(_ communicationsDown: Int) {
        let total = Duration.seconds(communicationsDown)
        for seed in TestMissions.seeds {
            var generator = SeededGenerator(seed: seed)
            let result = CommunicationsOutages.lengths(communicationsDown: communicationsDown, using: &generator)
            #expect(result.allSatisfy { $0 >= .seconds(2) && $0 <= .milliseconds(13_980) })
            let sum = result.reduce(Duration.zero, +)
            #expect(sum <= total && sum >= total - .seconds(2))
        }
    }

    // MARK: Placing

    /// "Down" lasts 2 s, "restored" 3 s.
    private func builder() -> ScheduleBuilder {
        ScheduleBuilder(soundDuration: { cue in
            cue == .communicationsRestored ? .seconds(3) : .seconds(2)
        })
    }

    @Test func outageIsDownNoiseRestoredAsOneBusyRange() throws {
        var builder = builder()
        var generator = SeededGenerator(seed: 4)
        builder.addCommunicationsOutages(lengths: [.seconds(7)], end: .seconds(600), using: &generator)

        let down = try #require(builder.events.first)
        let restored = try #require(builder.events.last)
        let start = down.time
        #expect(start >= .seconds(60))
        #expect(builder.events.map(\.kind) == [.communicationsDown, .communicationsRestored])
        #expect(down.sounds == [
            ScheduledSound(cue: .communicationsDown, start: start),
            ScheduledSound(cue: .whiteNoise, start: start + .milliseconds(2_100), loops: true, volume: 0.4),
        ])
        #expect(restored.time == start + .milliseconds(9_100))
        #expect(restored.sounds == [ScheduledSound(cue: .communicationsRestored, start: restored.time)])
        // 2 s + 0.1 s + 7 s + 3 s + 0.1 s.
        #expect(builder.busyRanges == [start...(start + .milliseconds(12_200))])
    }

    @Test func outageWithoutRoomIsReportedAsDropped() {
        var builder = builder()
        builder.add(.firstPhaseBegins, at: .seconds(60), sounds: [.beginFirstPhase])
        var generator = SeededGenerator(seed: 1)
        // Outage needs 2 + 7 + 3 = 12 s, so candidates are 60 to 61.99 s. All touch 60 to 62.1 s.
        builder.addCommunicationsOutages(lengths: [.seconds(7)], end: .seconds(74), using: &generator)
        #expect(builder.dropped == [.communicationsDown])
        #expect(builder.events.map(\.kind) == [.firstPhaseBegins])
    }

    // MARK: Properties over many seeds

    @Test(arguments: TestMissions.manySeeds)
    func propertiesHoldForManySeeds(_ settings: MissionSettings) {
        for seed in TestMissions.seeds {
            let (builder, _, lengths) = TestMissions.schedule(settings, seed: seed)
            let downs = builder.events.filter { $0.kind == .communicationsDown }
            let restoreds = builder.events.filter { $0.kind == .communicationsRestored }

            #expect(downs.count == restoreds.count)
            #expect(downs.count + builder.dropped.filter { $0 == .communicationsDown }.count == lengths.count)
            #expect(downs.allSatisfy { $0.time >= .seconds(60) })

            // Outage ranges overlap others by at most the two 0.1 s gaps.
            let down = TestMissions.soundDuration(.communicationsDown)
            let restored = TestMissions.soundDuration(.communicationsRestored)
            for event in downs {
                let range = builder.busyRanges.first { $0.lowerBound == event.time }
                guard let range else {
                    Issue.record("seed \(seed): no busy range for outage at \(event.time)")
                    continue
                }
                #expect(range.upperBound - range.lowerBound > down + restored)
                for other in builder.busyRanges where other != range {
                    let overlap = min(range.upperBound, other.upperBound) - max(range.lowerBound, other.lowerBound)
                    #expect(overlap <= .milliseconds(200), "seed \(seed): \(range) overlaps \(other)")
                }
            }
        }
    }
}
