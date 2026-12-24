//
//  FixedAnnouncementsTests.swift
//  SpaceAlertSwiftTests
//

import Testing
@testable import SpaceAlertSwift

struct FixedAnnouncementsTests {

    /// 10 minutes with both rolls 0: p2 = 205 s, p3 = 385 s, end = 600 s.
    private let phases = PhaseTimes(missionLength: 10, secondPhaseRoll: .zero, thirdPhaseRoll: .zero)

    /// Every sound lasts 2 s, except `firstPhaseEnds` with 3 s.
    private func duration(_ cue: SoundCue) -> Duration {
        cue == .firstPhaseEnds ? .seconds(3) : .seconds(2)
    }

    private func schedule(isShort: Bool) -> ScheduleBuilder {
        var builder = ScheduleBuilder(soundDuration: duration)
        builder.addFixedAnnouncements(phases: phases, isShort: isShort)
        return builder
    }

    /// Announcement table from docs/missionsgenerator.md, in seconds.
    @Test func longMissionMatchesSpecTable() {
        let expected: [(Int, MissionEventKind, [SoundCue])] = [
            (0, .firstPhaseBegins, [.beginFirstPhase]),
            (142, .firstPhaseEndsIn1Minute, [.firstPhaseEndsIn1Minute]),
            (182, .firstPhaseEndsIn20Seconds, [.firstPhaseEndsIn20Seconds]),
            (195, .firstPhaseEndsIn7Seconds, [.firstPhaseEnds, .secondPhaseBegins]),
            (202, .secondPhaseBegins, []),
            (322, .secondPhaseEndsIn1Minute, [.secondPhaseEndsIn1Minute]),
            (362, .secondPhaseEndsIn20Seconds, [.secondPhaseEndsIn20Seconds]),
            (374, .secondPhaseEndsIn7Seconds, [.secondPhaseEnds, .thirdPhaseBegins]),
            (382, .thirdPhaseBegins, []),
            (540, .operationEndsIn1Minute, [.operationEndsIn1Minute]),
            (580, .operationEndsIn20Seconds, [.operationEndsIn20Seconds]),
            (593, .operationEndsIn7Seconds, [.operationEnds]),
            (600, .operationEnded, []),
        ]
        let events = schedule(isShort: false).events
        #expect(events.map(\.time) == expected.map { .seconds($0.0) })
        #expect(events.map(\.kind) == expected.map(\.1))
        #expect(events.map { $0.sounds.map(\.cue) } == expected.map(\.2))
    }

    @Test func shortMissionHasNoPhase3Announcements() {
        let kinds = schedule(isShort: true).events.map(\.kind)
        #expect(kinds == [
            .firstPhaseBegins, .firstPhaseEndsIn1Minute, .firstPhaseEndsIn20Seconds,
            .firstPhaseEndsIn7Seconds, .secondPhaseBegins,
            .operationEndsIn1Minute, .operationEndsIn20Seconds, .operationEndsIn7Seconds, .operationEnded,
        ])
    }

    @Test func soundsOfOneAnnouncementPlayOneAfterAnother() throws {
        let event = try #require(schedule(isShort: false).events.first { $0.kind == .firstPhaseEndsIn7Seconds })
        // firstPhaseEnds lasts 3 s, then 0.1 s gap.
        #expect(event.sounds.map(\.start) == [.seconds(195), .milliseconds(198_100)])
    }

    @Test func busyRangesCoverSoundsAndGaps() {
        let ranges = schedule(isShort: false).busyRanges
        // 10 announcements with sounds, the 3 text-only events mark nothing.
        #expect(ranges.count == 10)
        #expect(ranges[0] == Duration.zero...Duration.milliseconds(2_100))
        // Two sounds: 3 s + 0.1 s + 2 s + 0.1 s.
        #expect(ranges[3] == Duration.seconds(195)...Duration.milliseconds(200_200))
    }

    @Test func shortMissionMarksOnlyItsOwnAnnouncements() {
        #expect(schedule(isShort: true).busyRanges.count == 7)
    }

    @Test func eventsAddedOutOfOrderAreSorted() {
        var builder = ScheduleBuilder(soundDuration: duration)
        builder.add(.operationEnded, at: .seconds(20))
        builder.add(.firstPhaseBegins, at: .seconds(10))
        builder.add(.secondPhaseBegins, at: .seconds(20))
        #expect(builder.events.map(\.kind) == [.firstPhaseBegins, .operationEnded, .secondPhaseBegins])
    }
}
