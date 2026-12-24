//
//  MissionAudioOutput.swift
//  SpaceAlert
//

/// The two independent sound channels of a mission.
nonisolated enum AudioChannel: Hashable, Sendable {
    /// Announcements and `white_noise`. One sound at a time.
    case announcement
    /// The background alarm.
    case alarm
}

/// Plays sounds for `MissionPlayer`. The player decides what plays when; the output only plays.
protocol MissionAudioOutput: AnyObject {
    /// Called when the system pauses the output's sound, for example for a phone call or when
    /// headphones are unplugged. The player then pauses the mission.
    var systemPaused: (() -> Void)? { get set }

    /// Starts `cue` from the beginning on `channel`, replacing what played there.
    /// `finished` is called when the sound ends by itself, never after `stop` or a replacement.
    func play(_ cue: SoundCue, on channel: AudioChannel, loops: Bool, volume: Double,
              finished: @escaping @MainActor () -> Void)
    func stop(_ channel: AudioChannel)
    /// Pauses whatever is playing on `channel`.
    func pause(_ channel: AudioChannel)
    /// Continues what `pause` paused on `channel`. Does not restart a sound that had ended.
    func resume(_ channel: AudioChannel)
    func setVolume(_ volume: Double, on channel: AudioChannel)
}
