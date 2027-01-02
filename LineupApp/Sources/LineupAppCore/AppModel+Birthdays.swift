import Foundation
import LineupEngine

/// The days each player was seen at each age (`LoansState.ages`), which the loans advice reads his birthday from:
/// FMRTE gives none, and a youth squad is worth more to a player of 17 only until he turns 18 (the owner's choice of
/// 1 January 2027).
extension AppModel {
    /// Records the age of every player of the squad as the book now holds him, on `day`, and saves the loans file when
    /// anything is new. Called by an import after the book is saved. Does not plan: the import plans after.
    func recordAges(after squad: Squad, on day: Day) {
        var ages = loans.ages
        var changed = false
        for player in self.squad.book.current[squad] ?? [] where ages[player.id, default: AgeSightings()].see(age: player.age, on: day) {
            changed = true
        }
        guard changed else { return }
        loans.ages = ages
        save(.loans)
    }

    /// Reads the kept imports for the ages of the days before they were recorded, off the main actor and once ever:
    /// the loans file then says they have been read. What is found is merged into the ages as they stand now, so an
    /// import while reading loses nothing; with something new the plan is made again, since Player Removal's loans
    /// advice reads the ages.
    public func fillAges() async {
        guard !agesFilling, !loans.agesReadFromImports else { return }
        agesFilling = true
        defer { agesFilling = false }
        let archive = snapshotArchive
        let names = archive.fileNames()
        let found: [PlayerID: AgeSightings] = names.isEmpty ? [:]
            : await Task.detached { AgeSightings.read(from: archive.read(names).snapshots) }.value
        var state = loans
        var changed = false
        for id in found.keys.sorted(by: { $0.key < $1.key }) {
            guard let seen = found[id] else { continue }
            if state.ages[id, default: AgeSightings()].merge(seen) { changed = true }
        }
        state.agesReadFromImports = true
        loans = state
        save(.loans)
        if changed { replan() }
    }
}
