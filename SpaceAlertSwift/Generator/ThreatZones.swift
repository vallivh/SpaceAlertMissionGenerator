//
//  ThreatZones.swift
//  SpaceAlert
//

nonisolated enum Zone: Hashable, Sendable {
    case `internal`
    case white
    case red
    case blue
}

/// A threat announced at T+`turn`.
nonisolated struct Threat: Hashable, Sendable {
    /// 1...8.
    let turn: Int
    let isSerious: Bool
    let zone: Zone
}

nonisolated enum ThreatZones {

    /// Order of one block before shuffling. The original inserts 0...3 at the front, which
    /// gives blue, red, white, internal. Short missions have no internal threats.
    static func unshuffledBlock(isShort: Bool) -> [Zone] {
        isShort ? [.blue, .red, .white] : [.blue, .red, .white, .internal]
    }

    /// Two shuffled blocks, joined by `joined(_:_:)`.
    ///
    /// `roll(n)` must return a number in `0..<n`. Like the original, the block shuffled
    /// second ends up in front.
    static func zoneOrder(isShort: Bool, roll: (Int) -> Int) -> [Zone] {
        let back = shuffled(unshuffledBlock(isShort: isShort), roll: roll)
        let front = shuffled(unshuffledBlock(isShort: isShort), roll: roll)
        return joined(front, back)
    }

    static func zoneOrder(isShort: Bool, using generator: inout some RandomNumberGenerator) -> [Zone] {
        zoneOrder(isShort: isShort) { Int.random(in: 0..<$0, using: &generator) }
    }

    /// Fisher-Yates from the back, as in the original.
    static func shuffled(_ block: [Zone], roll: (Int) -> Int) -> [Zone] {
        var block = block
        var j = block.count
        while j > 1 {
            let k = roll(j)
            j -= 1
            block.swapAt(j, k)
        }
        return block
    }

    /// Joins the blocks. If entries 4 and 5 are equal, entry 5 is swapped with entry 6.
    ///
    /// The check is meant for the boundary of two blocks of four. Short missions have blocks
    /// of three but get the same check, so it misses their boundary.
    static func joined(_ front: [Zone], _ back: [Zone]) -> [Zone] {
        var order = front + back
        if order[3] == order[4] {
            order.swapAt(4, 5)
        }
        return order
    }

    /// Gives every occupied slot the next zone from `order`, starting at T+1.
    ///
    /// Exception: a serious threat on T+1 always goes to the white zone. It then takes the first
    /// white entry from the second entry on, and the first entry stays.
    static func assign(points: [Int], order: [Zone]) -> [Threat] {
        var order = order
        var threats: [Threat] = []
        for (index, value) in points.enumerated() where value > 0 {
            let isSerious = value == 2
            let zone: Zone
            if index == 0, isSerious, order[0] != .white,
               let white = order.indices.dropFirst().first(where: { order[$0] == .white }) {
                zone = .white
                order.remove(at: white)
            } else {
                zone = order.removeFirst()
            }
            threats.append(Threat(turn: index + 1, isSerious: isSerious, zone: zone))
        }
        return threats
    }
}
