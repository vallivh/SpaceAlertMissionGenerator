//
//  VoicePackTests.swift
//  SpaceAlertSwiftTests
//

import Foundation
import Testing
@testable import SpaceAlertSwift

struct VoicePackTests {

    /// Name of the voice folder that contains `url`.
    private func folder(of url: URL?) -> String? {
        url?.deletingLastPathComponent().lastPathComponent
    }

    @Test func defaultVoiceHasEveryCueWithoutFallback() {
        for cue in SoundCue.allCases {
            #expect(folder(of: VoicePack.default.url(for: cue)) == VoicePack.default.directoryName,
                    "\(cue.fileName) is not recorded by the default voice")
        }
    }

    /// A misnamed file would silently fall back to English, so every file must match a cue.
    @Test(arguments: VoicePack.allCases)
    func everyFileMatchesACue(_ voice: VoicePack) throws {
        let directory = try #require(Bundle.main.resourceURL)
            .appending(path: "Voices/\(voice.directoryName)")
        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path(percentEncoded: false))
            .filter { $0.hasSuffix(".mp3") }
            .map { String($0.dropLast(4)) }
            // Swedish 01…32 are not mapped yet (see the TODO on `VoicePack.swedishSimon`).
            .filter { !(voice == .swedishSimon && $0.allSatisfy(\.isNumber)) }
        let known = Set(SoundCue.allCases.map(\.fileName))
        let unknown = names.filter { !known.contains($0) }.sorted()
        #expect(unknown.isEmpty, "\(voice.directoryName) has files matching no cue: \(unknown)")
    }

    /// The walkthrough must use a voice that recorded it, so it is not mixed cue by cue.
    @Test(arguments: VoicePack.allCases)
    func walkthroughVoiceHasWalkthroughRecordings(_ voice: VoicePack) {
        let walkthrough = voice.walkthroughVoice
        #expect(folder(of: walkthrough.url(for: .resetShip)) == walkthrough.directoryName)
    }

    @Test func originalVoiceUsesSameLanguageForWalkthrough() {
        #expect(VoicePack.germanOriginal.walkthroughVoice == .germanClaudia)
    }

    @Test func swedishUsesOwnRecordingWhenAvailable() {
        #expect(folder(of: VoicePack.swedishSimon.url(for: .beginFirstPhase)) == "Swedish -- Simon")
    }

    @Test func swedishFallsBackToEnglishForUnmappedCues() {
        #expect(folder(of: VoicePack.swedishSimon.url(for: .resetShip)) == "English -- Simone")
    }
}
