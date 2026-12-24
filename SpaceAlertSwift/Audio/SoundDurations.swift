//
//  SoundDurations.swift
//  SpaceAlert
//

import AVFAudio
import Foundation

/// The lengths of the sounds the mission generator measures, for one voice.
///
/// Reading the files is slow, so the table is loaded once with `load(voice:bundle:)` and then
/// answers `MissionGenerator.generate(settings:soundDuration:using:)` synchronously.
nonisolated struct SoundDurations: Sendable {

    enum LoadError: Error, CustomStringConvertible {
        /// Neither the voice nor the default voice has a file for the cue.
        case missingFile(SoundCue, VoicePack)
        /// The file exists but reports no positive length.
        case invalidDuration(SoundCue, URL)

        var description: String {
            switch self {
            case .missingFile(let cue, let voice):
                "No recording of \(cue.fileName) in \(voice.directoryName) or \(VoicePack.default.directoryName)"
            case .invalidDuration(let cue, let url):
                "\(cue.fileName) has no positive length: \(url.path(percentEncoded: false))"
            }
        }
    }

    let voice: VoicePack
    private let durations: [SoundCue: Duration]

    /// Reads the length of every cue in `MissionGenerator.measuredCues`, off the main actor.
    ///
    /// Throws instead of using a length of 0, because a wrong length would silently let
    /// announcements overlap.
    @concurrent
    static func load(voice: VoicePack, bundle: Bundle = .main) async throws -> SoundDurations {
        var durations: [SoundCue: Duration] = [:]
        for cue in MissionGenerator.measuredCues {
            guard let url = voice.url(for: cue, in: bundle) else {
                throw LoadError.missingFile(cue, voice)
            }
            // Like the original, which asked AVAudioPlayer for the length.
            let seconds = try AVAudioPlayer(contentsOf: url).duration
            guard seconds > 0 else {
                throw LoadError.invalidDuration(cue, url)
            }
            durations[cue] = .seconds(seconds)
        }
        return SoundDurations(voice: voice, durations: durations)
    }

    /// The length of `cue`. Pass this as `soundDuration` to the generator.
    ///
    /// Stops the app if `cue` was not loaded: that means `MissionGenerator.measuredCues`
    /// is missing a cue the generator uses.
    func duration(of cue: SoundCue) -> Duration {
        guard let duration = durations[cue] else {
            preconditionFailure("\(cue.fileName) is not in MissionGenerator.measuredCues")
        }
        return duration
    }
}
