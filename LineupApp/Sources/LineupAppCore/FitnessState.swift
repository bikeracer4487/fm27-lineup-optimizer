import LineupEngine

/// What the app keeps for measuring each player's jadedness trend: a fitness reading of every player at each import of
/// his squad, and the day the owner said to measure from. Kept in a file of its own; the rates are worked out from it
/// each time the plan or the advice is (`AppModel.fitnessTrends`) and never saved.
public struct FitnessState: Equatable, Codable, Sendable {
    /// Each player's readings in day order, one a day.
    public var readings: [PlayerID: [FitnessReading]]
    /// The day the owner said to measure from; nil until he does.
    public var measureFrom: Day?

    public init() {
        readings = [:]; measureFrom = nil
    }

    /// Takes a reading of each player on `day`, which replaces one of the same day and keeps its fixtures; then thins,
    /// for every player, the readings more than `keptDays` before `day`: of those, only readings that hold an ability,
    /// are within `abilityKeptDays` and are the earliest of their calendar month stay. Readings within `keptDays` are
    /// all kept, and players left with none are dropped. A player recorded loses his readings dated after `day` first:
    /// the date was moved back, and they are from a timeline the game no longer has. Other players' readings are
    /// untouched.
    /// Fills the loan of every reading saved before loans were recorded from `snapshots` of its day: the club he was
    /// on loan to in the day's last kept import that holds him (by order), or none. A reading with no import of its day
    /// holding him stays as it is. Returns whether anything changed (16 December 2026).
    mutating func fillLoans(from snapshots: [SquadSnapshot]) -> Bool {
        struct Key: Hashable { let player: PlayerID; let day: Day }
        var loans: [Key: (order: Int, loanedTo: String?)] = [:]
        for snapshot in snapshots {
            for player in snapshot.players {
                let key = Key(player: player.id, day: snapshot.day)
                if let held = loans[key], held.order >= snapshot.order { continue }
                loans[key] = (snapshot.order, player.loanedTo)
            }
        }
        var changed = false
        for (id, list) in readings {
            var filled = list
            for index in filled.indices where !filled[index].loanKnown {
                guard let found = loans[Key(player: id, day: filled[index].day)] else { continue }
                filled[index].loanedTo = found.loanedTo
                filled[index].loanKnown = true
                changed = true
            }
            readings[id] = filled
        }
        return changed
    }

    mutating func record(_ players: [Player], on day: Day, including fixtures: [FixtureID], keptDays: Int,
                         abilityKeptDays: Int) {
        for player in players {
            let reading = FitnessReading(day: day, player: player, includes: fixtures)
            var list = readings[player.id, default: []].filter { $0.day <= day }
            if let index = list.firstIndex(where: { $0.day == day }) {
                list[index] = reading.replacing(list[index])
            } else {
                list.append(reading)
                list.sort { $0.day < $1.day }
            }
            readings[player.id] = list
        }
        let windowStart = day.adding(days: -keptDays)
        let longest = day.adding(days: -abilityKeptDays)
        for player in Array(readings.keys) {
            var monthsKept: Set<String> = []
            // In day order, so the first reading of a month met is its earliest.
            let kept = (readings[player] ?? []).filter { reading in
                if reading.day >= windowStart { return true }
                guard reading.currentAbility != nil, reading.day >= longest else { return false }
                return monthsKept.insert(String(reading.day.iso.prefix(7))).inserted
            }
            readings[player] = kept.isEmpty ? nil : kept
        }
    }
}
