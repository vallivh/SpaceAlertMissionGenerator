//
//  DataEventsTests.swift
//  SpaceAlertSwiftTests
//

import Testing
@testable import SpaceAlertSwift

struct DataEventsTests {

    /// 10 minutes with both rolls 0: p2 = 205 s, p3 = 385 s, end = 600 s.
    private let phases = PhaseTimes(missionLength: 10, secondPhaseRoll: .zero, thirdPhaseRoll: .zero)

    private func window(_ start: Duration, _ end: Duration) -> TimeWindow {
        TimeWindow(start: start, end: end)
    }

    // MARK: Window tables from docs/missionsgenerator.md

    @Test func incomingDataWindowsMatchSpec() {
        #expect(DataEvents.incomingDataWindows(phases: phases) == [
            window(.milliseconds(300), .seconds(205)),
            window(.milliseconds(300), .seconds(205)),
            window(.seconds(205), .seconds(385)),
            window(.seconds(205), .seconds(385)),
            window(.seconds(385), .seconds(600)),
        ])
    }

    @Test func dataTransferWindowsMatchSpec() {
        #expect(DataEvents.dataTransferWindows(phases: phases) == [
            window(.seconds(205), .seconds(385)),
            window(.seconds(240), .seconds(445)),
            window(.seconds(120), .seconds(325)),
            window(.seconds(385), .seconds(600)),
            window(.seconds(385), .seconds(600)),
            window(.seconds(205), .seconds(385)),
            window(.seconds(120), .seconds(445)),
            window(.seconds(120), .seconds(385)),
            window(.seconds(205), .seconds(385)),
            window(.seconds(120), .seconds(600)),
        ])
    }

    // MARK: Placing

    @Test func eachEventLandsInItsWindow() {
        var builder = ScheduleBuilder(soundDuration: TestMissions.soundDuration)
        var generator = SeededGenerator(seed: 5)
        builder.addIncomingData(count: 5, phases: phases, using: &generator)
        let times = builder.events.map(\.time)
        let windows = DataEvents.incomingDataWindows(phases: phases)
        #expect(times.count == 5)
        // Events are sorted, so check each against any window it may belong to.
        for time in times {
            #expect(windows.contains { time >= $0.start && time + .milliseconds(3_810) < $0.end })
        }
    }

    @Test func transferIsCompleteTenSecondsLater() throws {
        var builder = ScheduleBuilder(soundDuration: TestMissions.soundDuration)
        var generator = SeededGenerator(seed: 2)
        builder.addDataTransfers(count: 1, phases: phases, using: &generator)
        let transfer = try #require(builder.events.first { $0.kind == .dataTransfer })
        let complete = try #require(builder.events.first { $0.kind == .dataTransferComplete })
        #expect(complete.time == transfer.time + .seconds(10))
        #expect(complete.sounds.isEmpty)
        #expect(builder.busyRanges.count == 1, "complete is text only")
    }

    @Test func windowAfterMissionEndDropsEvent() {
        // 7 minutes with the largest rolls: p3 = 466.98 s lies after end = 420 s.
        let short = PhaseTimes(missionLength: 7, secondPhaseRoll: .milliseconds(35_990),
                               thirdPhaseRoll: .milliseconds(45_990))
        var builder = ScheduleBuilder(soundDuration: TestMissions.soundDuration)
        var generator = SeededGenerator(seed: 1)
        builder.addIncomingData(count: 5, phases: short, using: &generator)
        #expect(builder.dropped == [.incomingData])
        #expect(builder.events.filter { $0.kind == .incomingData }.count == 4)
    }

    @Test func droppedTransferHasNoCompleteEvent() {
        let short = PhaseTimes(missionLength: 7, secondPhaseRoll: .milliseconds(35_990),
                               thirdPhaseRoll: .milliseconds(45_990))
        var builder = ScheduleBuilder(soundDuration: TestMissions.soundDuration)
        var generator = SeededGenerator(seed: 1)
        // Transfers 4 and 5 use [p3, end], which is empty here.
        builder.addDataTransfers(count: 5, phases: short, using: &generator)
        #expect(builder.dropped == [.dataTransfer, .dataTransfer])
        #expect(builder.events.filter { $0.kind == .dataTransfer }.count == 3)
        #expect(builder.events.filter { $0.kind == .dataTransferComplete }.count == 3)
    }

    // MARK: Properties over many seeds

    @Test(arguments: TestMissions.manySeeds)
    func propertiesHoldForManySeeds(_ settings: MissionSettings) {
        for seed in TestMissions.seeds {
            let builder = TestMissions.schedule(settings, seed: seed).builder
            let events = builder.events

            // Every requested event is either placed or reported as dropped.
            let data = events.filter { $0.kind == .incomingData }.count
            let transfers = events.filter { $0.kind == .dataTransfer }.count
            #expect(data + builder.dropped.filter { $0 == .incomingData }.count == settings.incomingData)
            #expect(transfers + builder.dropped.filter { $0 == .dataTransfer }.count == settings.dataTransfer)
            #expect(events.filter { $0.kind == .dataTransferComplete }.count == transfers)

            #expect(events.allSatisfy { $0.time >= .zero })

            // Ranges from the free-slot search overlap others by at most the 0.1 s gap. Outages may
            // overlap by 0.2 s; CommunicationsOutagesTests checks those against every range.
            let outageStarts = Set(events.filter { $0.kind == .communicationsDown }.map(\.time))
            let searched = events.compactMap { event -> ClosedRange<Duration>? in
                guard let cue = event.sounds.first?.cue,
                      event.kind == .incomingData || event.kind == .dataTransfer else { return nil }
                return event.time...(event.time + TestMissions.soundDuration(cue) + ScheduleBuilder.soundGap)
            }
            for range in searched {
                for other in builder.busyRanges where other != range && !outageStarts.contains(other.lowerBound) {
                    let overlap = min(range.upperBound, other.upperBound) - max(range.lowerBound, other.lowerBound)
                    #expect(overlap <= .milliseconds(100), "seed \(seed): \(range) overlaps \(other)")
                }
            }
        }
    }
}
