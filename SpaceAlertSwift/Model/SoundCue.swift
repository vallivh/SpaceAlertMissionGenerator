//
//  SoundCue.swift
//  SpaceAlert
//

import Foundation

/// A single spoken announcement or sound effect, backed by one mp3 file per voice pack.
///
/// Replaces the comma-separated sound name strings of the original implementation
/// (e.g. `"alert,time_t_plus_1,threat,zone_red"` becomes `[.alert, .turn(1), .threat, .zoneRed]`).
///
/// When adding a case, also add it to `allCases` below; the compiler cannot check that list.
nonisolated enum SoundCue: Hashable, Sendable {

    // MARK: Phases and mission timing
    case beginFirstPhase
    case firstPhaseEndsIn1Minute
    case firstPhaseEndsIn20Seconds
    case firstPhaseEnds
    case secondPhaseBegins
    case secondPhaseEndsIn1Minute
    case secondPhaseEndsIn20Seconds
    case secondPhaseEnds
    case thirdPhaseBegins
    case operationEndsIn1Minute
    case operationEndsIn20Seconds
    case operationEnds

    // MARK: Threats
    case alert
    /// "Time T plus n", n in 1...13.
    case turn(Int)
    case threat
    case seriousThreat
    case internalThreat
    case seriousInternalThreat
    case zoneRed
    case zoneWhite
    case zoneBlue
    case `repeat`

    // MARK: Other mission events
    case incomingData
    case dataTransfer
    case communicationsDown
    case communicationsRestored
    case whiteNoise
    /// Background alarm loop, one per phase (1...3).
    case redAlert(phase: Int)
    case earlyHyperspace

    // MARK: Walkthrough
    case resetShip
    case performCrewActions
    case crewDelayed
    case computerChecked
    case computerNotCheckedCrewDelayed
    case resolveLaserFire
    case resolveRocket
    case resolveRocketAndLaser
    case rocketLaunch
    case moveRocket
    case threatFrom
    case advances
    case externalKill
    case externalSurvives
    case internalKill
    case internalSurvives
    case observeSingle
    case observeMultiple
    case shipDestroyed

    /// Valid range for `.turn(_:)`.
    static let turns = 1...13
    /// Valid range for `.redAlert(phase:)`.
    static let phases = 1...3

    /// File name (without the `.mp3` extension) inside a voice pack folder.
    var fileName: String {
        switch self {
        case .beginFirstPhase: "begin_first_phase"
        case .firstPhaseEndsIn1Minute: "first_phase_ends_in_1_minute"
        case .firstPhaseEndsIn20Seconds: "first_phase_ends_in_20_seconds"
        case .firstPhaseEnds: "first_phase_ends"
        case .secondPhaseBegins: "second_phase_begins"
        case .secondPhaseEndsIn1Minute: "second_phase_ends_in_1_minute"
        case .secondPhaseEndsIn20Seconds: "second_phase_ends_in_20_seconds"
        case .secondPhaseEnds: "second_phase_ends"
        case .thirdPhaseBegins: "third_phase_begins"
        case .operationEndsIn1Minute: "operation_ends_in_1_minute"
        case .operationEndsIn20Seconds: "operation_ends_in_20_seconds"
        case .operationEnds: "operation_ends"
        case .alert: "alert"
        case .turn(let turn): "time_t_plus_\(turn)"
        case .threat: "threat"
        case .seriousThreat: "serious_threat"
        case .internalThreat: "internal_threat"
        case .seriousInternalThreat: "serious_internal_threat"
        case .zoneRed: "zone_red"
        case .zoneWhite: "zone_white"
        case .zoneBlue: "zone_blue"
        case .repeat: "repeat"
        case .incomingData: "incoming_data"
        case .dataTransfer: "data_transfer"
        case .communicationsDown: "communications_down"
        case .communicationsRestored: "communications_restored"
        case .whiteNoise: "white_noise"
        case .redAlert(let phase): "red_alert_\(phase)"
        case .earlyHyperspace: "early_hyperspace"
        case .resetShip: "reset_ship"
        case .performCrewActions: "perform_crew_actions"
        case .crewDelayed: "crew_delayed"
        case .computerChecked: "computer_checked"
        case .computerNotCheckedCrewDelayed: "computer_not_checked_crew_delayed"
        case .resolveLaserFire: "resolve_laser_fire"
        case .resolveRocket: "resolve_rocket"
        case .resolveRocketAndLaser: "resolve_rocket_and_laser"
        case .rocketLaunch: "rocket_launch"
        case .moveRocket: "move_rocket"
        case .threatFrom: "threat_from"
        case .advances: "advances"
        case .externalKill: "external_kill"
        case .externalSurvives: "external_survives"
        case .internalKill: "internal_kill"
        case .internalSurvives: "internal_survives"
        case .observeSingle: "observe_single"
        case .observeMultiple: "observe_multiple"
        case .shipDestroyed: "ship_destroyed"
        }
    }
}

extension SoundCue: CaseIterable {
    /// Every valid cue, with `.turn` and `.redAlert` expanded over their ranges.
    nonisolated static var allCases: [SoundCue] {
        var cues: [SoundCue] = [
            .beginFirstPhase, .firstPhaseEndsIn1Minute, .firstPhaseEndsIn20Seconds, .firstPhaseEnds,
            .secondPhaseBegins, .secondPhaseEndsIn1Minute, .secondPhaseEndsIn20Seconds, .secondPhaseEnds,
            .thirdPhaseBegins, .operationEndsIn1Minute, .operationEndsIn20Seconds, .operationEnds,
            .alert, .threat, .seriousThreat, .internalThreat, .seriousInternalThreat,
            .zoneRed, .zoneWhite, .zoneBlue, .repeat,
            .incomingData, .dataTransfer, .communicationsDown, .communicationsRestored,
            .whiteNoise, .earlyHyperspace,
            .resetShip, .performCrewActions, .crewDelayed, .computerChecked, .computerNotCheckedCrewDelayed,
            .resolveLaserFire, .resolveRocket, .resolveRocketAndLaser, .rocketLaunch, .moveRocket,
            .threatFrom, .advances, .externalKill, .externalSurvives, .internalKill, .internalSurvives,
            .observeSingle, .observeMultiple, .shipDestroyed,
        ]
        cues += turns.map { .turn($0) }
        cues += phases.map { .redAlert(phase: $0) }
        return cues
    }
}
