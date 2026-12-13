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
            "Your retrainings are those you accepted here that have run \(rules.retrainingMinimumDays / 7) weeks or more, the slow and the stalled among them. Once an age band has \(rules.bandMinimum), its middle pace sets the weeks the Retraining tab gives for players of that age; until then the estimate from earlier versions of the game stands.",
            "Learnt by playing lists every run of rises of \(rules.spellMinimumPoints) points or more in any player's rating at any position. These are the fast cases only, mostly players who were playing the position, so they set no estimate (this tool's reading).",
        ]
    }

    /// How one of the owner's retrainings stands.
    public static func retrainingRunStatus(_ run: RetrainingRun) -> String {
        run.isUnderWay ? "Under way" : "Ended \(shortDay(run.end))"
    }

    /// Under a spell that overlapped one of the owner's retrainings.
    public static let spellWasRetraining = "One of your retrainings"

    /// When no retraining has run long enough to count.
    public static func noRetrainingRuns(_ rules: RetrainingRecordRules) -> String {
        "None of your retrainings has run \(rules.retrainingMinimumDays / 7) weeks yet."
    }

    public static let noRetrainingSpells = "No run of rises in the kept imports is long enough to list."
}
