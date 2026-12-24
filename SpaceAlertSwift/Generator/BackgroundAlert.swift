//
//  BackgroundAlert.swift
//  SpaceAlert
//

/// The alarm that loops under the whole mission, from 0 to `end`.
///
/// The player asks which alarm plays and how loud; nothing is scheduled for it. While any other
/// sound plays, the alarm is ducked, so it can never cut off an announcement.
nonisolated enum BackgroundAlert {

    /// Volume at the start of the mission.
    static let startVolume = 0.2
    /// Added over the mission, so the volume nears 0.9 at `end`.
    static let volumeRise = 0.7
    /// Share of the normal volume while another sound plays. Chosen by ear, not from the original.
    static let duckFactor = 0.3

    /// `red_alert_1` before p2, `red_alert_2` before p3, `red_alert_3` after.
    /// Short missions switch at p3 too, if it lies before `end`.
    static func cue(at time: Duration, phases: PhaseTimes) -> SoundCue {
        .redAlert(phase: time < phases.secondPhase ? 1 : time < phases.thirdPhase ? 2 : 3)
    }

    /// `0.2 + 0.7 × time / end`, times `duckFactor` while another sound plays.
    static func volume(at time: Duration, end: Duration, isDucked: Bool) -> Double {
        let volume = startVolume + volumeRise * (time / end)
        return isDucked ? volume * duckFactor : volume
    }
}
