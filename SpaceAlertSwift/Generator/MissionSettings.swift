//
//  MissionSettings.swift
//  SpaceAlert
//

/// The five inputs of the mission generator.
///
/// Ranges match the sliders in the original `SetupViewController.xib`. Out-of-range values are clamped.
nonisolated struct MissionSettings: Hashable, Sendable {

    static let missionLengthRange = 7...14
    static let threatLevelRange = 1...16
    static let incomingDataRange = 0...5
    static let dataTransferRange = 0...10
    static let communicationsDownRange = 0...100

    /// Short missions have threats only in phase 1 and no phase 3 announcements.
    static let maximumShortMissionLength = 8
    /// Short missions only use T+1 to T+4, one point each.
    static let maximumShortMissionThreatLevel = 4

    /// Minutes.
    let missionLength: Int
    /// Total threat points as set by the user. Use `effectiveThreatLevel` for generating.
    let threatLevel: Int
    /// Number of "Incoming data" announcements.
    let incomingData: Int
    /// Number of "Data transfer" announcements.
    let dataTransfer: Int
    /// Total communications outage in seconds.
    let communicationsDown: Int

    init(missionLength: Int, threatLevel: Int, incomingData: Int, dataTransfer: Int, communicationsDown: Int) {
        self.missionLength = missionLength.clamped(to: Self.missionLengthRange)
        self.threatLevel = threatLevel.clamped(to: Self.threatLevelRange)
        self.incomingData = incomingData.clamped(to: Self.incomingDataRange)
        self.dataTransfer = dataTransfer.clamped(to: Self.dataTransferRange)
        self.communicationsDown = communicationsDown.clamped(to: Self.communicationsDownRange)
    }

    var isShort: Bool {
        missionLength <= Self.maximumShortMissionLength
    }

    /// Threat level the generator works with: at most 4 in short missions.
    ///
    /// The original writes the clamped value back into the user's settings; this only clamps for generating.
    var effectiveThreatLevel: Int {
        isShort ? min(threatLevel, Self.maximumShortMissionThreatLevel) : threatLevel
    }
}

/// Mission types from the original setup screen, in the order of its picker ("Custom" omitted).
nonisolated enum MissionPreset: CaseIterable, Sendable {
    case standard4Players
    case standard5Players
    case advanced4Players
    case advanced5Players
    case loneWolf
    case training

    var settings: MissionSettings {
        switch self {
        case .standard4Players:
            MissionSettings(missionLength: 10, threatLevel: 7, incomingData: 2, dataTransfer: 3, communicationsDown: 45)
        case .standard5Players:
            MissionSettings(missionLength: 10, threatLevel: 8, incomingData: 2, dataTransfer: 3, communicationsDown: 45)
        case .advanced4Players:
            MissionSettings(missionLength: 14, threatLevel: 10, incomingData: 2, dataTransfer: 6, communicationsDown: 50)
        case .advanced5Players:
            MissionSettings(missionLength: 14, threatLevel: 12, incomingData: 2, dataTransfer: 6, communicationsDown: 50)
        case .loneWolf:
            MissionSettings(missionLength: 10, threatLevel: 7, incomingData: 0, dataTransfer: 0, communicationsDown: 0)
        case .training:
            MissionSettings(missionLength: 7, threatLevel: 3, incomingData: 2, dataTransfer: 2, communicationsDown: 0)
        }
    }
}

extension Comparable {
    nonisolated fileprivate func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
