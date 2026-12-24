//
//  DataEvents.swift
//  SpaceAlert
//

/// A time window for the free-slot search. `start` may lie after `end`; then there is no room.
nonisolated struct TimeWindow: Hashable, Sendable {
    let start: Duration
    let end: Duration
}

nonisolated enum DataEvents {

    /// "Data transfer complete" follows every transfer after this time. It is text only.
    static let transferDuration: Duration = .seconds(10)

    /// Windows for "Incoming data" 1 to 5. Not limited to the mission end, like the original.
    static func incomingDataWindows(phases: PhaseTimes) -> [TimeWindow] {
        let (p2, p3, end) = (phases.secondPhase, phases.thirdPhase, phases.end)
        let early = TimeWindow(start: .milliseconds(300), end: p2)
        let phase2 = TimeWindow(start: p2, end: p3)
        return [early, early, phase2, phase2, TimeWindow(start: p3, end: end)]
    }

    /// Windows for "Data transfer" 1 to 10. Not limited to the mission end, like the original.
    static func dataTransferWindows(phases: PhaseTimes) -> [TimeWindow] {
        let (p2, p3, end) = (phases.secondPhase, phases.thirdPhase, phases.end)
        let phase2 = TimeWindow(start: p2, end: p3)
        let phase3 = TimeWindow(start: p3, end: end)
        return [
            phase2,
            TimeWindow(start: .seconds(240), end: p2 + .seconds(240)),
            TimeWindow(start: .seconds(120), end: p2 + .seconds(120)),
            phase3,
            phase3,
            phase2,
            TimeWindow(start: .seconds(120), end: p2 + .seconds(240)),
            TimeWindow(start: .seconds(120), end: p3),
            phase2,
            TimeWindow(start: .seconds(120), end: end),
        ]
    }
}

nonisolated extension ScheduleBuilder {

    /// Places `count` "Incoming data" events, one per window from the start of the table.
    mutating func addIncomingData(count: Int, phases: PhaseTimes,
                                  using generator: inout some RandomNumberGenerator) {
        for window in DataEvents.incomingDataWindows(phases: phases).prefix(count) {
            addAtFreeSlot(.incomingData, sound: .incomingData,
                          from: window.start, to: window.end, using: &generator)
        }
    }

    /// Places `count` "Data transfer" events, each followed by "Data transfer complete".
    mutating func addDataTransfers(count: Int, phases: PhaseTimes,
                                   using generator: inout some RandomNumberGenerator) {
        for window in DataEvents.dataTransferWindows(phases: phases).prefix(count) {
            if let time = addAtFreeSlot(.dataTransfer, sound: .dataTransfer,
                                        from: window.start, to: window.end, using: &generator) {
                add(.dataTransferComplete, at: time + DataEvents.transferDuration)
            }
        }
    }
}
