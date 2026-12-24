//
//  VoicePack.swift
//  SpaceAlert
//

import Foundation

/// A set of recorded announcements, stored as `Voices/<directoryName>/<cue>.mp3` in the app bundle.
///
/// Not every voice has recorded every cue. Missing cues fall back to the default English voice;
/// the walkthrough uses `walkthroughVoice` so it stays in one speaker.
nonisolated enum VoicePack: String, CaseIterable, Identifiable, Sendable {
    case englishSimone = "English -- Simone"
    case englishOriginal = "English -- Original"
    case frenchPhilippe = "French -- Philippe"
    case germanClaudia = "German -- Claudia"
    case germanOriginal = "German -- Original"
    case spanishJuanlu = "Spanish -- Juanlu"
    // Disabled: the "Spanish -- Daniel" recordings are missing from the repository.
    // Re-enable (and map it to `.spanishJuanlu` in `walkthroughVoice` if it lacks walkthrough
    // recordings) once the files are added to Resources/Voices.
    // case spanishDaniel = "Spanish -- Daniel"
    case italianTheGoblin = "Italian -- The Goblin"
    case czechAles = "Czech -- Ales"
    case czechOriginal = "Czech -- Original"
    case russianArtem = "Russian -- Artem"
    // TODO: Map the numbered recordings 01.mp3–32.mp3 in "Swedish -- Simon" to their cues
    // (rename them to the matching `SoundCue.fileName`). Until then, every cue without a
    // named Swedish file (e.g. T+9…T+13 and the walkthrough announcements) falls back to English.
    case swedishSimon = "Swedish -- Simon"

    static let `default`: VoicePack = .englishSimone

    var id: String { rawValue }

    /// Folder name below `Voices/` in the app bundle.
    var directoryName: String { rawValue }

    /// The voice to use for the whole post-mission walkthrough.
    ///
    /// "Original" voices have no walkthrough recordings. Like the original app, the entire
    /// walkthrough switches to the modern voice of the same language, so one sentence
    /// is never spoken by two different speakers.
    var walkthroughVoice: VoicePack {
        switch self {
        case .englishOriginal: .englishSimone
        case .germanOriginal: .germanClaudia
        case .czechOriginal: .czechAles
        case .swedishSimon: .englishSimone // Until the numbered recordings are mapped (see TODO above).
        default: self
        }
    }

    /// The location of the recording for `cue`, falling back to the default voice if this
    /// voice lacks it (as the original app did). Returns `nil` only if neither has the cue.
    func url(for cue: SoundCue, in bundle: Bundle = .main) -> URL? {
        for voice in [self, .default] {
            if let url = bundle.url(
                forResource: cue.fileName,
                withExtension: "mp3",
                subdirectory: "Voices/\(voice.directoryName)"
            ) {
                return url
            }
        }
        return nil
    }
}
