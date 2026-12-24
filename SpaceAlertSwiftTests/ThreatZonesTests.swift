//
//  ThreatZonesTests.swift
//  SpaceAlertSwiftTests
//

import Testing
@testable import SpaceAlertSwift

struct ThreatZonesTests {

    /// Parses the spec notation, e.g. "I W R B".
    private func zones(_ text: String) -> [Zone] {
        text.split(separator: " ").map { letter in
            switch letter {
            case "I": .internal
            case "W": .white
            case "R": .red
            default: .blue
            }
        }
    }

    // MARK: Zone list table from docs/missionsgenerator.md

    @Test func equalZonesAtBlockBoundaryAreSwapped() {
        #expect(ThreatZones.joined(zones("I W R B"), zones("B I W R")) == zones("I W R B I B W R"))
    }

    @Test func differentZonesAtBlockBoundaryStay() {
        #expect(ThreatZones.joined(zones("I W R B"), zones("W I R B")) == zones("I W R B W I R B"))
    }

    @Test func shortMissionCheckMissesItsBlockBoundary() {
        #expect(ThreatZones.joined(zones("W R B"), zones("B W R")) == zones("W R B B W R"))
    }

    @Test func seriousThreatOnT1GoesToWhite() {
        let threats = ThreatZones.assign(points: [2, 1, 1, 1, 1, 1, 1, 1], order: zones("B W I R I W R B"))
        #expect(threats.map(\.zone) == zones("W B I R I W R B"))
    }

    @Test func normalThreatOnT1TakesFirstZone() {
        let threats = ThreatZones.assign(points: [1, 1, 1, 1, 1, 1, 1, 1], order: zones("B W I R I W R B"))
        #expect(threats.map(\.zone) == zones("B W I R I W R B"))
    }

    // MARK: Building and assigning

    @Test func shuffleRollsLikeTheOriginal() {
        var ranges: [Int] = []
        let order = ThreatZones.zoneOrder(isShort: false) { upperBound in
            ranges.append(upperBound)
            return 0
        }
        // B R W I with rolls 0: swap 3/0, 2/0, 1/0 gives R W I B.
        #expect(order == zones("R W I B R W I B"))
        #expect(ranges == [4, 3, 2, 4, 3, 2])
    }

    @Test func shortMissionShufflesBlocksOfThree() {
        var ranges: [Int] = []
        let order = ThreatZones.zoneOrder(isShort: true) { upperBound in
            ranges.append(upperBound)
            return upperBound - 1
        }
        // Rolls j - 1 swap every entry with itself.
        #expect(order == zones("B R W B R W"))
        #expect(ranges == [3, 2, 3, 2])
    }

    @Test func emptySlotsGetNoZone() {
        let threats = ThreatZones.assign(points: [0, 1, 0, 2, 0, 0, 1, 0], order: zones("R W I B R W I B"))
        #expect(threats == [
            Threat(turn: 2, isSerious: false, zone: .red),
            Threat(turn: 4, isSerious: true, zone: .white),
            Threat(turn: 7, isSerious: false, zone: .internal),
        ])
    }

    @Test func seriousThreatOnT1AlreadyWhiteTakesFirstEntry() {
        let threats = ThreatZones.assign(points: [2, 1, 0, 0, 0, 0, 0, 0], order: zones("W B I R I W R B"))
        #expect(threats.map(\.zone) == zones("W B"))
    }

    // MARK: Properties over many seeds

    private static let cases: [MissionSettings] = MissionPreset.allCases.map(\.settings) + [
        MissionSettings(missionLength: 7, threatLevel: 16, incomingData: 5, dataTransfer: 10, communicationsDown: 100),
        MissionSettings(missionLength: 14, threatLevel: 16, incomingData: 0, dataTransfer: 0, communicationsDown: 0),
    ]

    @Test(arguments: cases)
    func propertiesHoldForManySeeds(_ settings: MissionSettings) {
        for seed in 0..<500 as Range<UInt64> {
            var generator = SeededGenerator(seed: seed)
            let points = ThreatPoints.distribute(settings: settings, using: &generator)
            let order = ThreatZones.zoneOrder(isShort: settings.isShort, using: &generator)
            let threats = ThreatZones.assign(points: points, order: order)

            #expect(threats.count == points.filter { $0 > 0 }.count)
            let internalCount = threats.filter { $0.zone == .internal }.count
            #expect(internalCount <= (settings.isShort ? 0 : 2))
            if let first = threats.first, first.turn == 1, first.isSerious {
                #expect(first.zone == .white)
            }
        }
    }
}
