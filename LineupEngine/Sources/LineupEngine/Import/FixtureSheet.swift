import Foundation

/// Why a season's fixtures could not be read. Row numbers count the heading as row 1.
public enum FixtureSheetError: Error, Equatable, Sendable {
    case empty
    /// The text does not start with the sheet's heading, as FMRTE's rows or anything else on the clipboard would not.
    case wrongHeading
    case badDate(row: Int, text: String)
    case badVenue(row: Int, text: String)
    case blank(row: Int, column: String)
    case twoSeasons
    case twoMatches(on: Day)
}

/// One season's fixtures as the game shows them: the CSV that the Fixture Copy plugin puts on the clipboard, with the
/// columns Date, Opposition, Venue and Competition. It is handed as text: the engine reads no clipboard.
public struct FixtureSheet: Equatable, Sendable {
    public struct Row: Equatable, Sendable {
        public let date: Day
        public let opponent: String
        /// Nil at a neutral ground.
        public let venue: Venue?
        /// The competition in the game's words, with its round: "Carabao Cup Quarter Final".
        public let competitionName: String

        public init(date: Day, opponent: String, venue: Venue?, competitionName: String) {
            self.date = date; self.opponent = opponent; self.venue = venue; self.competitionName = competitionName
        }
    }

    /// In date order.
    public let rows: [Row]
    /// 1 June of the season the rows are in.
    public let seasonStart: Day
    /// The next 1 June, which is not in the season.
    public let seasonEnd: Day

    public init(rows: [Row], seasonStart: Day, seasonEnd: Day) {
        self.rows = rows; self.seasonStart = seasonStart; self.seasonEnd = seasonEnd
    }

    static let columns = ["Date", "Opposition", "Venue", "Competition"]

    public static func read(_ text: String) throws -> FixtureSheet {
        var records = CSVText.records(text).map { $0.map { $0.trimmingCharacters(in: .whitespaces) } }
        guard !records.isEmpty else { throw FixtureSheetError.empty }
        guard records.removeFirst() == columns else { throw FixtureSheetError.wrongHeading }

        var rows: [Row] = []
        for (offset, fields) in records.enumerated() where !fields.allSatisfy(\.isEmpty) {
            let number = offset + 2
            func field(_ index: Int) throws -> String {
                guard index < fields.count, !fields[index].isEmpty else {
                    throw FixtureSheetError.blank(row: number, column: columns[index])
                }
                return fields[index]
            }
            let dateText = try field(0)
            guard let date = day(dateText) else { throw FixtureSheetError.badDate(row: number, text: dateText) }
            let opponent = try field(1)
            let venueText = try field(2)
            let venue: Venue?
            switch venueText {
            case "Home": venue = .home
            case "Away": venue = .away
            case "Neutral": venue = nil
            default: throw FixtureSheetError.badVenue(row: number, text: venueText)
            }
            rows.append(Row(date: date, opponent: opponent, venue: venue, competitionName: try field(3)))
        }
        rows.sort { $0.date < $1.date }
        guard let first = rows.first, let last = rows.last else { throw FixtureSheetError.empty }
        for (one, next) in zip(rows, rows.dropFirst()) where one.date == next.date {
            throw FixtureSheetError.twoMatches(on: one.date)
        }
        let (start, end) = season(of: first.date)
        guard last.date < end else { throw FixtureSheetError.twoSeasons }
        return FixtureSheet(rows: rows, seasonStart: start, seasonEnd: end)
    }

    /// The competition the game's words name; nil for one the tool does not know. `league` is the club's league as the
    /// owner's settings name it. A cup or a European competition is known by how its name starts, whatever the round.
    public static func competition(named name: String, league: String?) -> Competition? {
        if let league, PlayerID.normalise(name) == PlayerID.normalise(league) { return .league }
        let starts: [(String, Competition)] = [
            ("UEFA Champions League", .championsLeague), ("UEFA Europa League", .europaLeague),
            ("UEFA Conference League", .conferenceLeague), ("English FA Cup", .faCup), ("Carabao Cup", .carabaoCup),
            ("English Community Shield", .cup), ("Friendly", .friendly),
        ]
        return starts.first { name.hasPrefix($0.0) }?.1
    }

    /// A date as the game shows it, "Sat 20 Aug 2033"; nil when it does not read or does not exist.
    private static func day(_ text: String) -> Day? {
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let parts = text.split(separator: " ")
        guard parts.count == 4, let day = Int(parts[1]), let year = Int(parts[3]),
              let month = months.firstIndex(of: String(parts[2])) else { return nil }
        return Day(year: year, month: month + 1, day: day)
    }

    private static func season(of day: Day) -> (start: Day, end: Day) {
        let year = Int(day.iso.prefix(4))!
        let june = Day(year: year, month: 6, day: 1)!
        return day < june ? (Day(year: year - 1, month: 6, day: 1)!, june) : (june, Day(year: year + 1, month: 6, day: 1)!)
    }
}
