//
//  SpaceAlertSwiftTests.swift
//  SpaceAlertSwiftTests
//

import Foundation
import Testing

/// Verifies that the voice folders are copied into the app bundle with their
/// directory structure intact (`Voices/<voice name>/<cue>.mp3`).
struct VoiceBundlingTests {

    @Test func defaultVoiceIsBundledAsSubdirectory() throws {
        let url = Bundle.main.url(
            forResource: "begin_first_phase",
            withExtension: "mp3",
            subdirectory: "Voices/English -- Simone"
        )
        #expect(url != nil)
    }

    @Test func swedishVoiceIsBundled() throws {
        let url = Bundle.main.url(
            forResource: "begin_first_phase",
            withExtension: "mp3",
            subdirectory: "Voices/Swedish -- Simon"
        )
        #expect(url != nil)
    }
}
