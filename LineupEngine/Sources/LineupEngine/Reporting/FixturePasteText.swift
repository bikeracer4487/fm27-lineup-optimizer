/// The words of the review a pasted season is shown in before anything is changed.
public enum FixturePasteText {
    /// "Season 2033/34, from the game".
    public static func heading(seasonStart: Day) -> String {
        let year = Int(seasonStart.iso.prefix(4))!
        let next = String((year + 1) % 100)
        return "Season \(year)/\(next.count == 1 ? "0" : "")\(next), from the game"
    }

    public static func added(_ count: Int) -> String { "\(count) added" }
    public static func moved(_ count: Int) -> String { "\(count) moved" }
    public static func changed(_ count: Int) -> String { "\(count) changed" }
    public static func removed(_ count: Int) -> String { "\(count) removed" }

    /// "2 added, 1 removed. Nothing is changed until you press Apply."
    public static func summary(_ counts: [String]) -> String {
        counts.joined(separator: ", ") + ". Nothing is changed until you press Apply."
    }

    /// "Tue 6 Sep: Benfica (away), Champions League"; the venue and the competition are left out where not known.
    public static func match(on day: Day, _ opponent: String, venue: String?, competition: String?) -> String {
        "\(AdvisorText.shortDay(day)): \(who(opponent, venue, competition))"
    }

    /// "Man Utd (away), League: Sat 3 Sep to Sun 4 Sep"; `becomes` is its new venue and competition where they change too.
    public static func move(_ opponent: String, venue: String?, competition: String?, from: Day, to: Day,
                            becomes: (venue: String?, competition: String?)? = nil) -> String {
        "\(who(opponent, venue, competition)): \(AdvisorText.shortDay(from)) to \(AdvisorText.shortDay(to))"
            + (becomes.map { ", becomes \(who(opponent, $0.venue, $0.competition))" } ?? "")
    }

    /// "Sat 24 Sep: Liverpool (home), Friendly, becomes Liverpool (away), Friendly".
    public static func change(on day: Day, _ opponent: String, from: (venue: String?, competition: String?),
                              to: (venue: String?, competition: String?)) -> String {
        match(on: day, opponent, venue: from.venue, competition: from.competition)
            + ", becomes \(who(opponent, to.venue, to.competition))"
    }

    public static func confirmedDiffers(on day: Day, _ opponent: String) -> String {
        "\(opponent) on \(AdvisorText.shortDay(day)) has a confirmed lineup, so it stays as it is, though the game's list "
            + "differs. To change it, unlock it in Match Selection first."
    }

    public static func unknownCompetition(_ name: String) -> String {
        "\"\(name)\" is not a competition the app knows. A new match in it is saved with its competition not set."
    }

    public static func leftOut(_ opponent: String, on day: Day, keptBy other: String) -> String {
        "\(opponent) cannot be put on \(AdvisorText.shortDay(day)): \(other) keeps that day in the app, and a club plays one "
            + "match a day."
    }

    public static func allBefore(today: Day) -> String {
        "Every match in this list is before today in the game (\(AdvisorText.fullDay(today))), so there is nothing to compare."
    }

    public static let nothingToChange = "The app's fixtures already match the game's."

    private static func who(_ opponent: String, _ venue: String?, _ competition: String?) -> String {
        opponent + (venue.map { " (\($0))" } ?? "") + (competition.map { ", \($0)" } ?? "")
    }
}
