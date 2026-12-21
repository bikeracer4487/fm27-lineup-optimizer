import LineupEngine

/// What a pasted season would do, in words, for the owner to apply or cancel.
public struct FixtureReview: Equatable, Sendable {
    /// One kind of change: its title with the count ("2 added") and a line for each match.
    public struct Group: Equatable, Identifiable, Sendable {
        public let title: String
        public let lines: [String]
        public var id: String { title }
    }

    public let heading: String
    /// Every group's count in one line, so removals are in sight above a long list; nil when nothing would change.
    public let summary: String?
    /// Added, moved, changed and removed, in that order; a kind with none is left out.
    public let groups: [Group]
    /// Confirmed matches the game's list differs on, matches whose day is taken, competitions the app does not know, or that nothing changes.
    public let notes: [String]
    public let canApply: Bool

    public static let applyTitle = "Apply"
    public static let cancelTitle = "Cancel"
    public static let pasteTitle = "Paste fixtures"
    public static let pasteHelp = "Press Copy as CSV on the game's Fixture Schedule, then paste the season here. "
        + "You see what would change before anything does."

    init(_ changes: FixtureChanges, of sheet: FixtureSheet, today: Day) {
        heading = FixturePasteText.heading(seasonStart: sheet.seasonStart)
        let moved = changes.updated.filter { $0.before.date != $0.after.date }
        let changed = changes.updated.filter { $0.before.date == $0.after.date }
        groups = [
            Group(title: FixturePasteText.added(changes.added.count), lines: changes.added.map(Self.line)),
            Group(title: FixturePasteText.moved(moved.count), lines: moved.map {
                let alsoChanges = $0.before.venue != $0.after.venue || $0.before.competition != $0.after.competition
                return FixturePasteText.move(
                    $0.after.opponent, venue: Self.venue($0.before), competition: Self.competition($0.before),
                    from: $0.before.date, to: $0.after.date,
                    becomes: alsoChanges ? (Self.pasted($0.after.venue), Self.competition($0.after)) : nil)
            }),
            Group(title: FixturePasteText.changed(changed.count), lines: changed.map {
                FixturePasteText.change(on: $0.after.date, $0.after.opponent,
                                        from: (Self.venue($0.before), Self.competition($0.before)),
                                        to: (Self.pasted($0.after.venue), Self.competition($0.after)))
            }),
            Group(title: FixturePasteText.removed(changes.removed.count), lines: changes.removed.map {
                FixturePasteText.match(on: $0.date, $0.opponent, venue: Self.venue($0), competition: Self.competition($0))
            }),
        ].filter { !$0.lines.isEmpty }
        summary = groups.isEmpty ? nil : FixturePasteText.summary(groups.map(\.title))
        notes = changes.confirmedDiffers.map { FixturePasteText.confirmedDiffers(on: $0.date, $0.opponent) }
            + changes.leftOut.map { FixturePasteText.leftOut($0.row.opponent, on: $0.row.date, keptBy: $0.keptBy.opponent) }
            + changes.unknownCompetitions.map(FixturePasteText.unknownCompetition)
            + (changes.isEmpty && changes.confirmedDiffers.isEmpty && changes.leftOut.isEmpty
                ? [sheet.rows.contains { $0.date >= today } ? FixturePasteText.nothingToChange : FixturePasteText.allBefore(today: today)]
                : [])
        canApply = !changes.isEmpty
    }

    /// A new match, with the competition in the game's words where the app does not know it.
    private static func line(_ addition: FixtureChanges.Addition) -> String {
        FixturePasteText.match(on: addition.row.date, addition.row.opponent, venue: pasted(addition.row.venue),
                               competition: addition.competition.map { AdvisorText.name($0) } ?? addition.row.competitionName)
    }

    /// The venue the game gives: none is a neutral ground. On a saved fixture none may only mean nobody has said.
    private static func pasted(_ venue: Venue?) -> String { venue.map { AdvisorText.name($0).lowercased() } ?? "neutral" }

    private static func venue(_ fixture: StoredFixture) -> String? { fixture.venue.map { AdvisorText.name($0).lowercased() } }

    private static func competition(_ fixture: StoredFixture) -> String? { fixture.competition.map { AdvisorText.name($0) } }
}
