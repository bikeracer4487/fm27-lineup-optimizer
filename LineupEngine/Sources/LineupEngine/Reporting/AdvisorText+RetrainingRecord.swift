import Foundation

/// The words of the retraining record. Every figure comes from the report; nothing is worked out here but plurals.
extension AdvisorText {
    /// An age band's name: "20 or under", "21 to 24", "30 or over". `previous` is the age the band before it ends at;
    /// nil for the first band.
    public static func name(_ band: AgeBand, after previous: Int?) -> String {
        switch (previous, band.upToAge) {
        case (nil, let upTo?): "\(upTo) or under"
        case (let previous?, let upTo?): previous + 1 == upTo ? "\(upTo)" : "\(previous + 1) to \(upTo)"
        case (let previous?, nil): "\(previous + 1) or over"
        case (nil, nil): "every age"
        }
    }

    /// The passage at the top of the Record tab.
    public static func retrainingRecordIntro(_ rules: RetrainingRecordRules) -> [String] {
        [
            "How long learning a position has taken in your save, read from the imports the app has kept.",
            "Your retrainings are those you accepted here that have run \(rules.retrainingMinimumDays / 7) weeks or more, the slow and the stalled among them. Once an age band has \(rules.bandMinimum), its middle pace to solid sets the weeks the Retraining tab gives for players of that age; until then the estimate from earlier versions of the game stands.",
            "Learnt by playing lists every run of rises of \(rules.spellMinimumPoints) points or more in any player's rating at any position. These are the fast cases only, mostly players who were playing the position, so they set no estimate (this tool's reading).",
        ]
    }

    /// "3 Mar 2031": a day with its year, since the record runs over seasons.
    public static func recordDay(_ day: Day) -> String {
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let parts = day.iso.split(separator: "-").compactMap { Int($0) }
        return "\(parts[2]) \(months[parts[1] - 1]) \(parts[0])"
    }

    /// A position's name opening a line: "Left back".
    private static func titled(_ position: Position) -> String {
        let plain = PositionText.plain(position)
        return plain.prefix(1).uppercased() + plain.dropFirst()
    }

    /// Under one of the owner's retrainings: where, and from when to when.
    public static func retrainingRunNote(_ run: RetrainingRun) -> String {
        run.isUnderWay ? "\(titled(run.position)), under way since \(recordDay(run.start))"
            : "\(titled(run.position)), \(recordDay(run.start)) to \(recordDay(run.end))"
    }

    /// Under a spell: where, from when to when, and whether one of the owner's retrainings overlapped it.
    public static func retrainingSpellNote(_ spell: RetrainingSpell) -> String {
        "\(titled(spell.position)), \(recordDay(spell.start)) to \(recordDay(spell.end))"
            + (spell.wasRetraining ? ", one of your retrainings" : "")
    }

    /// Under an age band of the owner's retrainings: whether it sets the weeks the Retraining tab gives.
    public static func bandStanding(_ band: BandPace, rules: RetrainingRecordRules) -> String {
        let stands = "the estimate from earlier versions of the game stands"
        if band.count == 0 { return "None yet: \(stands)" }
        if band.count < rules.bandMinimum { return "\(band.count) of the \(rules.bandMinimum) needed: \(stands)" }
        return band.pointsPerWeek > 0 ? "Sets the weeks for players of this age"
            : "Half or more of them gained nothing, so no weeks are given for players of this age"
    }

    /// The notice naming the kept imports that could not be read, which the record leaves out.
    public static func retrainingRecordUnreadable(_ names: [String]) -> String {
        let one = names.count == 1
        return "\(names.count) kept \(one ? "import" : "imports") could not be read and \(one ? "is" : "are") left out of the "
            + "retraining record: \(names.joined(separator: ", "))."
    }

    /// With no club known, nobody on loan here can be told from the club's own.
    public static let retrainingRecordClubNotKnown =
        "Your club is not known yet: import a squad, or name the club in Settings, to tell your own players from those on loan here."

    /// When no retraining has run long enough to count.
    public static func noRetrainingRuns(_ rules: RetrainingRecordRules) -> String {
        "None of your retrainings has run \(rules.retrainingMinimumDays / 7) weeks yet."
    }

    public static let noRetrainingSpells = "No run of rises in the kept imports is long enough to list."
}
