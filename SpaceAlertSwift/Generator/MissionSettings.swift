//
//  MissionSettings.swift
//  SpaceAlert
//

/// The five inputs of the mission generator.
///
/// Out-of-range values are clamped.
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
    /// `threatLevel` itself stays unchanged.
    var effectiveThreatLevel: Int {
        isShort ? min(threatLevel, Self.maximumShortMissionThreatLevel) : threatLevel
    }

    /// The same mission without incoming data, data transfers and communications outages.
    /// Solo players ignore these announcements (basic rulebook, "Solo Space Alert").
    var withoutCrewAnnouncements: MissionSettings {
        MissionSettings(missionLength: missionLength, threatLevel: threatLevel,
                        incomingData: 0, dataTransfer: 0, communicationsDown: 0)
    }
}

/// Preset mission types. The case order is the display order.
/// The raw value is the key for storing the selection.
nonisolated enum MissionType: String, CaseIterable, Sendable {
    case training
    case simulation
    case standard
    case easyDoubleAction
    case standardDoubleAction

    /// Double Action missions need the expansion "The New Frontier".
    var isDoubleAction: Bool {
        switch self {
        case .training, .simulation, .standard: false
        case .easyDoubleAction, .standardDoubleAction: true
        }
    }

    /// The five settings for this mission type and crew size.
    ///
    /// With fewer than 5 players, unconfirmed reports are ignored, so the threat level drops by
    /// the unconfirmed points of the official missions. A solo player also ignores incoming data,
    /// data transfers and communications outages.
    func settings(for players: PlayerCount) -> MissionSettings {
        let full: MissionSettings
        let unconfirmedPoints: Int
        switch self {
        case .training:
            full = MissionSettings(missionLength: 7, threatLevel: 3, incomingData: 2, dataTransfer: 2, communicationsDown: 0)
            unconfirmedPoints = 0
        case .simulation:
            full = MissionSettings(missionLength: 10, threatLevel: 6, incomingData: 2, dataTransfer: 4, communicationsDown: 40)
            unconfirmedPoints = 1
        case .standard:
            full = MissionSettings(missionLength: 10, threatLevel: 8, incomingData: 2, dataTransfer: 3, communicationsDown: 50)
            unconfirmedPoints = 1
        case .easyDoubleAction:
            full = MissionSettings(missionLength: 13, threatLevel: 10, incomingData: 2, dataTransfer: 6, communicationsDown: 65)
            unconfirmedPoints = 2
        case .standardDoubleAction:
            full = MissionSettings(missionLength: 14, threatLevel: 12, incomingData: 2, dataTransfer: 6, communicationsDown: 70)
            unconfirmedPoints = 2
        }
        guard players != .five else { return full }
        let confirmedOnly = MissionSettings(
            missionLength: full.missionLength,
            threatLevel: full.threatLevel - unconfirmedPoints,
            incomingData: full.incomingData,
            dataTransfer: full.dataTransfer,
            communicationsDown: full.communicationsDown
        )
        return players == .one ? confirmedOnly.withoutCrewAnnouncements : confirmedOnly
    }
}

/// Crew size. The case order is the display order.
/// The raw value is the key for storing the selection.
nonisolated enum PlayerCount: String, CaseIterable, Sendable {
    case five
    case twoToFour
    case one

    /// Solo players ignore incoming data, data transfers and communications outages.
    var hasCrewAnnouncements: Bool {
        self != .one
    }
}

extension Comparable {
    nonisolated fileprivate func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
