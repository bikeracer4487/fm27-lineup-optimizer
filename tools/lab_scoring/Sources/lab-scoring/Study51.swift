import Foundation
import LineupEngine

// Study 51 (real forwards in the forward slots): at each forward slot the lab left the slot's own man half the time
// and otherwise gave him the attributes of another squad member rated 15 or more at striker or an attacking midfield
// position, keeping his own position ratings and feet. This rates every such man at every forward slot of his match
// with the app's standard profile and writes, for each configuration, the change in rating summed over the striker
// slots and over the other forward slots, for `fit51.py` to fit the results on with one slope for each kind of slot:
//
//   rows.csv   match, strikers in the tactic, xPts, xGF, GF, GA, the summed change in rating at striker slots, at wide
//              attacking midfield slots and at the attacking midfield centre slot, and the same changes measured in
//              attribute points (the change over what one level on every attribute is worth to the slot's own man).
//
// The files are Study 38's format (`Squads`), so the lab's squads.json and configs.jsonl are read as they are.

@MainActor func runStudy51(lab: String, out: String) throws {
    let squads = try JSONDecoder().decode(Squads.self, from: Data(contentsOf: URL(fileURLWithPath: lab + "/squads.json")))
    let engine = RatingEngine(profile: standard, parameters: parameters, configuration: .fm27)
    enum Kind { case striker, wide, centre }
    struct Prepared {
        var kinds: [Int: Kind] = [:]
        /// The rating at a forward slot of the slot's own man with each squad member's attributes.
        var ratings: [Int: [Int: Double]] = [:]
        /// What one level on every attribute is worth to the slot's own man there, in rating points.
        var perLevel: [Int: Double] = [:]
        var strikers = 0
    }
    var prepared: [Int: Prepared] = [:]
    for match in squads.matches {
        var p = Prepared()
        for slot in match.slots where slot.group == "ST" || slot.group == "AM" {
            let ip = labPosition[slot.in_possession.position]!, oop = labPosition[slot.out_of_possession.position]!
            let assignment = SlotAssignment(
                slot: SlotID.allCases.first { $0.position == ip }!, ipPosition: ip,
                ipRole: try role(slot.in_possession.role, .inPossession, ip),
                oopSlot: SlotID.allCases.first { $0.position == oop }!, oopPosition: oop,
                oopRole: try role(slot.out_of_possession.role, .outOfPossession, oop))
            p.kinds[slot.place] = slot.group == "ST" ? .striker : (ip == .attackingMidCentral ? .centre : .wide)
            if slot.group == "ST" { p.strikers += 1 }
            guard let own = match.players.first(where: { $0.starts && $0.slot == slot.place }) else {
                fatalError("match \(match.match) has no starter at slot \(slot.place)")
            }
            let ownPlayer = player(own), ownLowered = player(own, lowered: 1)
            var table: [Int: Double] = [:]
            for donor in match.players {
                // The donor's attributes with the own man's position ratings and feet, as the lab built him.
                var composite = player(donor)
                composite.familiarity = ownPlayer.familiarity
                composite.attributes[.leftFoot] = ownPlayer.attributes[.leftFoot]
                composite.attributes[.rightFoot] = ownPlayer.attributes[.rightFoot]
                table[donor.number] = try engine.rating(for: composite, in: assignment).value
            }
            p.ratings[slot.place] = table
            p.perLevel[slot.place] = try engine.rating(for: ownPlayer, in: assignment).value
                - engine.rating(for: ownLowered, in: assignment).value
        }
        prepared[match.match] = p
    }

    struct Config: Decodable {
        let match: Int; let attributes_of: [Int]; let ratings_and_feet_of: [Int]
        let xPts: Double; let xGF: Double; let GF: Int; let GA: Int
    }
    try FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
    var lines = ["match,strikers,xPts,xGF,GF,GA,dST,dWide,dCentre,aST,aWide,aCentre"]
    let decoder = JSONDecoder()
    let text = try String(contentsOf: URL(fileURLWithPath: lab + "/configs.jsonl"), encoding: .utf8)
    for line in text.split(separator: "\n") {
        let c = try decoder.decode(Config.self, from: Data(line.utf8))
        guard let p = prepared[c.match] else { fatalError("no match \(c.match)") }
        var d: [Double] = [0, 0, 0], a: [Double] = [0, 0, 0]
        for (place, kind) in p.kinds {
            let own = c.ratings_and_feet_of[place], donor = c.attributes_of[place]
            guard own != donor else { continue }
            let change = p.ratings[place]![donor]! - p.ratings[place]![own]!
            let index = kind == .striker ? 0 : (kind == .wide ? 1 : 2)
            d[index] += change
            a[index] += change / p.perLevel[place]!
        }
        lines.append("\(c.match),\(p.strikers),\(c.xPts),\(c.xGF),\(c.GF),\(c.GA),\(d[0]),\(d[1]),\(d[2]),\(a[0]),\(a[1]),\(a[2])")
    }
    try lines.joined(separator: "\n").write(toFile: out + "/rows.csv", atomically: true, encoding: .utf8)
    print("wrote \(out)/rows.csv: \(lines.count - 1) configurations; role fallbacks: \(fallbacks.sorted())")
}
