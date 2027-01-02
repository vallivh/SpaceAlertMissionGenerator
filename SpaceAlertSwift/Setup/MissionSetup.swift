//
//  MissionSetup.swift
//  SpaceAlert
//

import Foundation
import Observation

/// The state of the Setup screen: mission settings, mission type, player count and voice.
///
/// Rules:
/// - Choosing a mission type or a player count sets all five values from the preset.
///   With "Custom" (`missionType == nil`), neither changes any value.
/// - Changing any single value switches the mission type to "Custom", even if the values
///   then match a preset. The player count stays.
/// - With 1 player, incoming data, data transfers and communications outages are left out of
///   the mission (`missionSettings`). The stored values stay, so "Custom" gets them back
///   when the player count changes again.
/// - In short missions the threat level is at most 4. Shortening the mission lowers it to 4;
///   lengthening the mission again does not raise it back.
///
/// Every change is saved to `defaults` and restored on the next launch.
@Observable
final class MissionSetup {

    static let defaultMissionType = MissionType.standard
    static let defaultPlayerCount = PlayerCount.five

    /// The values shown on the Setup screen.
    private(set) var settings: MissionSettings {
        didSet { save() }
    }

    /// The selected mission type; `nil` means "Custom".
    var missionType: MissionType? {
        didSet {
            applyPreset()
            save()
        }
    }

    var playerCount: PlayerCount {
        didSet {
            applyPreset()
            save()
        }
    }

    var voice: VoicePack {
        didSet { save() }
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let selection = Self.storedSelection(in: defaults)
        missionType = selection.missionType
        playerCount = selection.playerCount

        if let missionType = selection.missionType {
            // Presets always come from the current table, so changed preset values reach
            // everyone who has that mission type selected.
            settings = Self.capped(missionType.settings(for: selection.playerCount))
        } else {
            let fallback = Self.defaultMissionType.settings(for: Self.defaultPlayerCount)
            func value(_ key: String, _ fallbackValue: Int) -> Int {
                defaults.object(forKey: key) as? Int ?? fallbackValue
            }
            // `MissionSettings` clamps stored values that are out of range.
            settings = Self.capped(MissionSettings(
                missionLength: value(Key.missionLength, fallback.missionLength),
                threatLevel: value(Key.threatLevel, fallback.threatLevel),
                incomingData: value(Key.incomingData, fallback.incomingData),
                dataTransfer: value(Key.dataTransfer, fallback.dataTransfer),
                communicationsDown: value(Key.communicationsDown, fallback.communicationsDown)
            ))
        }

        voice = defaults.string(forKey: Key.voice).flatMap(VoicePack.init(rawValue:)) ?? .default

        if selection.isMigrated {
            save()
            defaults.removeObject(forKey: Key.legacyPreset)
        }
    }

    /// The settings the mission is generated with.
    var missionSettings: MissionSettings {
        playerCount.hasCrewAnnouncements ? settings : settings.withoutCrewAnnouncements
    }

    // MARK: Single values

    var missionLength: Int {
        get { settings.missionLength }
        set { edit(missionLength: newValue) }
    }

    var threatLevel: Int {
        get { settings.threatLevel }
        set { edit(threatLevel: newValue) }
    }

    var incomingData: Int {
        get { settings.incomingData }
        set { edit(incomingData: newValue) }
    }

    var dataTransfer: Int {
        get { settings.dataTransfer }
        set { edit(dataTransfer: newValue) }
    }

    var communicationsDown: Int {
        get { settings.communicationsDown }
        set { edit(communicationsDown: newValue) }
    }

    /// The threat levels the user can choose for the current mission length.
    var threatLevelRange: ClosedRange<Int> {
        let range = MissionSettings.threatLevelRange
        return settings.isShort
            ? range.lowerBound...MissionSettings.maximumShortMissionThreatLevel
            : range
    }

    // MARK: Private

    private func applyPreset() {
        if let missionType {
            settings = Self.capped(missionType.settings(for: playerCount))
        }
    }

    private func edit(missionLength: Int? = nil, threatLevel: Int? = nil, incomingData: Int? = nil,
                      dataTransfer: Int? = nil, communicationsDown: Int? = nil) {
        settings = Self.capped(MissionSettings(
            missionLength: missionLength ?? settings.missionLength,
            threatLevel: threatLevel ?? settings.threatLevel,
            incomingData: incomingData ?? settings.incomingData,
            dataTransfer: dataTransfer ?? settings.dataTransfer,
            communicationsDown: communicationsDown ?? settings.communicationsDown
        ))
        missionType = nil
    }

    /// Lowers the threat level to 4 in short missions.
    private static func capped(_ settings: MissionSettings) -> MissionSettings {
        guard settings.isShort, settings.threatLevel > MissionSettings.maximumShortMissionThreatLevel else {
            return settings
        }
        return MissionSettings(
            missionLength: settings.missionLength,
            threatLevel: MissionSettings.maximumShortMissionThreatLevel,
            incomingData: settings.incomingData,
            dataTransfer: settings.dataTransfer,
            communicationsDown: settings.communicationsDown
        )
    }

    private func save() {
        defaults.set(missionType?.rawValue ?? Key.customMissionType, forKey: Key.missionType)
        defaults.set(playerCount.rawValue, forKey: Key.playerCount)
        defaults.set(settings.missionLength, forKey: Key.missionLength)
        defaults.set(settings.threatLevel, forKey: Key.threatLevel)
        defaults.set(settings.incomingData, forKey: Key.incomingData)
        defaults.set(settings.dataTransfer, forKey: Key.dataTransfer)
        defaults.set(settings.communicationsDown, forKey: Key.communicationsDown)
        defaults.set(voice.rawValue, forKey: Key.voice)
    }

    // MARK: Stored selection

    private struct Selection {
        var missionType: MissionType?
        var playerCount: PlayerCount
        /// True if the selection was read from the 2.0 key and must be written in the new format.
        var isMigrated = false
    }

    private static func storedSelection(in defaults: UserDefaults) -> Selection {
        if let storedType = defaults.string(forKey: Key.missionType) {
            let playerCount = defaults.string(forKey: Key.playerCount).flatMap(PlayerCount.init(rawValue:))
            return Selection(missionType: MissionType(rawValue: storedType),
                             playerCount: playerCount ?? defaultPlayerCount)
        }
        if let legacyPreset = defaults.string(forKey: Key.legacyPreset) {
            var selection = migrated(legacyPreset: legacyPreset)
            selection.isMigrated = true
            return selection
        }
        return Selection(missionType: defaultMissionType, playerCount: defaultPlayerCount)
    }

    /// Maps the mission types of version 2.0 to mission type and player count.
    /// "Advanced" becomes "Custom" and keeps its stored values, because its values match the
    /// Double Action missions, which need the expansion.
    private static func migrated(legacyPreset: String) -> Selection {
        switch legacyPreset {
        case "standard4Players": Selection(missionType: .standard, playerCount: .twoToFour)
        case "standard5Players": Selection(missionType: .standard, playerCount: .five)
        case "advanced4Players": Selection(missionType: nil, playerCount: .twoToFour)
        case "advanced5Players": Selection(missionType: nil, playerCount: .five)
        case "loneWolf": Selection(missionType: .standard, playerCount: .one)
        case "training": Selection(missionType: .training, playerCount: .five)
        default: Selection(missionType: nil, playerCount: defaultPlayerCount)
        }
    }

    private enum Key {
        static let missionType = "setup.missionType"
        /// Stored for "Custom", so it is not mistaken for "nothing stored yet".
        static let customMissionType = "custom"
        static let playerCount = "setup.playerCount"
        /// Mission type and player count in one value, as stored by version 2.0.
        static let legacyPreset = "setup.preset"
        static let missionLength = "setup.missionLength"
        static let threatLevel = "setup.threatLevel"
        static let incomingData = "setup.incomingData"
        static let dataTransfer = "setup.dataTransfer"
        static let communicationsDown = "setup.communicationsDown"
        static let voice = "setup.voice"
    }
}
