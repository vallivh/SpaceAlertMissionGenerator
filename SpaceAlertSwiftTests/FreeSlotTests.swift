//
//  FreeSlotTests.swift
//  SpaceAlertSwiftTests
//

import Testing
@testable import SpaceAlertSwift

struct FreeSlotTests {

    private func s(_ seconds: Double) -> Duration { .milliseconds(Int((seconds * 1000).rounded())) }

    /// Runs `find` with a fixed roll and records the roll's upper bound.
    private func find(from start: Double, to end: Double, duration: Duration,
                      busy: [ClosedRange<Duration>], pick: Int) -> (time: Duration?, upperBound: Int?) {
        var upperBound: Int?
        let time = FreeSlot.find(from: s(start), to: s(end), duration: duration, busy: busy) { n in
            upperBound = n
            return pick
        }
        return (time, upperBound)
    }

    // MARK: Collision table from docs/missionsgenerator.md: busy [10, 20], duration 5

    @Test(arguments: [
        (499, 4.99),   // last start before the range: 4.99 + 5 < 10
        (500, 20.01),  // 5 to 20 collide, next free start is 20.01
    ])
    func collisionTableBoundaries(pick: Int, expected: Double) {
        let result = find(from: 0, to: 30, duration: .seconds(5), busy: [s(10)...s(20)], pick: pick)
        #expect(result.time == s(expected))
        // Candidates 0 to 24.99, of which 5 to 20 collide: 500 + 499 free.
        #expect(result.upperBound == 999)
    }

    // MARK: No room

    @Test func windowShorterThanSoundHasNoRoom() {
        let result = find(from: 410, to: 420, duration: s(10.65), busy: [], pick: 0)
        #expect(result.time == nil)
        #expect(result.upperBound == nil, "no roll without room")
    }

    @Test func fullyBusyWindowHasNoRoom() {
        let result = find(from: 100, to: 200, duration: .seconds(3), busy: [s(90)...s(210)], pick: 0)
        #expect(result.time == nil)
        #expect(result.upperBound == nil)
    }

    // MARK: Exact candidates

    @Test func singleFreeStartIsFound() {
        // Candidates 0 to 8.99. t <= 2 collides with the first range, t >= 2.02 with the second.
        let result = find(from: 0, to: 10, duration: .seconds(1),
                          busy: [s(-10)...s(2), s(3.02)...s(50)], pick: 0)
        #expect(result.time == s(2.01))
        #expect(result.upperBound == 1)
    }

    @Test func eventEndsBeforeWindowEnd() {
        let result = find(from: 10, to: 20, duration: .seconds(3), busy: [], pick: 699)
        #expect(result.time == s(16.99))
        #expect(result.upperBound == 700)
    }

    @Test func soundLengthOffTheGridIsExact() {
        // 7.65 + 2.345 = 9.995 is free, 7.66 + 2.345 = 10.005 touches the range.
        let duration = Duration.milliseconds(2_345)
        #expect(find(from: 0, to: 30, duration: duration, busy: [s(10)...s(20)], pick: 765).time == s(7.65))
        #expect(find(from: 0, to: 30, duration: duration, busy: [s(10)...s(20)], pick: 766).time == s(20.01))
    }

    @Test func overlappingRangesAreMerged() {
        let busy = [s(10)...s(20), s(15)...s(25), s(12)...s(13)]
        let result = find(from: 0, to: 40, duration: .seconds(5), busy: busy, pick: 500)
        // Blocked starts 5 to 25. Free: 0 to 4.99 (500) and 25.01 to 34.99 (999).
        #expect(result.time == s(25.01))
        #expect(result.upperBound == 1_499)
    }

    /// A 0.5 s gap among 99 s of candidates: 22 random tries find it only about 1 time in 10.
    @Test func tinyGapIsAlwaysFound() {
        let busy = [s(-10)...s(50), s(51.5)...s(200)]
        for seed in 0..<200 as Range<UInt64> {
            var generator = SeededGenerator(seed: seed)
            let time = FreeSlot.find(from: .zero, to: .seconds(100), duration: .seconds(1),
                                     busy: busy, using: &generator)
            #expect(time.map { $0 > .seconds(50) && $0 + .seconds(1) < .milliseconds(51_500) } == true)
        }
    }

    // MARK: ScheduleBuilder

    @Test func placedEventMarksSoundPlusGap() throws {
        var builder = ScheduleBuilder(soundDuration: { _ in .seconds(4) })
        var generator = SeededGenerator(seed: 1)
        let time = try #require(builder.addAtFreeSlot(.incomingData, sound: .incomingData,
                                                      from: .seconds(30), to: .seconds(60), using: &generator))
        #expect(builder.events.map(\.kind) == [.incomingData])
        #expect(builder.busyRanges == [time...(time + .milliseconds(4_100))])
        #expect(builder.dropped.isEmpty)
    }

    @Test func eventWithoutRoomIsReportedAsDropped() {
        var builder = ScheduleBuilder(soundDuration: { _ in .seconds(4) })
        builder.add(.firstPhaseBegins, at: .seconds(25), sounds: [.beginFirstPhase])
        var generator = SeededGenerator(seed: 1)
        // Candidates 26 to 28.99 all touch the busy range 25 to 29.1.
        let time = builder.addAtFreeSlot(.incomingData, sound: .incomingData,
                                         from: .seconds(26), to: .seconds(33), using: &generator)
        #expect(time == nil)
        #expect(builder.events.map(\.kind) == [.firstPhaseBegins])
        #expect(builder.dropped == [.incomingData])
    }
}
