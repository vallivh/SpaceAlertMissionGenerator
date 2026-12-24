//
//  MissionGenerator.swift
//  SpaceAlert
//

/// A generated mission, ready to play.
nonisolated struct Mission: Equatable, Sendable {
    let settings: MissionSettings
    let phases: PhaseTimes
    /// Sorted by time. Events at the same time keep the order they were generated in.
    let events: [MissionEvent]
    /// In slot order, T+1 first. Needed later for the debriefing.
    let threats: [ScheduledThreat]
    /// Events that found no room, in the order they were tried.
    let dropped: [MissionEventKind]
    /// Time taken by announcements, in the order it was marked. For checks, not for playing.
    let busyRanges: [ClosedRange<Duration>]
}

nonisolated enum MissionGenerator {

    /// Every cue whose length `generate` may ask `soundDuration` for. The looping sounds
    /// (`whiteNoise`, `redAlert`) are scheduled but never measured, so they are not listed.
    static let measuredCues: Set<SoundCue> = Set([
        .beginFirstPhase, .firstPhaseEndsIn1Minute, .firstPhaseEndsIn20Seconds, .firstPhaseEnds,
        .secondPhaseBegins, .secondPhaseEndsIn1Minute, .secondPhaseEndsIn20Seconds, .secondPhaseEnds,
        .thirdPhaseBegins, .operationEndsIn1Minute, .operationEndsIn20Seconds, .operationEnds,
        .alert, .threat, .seriousThreat, .internalThreat, .seriousInternalThreat,
        .zoneWhite, .zoneRed, .zoneBlue, .repeat,
        .incomingData, .dataTransfer, .communicationsDown, .communicationsRestored,
    ] + (1...2 * ThreatPoints.slotsPerPhase).map { SoundCue.turn($0) })

    /// Generates a mission in this order: phases, fixed announcements, threats, incoming data,
    /// data transfers, communications outages. The order decides which random numbers each step
    /// gets and which time ranges are already busy.
    ///
    /// `soundDuration` gives the length of each sound in the chosen voice. All randomness comes
    /// from `generator`, so the same seed gives the same mission.
    static func generate(settings: MissionSettings, soundDuration: @escaping (SoundCue) -> Duration,
                         using generator: inout some RandomNumberGenerator) -> Mission {
        let phases = PhaseTimes(missionLength: settings.missionLength, using: &generator)
        var builder = ScheduleBuilder(soundDuration: soundDuration)
        builder.addFixedAnnouncements(phases: phases, isShort: settings.isShort)

        let points = ThreatPoints.distribute(settings: settings, using: &generator)
        let order = ThreatZones.zoneOrder(isShort: settings.isShort, using: &generator)
        let threats = ThreatTimes.schedule(ThreatZones.assign(points: points, order: order),
                                           phases: phases, isShort: settings.isShort, using: &generator)
        builder.addThreats(threats)

        builder.addIncomingData(count: settings.incomingData, phases: phases, using: &generator)
        builder.addDataTransfers(count: settings.dataTransfer, phases: phases, using: &generator)

        let lengths = CommunicationsOutages.lengths(communicationsDown: settings.communicationsDown,
                                                    using: &generator)
        builder.addCommunicationsOutages(lengths: lengths, end: phases.end, using: &generator)

        return Mission(settings: settings, phases: phases, events: builder.events, threats: threats,
                       dropped: builder.dropped, busyRanges: builder.busyRanges)
    }
}
