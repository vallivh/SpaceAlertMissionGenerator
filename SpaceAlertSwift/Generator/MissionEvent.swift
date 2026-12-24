//
//  MissionEvent.swift
//  SpaceAlert
//

/// What happens at a point in the mission. The user interface turns it into text.
nonisolated enum MissionEventKind: Hashable, Sendable {
    case firstPhaseBegins
    case firstPhaseEndsIn1Minute
    case firstPhaseEndsIn20Seconds
    case firstPhaseEndsIn7Seconds
    case secondPhaseBegins
    case secondPhaseEndsIn1Minute
    case secondPhaseEndsIn20Seconds
    case secondPhaseEndsIn7Seconds
    case thirdPhaseBegins
    case operationEndsIn1Minute
    case operationEndsIn20Seconds
    case operationEndsIn7Seconds
    case operationEnded
    case threat(Threat)
    case incomingData
    case dataTransfer
    case dataTransferComplete
}

/// A sound with its own start time. The sounds of one announcement play one after another.
nonisolated struct ScheduledSound: Hashable, Sendable {
    let cue: SoundCue
    let start: Duration
}

nonisolated struct MissionEvent: Hashable, Sendable {
    let time: Duration
    let kind: MissionEventKind
    /// Empty for text-only events.
    let sounds: [ScheduledSound]
}
