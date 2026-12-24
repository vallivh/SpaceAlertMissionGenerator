//
//  AVMissionAudioOutput.swift
//  SpaceAlert
//

import AVFAudio
import Foundation
import os

/// Plays the mission with one `AVAudioPlayer` per sound file.
///
/// `AVAudioPlayer` rather than `AVAudioEngine` with `AVAudioPlayerNode`: the player starts sounds
/// from a 10 ms clock and needs no sample-accurate timing or mixing effects. `AVAudioPlayer`
/// brings looping, volume, pause and a finish callback that, unlike the completion handler of
/// `AVAudioPlayerNode`, is not called on `stop()`. It also needs no engine that has to be
/// restarted after route changes.
final class AVMissionAudioOutput: NSObject, MissionAudioOutput, AVAudioPlayerDelegate {

    private static let logger = Logger(subsystem: "SpaceAlertSwift", category: "Audio")

    let voice: VoicePack
    private let bundle: Bundle
    /// One player per cue, created on first use or by `preload(for:)`.
    private var players: [SoundCue: AVAudioPlayer] = [:]
    private var current: [AudioChannel: AVAudioPlayer] = [:]
    private var finishHandlers: [AudioChannel: @MainActor () -> Void] = [:]
    private var paused: Set<AudioChannel> = []

    var systemPaused: (() -> Void)?

    /// Sets up the audio session with the playback category, so sound keeps playing when the
    /// ring/silent switch is set to silent or the screen is locked.
    init(voice: VoicePack, bundle: Bundle = .main) throws {
        self.voice = voice
        self.bundle = bundle
        super.init()
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback)
        try session.setActive(true)
        // Selector-based observers are removed automatically when the output goes away.
        NotificationCenter.default.addObserver(self, selector: #selector(sessionWasInterrupted(_:)),
                                               name: AVAudioSession.interruptionNotification, object: session)
        NotificationCenter.default.addObserver(self, selector: #selector(routeDidChange(_:)),
                                               name: AVAudioSession.routeChangeNotification, object: session)
    }

    /// Loads every sound of `mission` and all alarm sounds now, so starting them later is quick.
    func preload(for mission: Mission) {
        let cues = Set(mission.events.flatMap(\.sounds).map(\.cue))
            .union(SoundCue.phases.map { .redAlert(phase: $0) })
        for cue in cues {
            _ = player(for: cue)
        }
    }

    // MARK: MissionAudioOutput

    func play(_ cue: SoundCue, on channel: AudioChannel, loops: Bool, volume: Double,
              finished: @escaping @MainActor () -> Void) {
        stop(channel)
        guard let player = player(for: cue) else {
            // Nothing to play; tell the player right away so the alarm is not ducked for nothing.
            finished()
            return
        }
        player.numberOfLoops = loops ? -1 : 0
        player.volume = Float(volume)
        player.currentTime = 0
        current[channel] = player
        finishHandlers[channel] = finished
        player.play()
    }

    func stop(_ channel: AudioChannel) {
        current.removeValue(forKey: channel)?.stop()
        finishHandlers[channel] = nil
        paused.remove(channel)
    }

    /// Pauses the sound on `channel` unless it has ended. Does not check `isPlaying`: after an
    /// interruption the system has already stopped the player, and it must still resume later.
    func pause(_ channel: AudioChannel) {
        guard let player = current[channel] else { return }
        player.pause()
        paused.insert(channel)
    }

    func resume(_ channel: AudioChannel) {
        guard paused.remove(channel) != nil, let player = current[channel] else { return }
        // An interruption deactivates the session; resuming after it needs it active again.
        do {
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            Self.logger.error("Cannot activate the audio session: \(error, privacy: .public)")
        }
        player.play()
    }

    func setVolume(_ volume: Double, on channel: AudioChannel) {
        current[channel]?.volume = Float(volume)
    }

    // MARK: AVAudioPlayerDelegate

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let id = ObjectIdentifier(player)
        Task { @MainActor in
            self.playerDidFinish(id)
        }
    }

    /// Calls the finish handler, unless the player was replaced or restarted in the meantime.
    /// The delegate only reports a natural end, so a paused sound that ended just before the
    /// pause counts as ended too.
    private func playerDidFinish(_ id: ObjectIdentifier) {
        guard let (channel, player) = current.first(where: { ObjectIdentifier($0.value) == id }),
              !player.isPlaying else { return }
        current[channel] = nil
        paused.remove(channel)
        finishHandlers.removeValue(forKey: channel)?()
    }

    // MARK: System pauses

    /// The system has stopped the sound, for example for a phone call, Siri or an alarm.
    @objc nonisolated private func sessionWasInterrupted(_ notification: Notification) {
        guard let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              AVAudioSession.InterruptionType(rawValue: rawType) == .began else { return }
        Task { @MainActor in
            self.systemPaused?()
        }
    }

    /// Headphones or another output were removed. Pause, as Apple recommends, so the mission
    /// does not suddenly play from the speaker.
    @objc nonisolated private func routeDidChange(_ notification: Notification) {
        guard let rawReason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
              AVAudioSession.RouteChangeReason(rawValue: rawReason) == .oldDeviceUnavailable else { return }
        Task { @MainActor in
            self.systemPaused?()
        }
    }

    // MARK: Players

    private func player(for cue: SoundCue) -> AVAudioPlayer? {
        if let player = players[cue] {
            return player
        }
        guard let url = voice.url(for: cue, in: bundle) else {
            Self.logger.error("No recording of \(cue.fileName, privacy: .public) in \(self.voice.directoryName, privacy: .public)")
            return nil
        }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.delegate = self
            player.prepareToPlay()
            players[cue] = player
            return player
        } catch {
            Self.logger.error("Cannot load \(url.lastPathComponent, privacy: .public): \(error, privacy: .public)")
            return nil
        }
    }
}
