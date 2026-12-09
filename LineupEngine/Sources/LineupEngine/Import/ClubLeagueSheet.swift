import Foundation

/// Why the owner's sheet of club leagues could not be read. Row numbers count the header as row 1.
public enum ClubLeagueSheetError: Error, Equatable, Sendable {
    case missingColumn(String)
    case badSeason(row: Int, text: String)
    case unknownLeague(row: Int, name: String)
    case empty
    /// The app could not open the file chosen, named by its file name.
    case couldNotOpen(String)
    /// The file chosen, named by its file name, is not text in UTF-8.
    case notText(String)
}

/// The owner's sheet of which league each club played in each season (a CSV with the columns season, club and league;
/// others are ignored). It is handed as text: the engine reads no files. A league's old name reads as the game's
/// (`LeagueNames.current`).
public enum ClubLeagueSheet {
    public static func read(_ text: String, leagues: LoanLeagueCatalog) throws -> [ClubSeason: String] {
        var records = parse(text)
        guard !records.isEmpty else { throw ClubLeagueSheetError.empty }
        let header = records.removeFirst().map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
        func column(_ name: String) throws -> Int {
            guard let index = header.firstIndex(of: name) else { throw ClubLeagueSheetError.missingColumn(name) }
            return index
        }
        let seasonColumn = try column("season")
        let clubColumn = try column("club")
        let leagueColumn = try column("league")

        var result: [ClubSeason: String] = [:]
        var sawRow = false
        for (offset, fields) in records.enumerated() {
            if fields.allSatisfy({ $0.trimmingCharacters(in: .whitespaces).isEmpty }) { continue }
            sawRow = true
            let row = offset + 2
            func field(_ index: Int) -> String { index < fields.count ? fields[index] : "" }
            let leagueName = field(leagueColumn).trimmingCharacters(in: .whitespaces)
            if leagueName.isEmpty { continue }
            let seasonText = field(seasonColumn).trimmingCharacters(in: .whitespaces)
            guard let season = Season(label: seasonText) else {
                throw ClubLeagueSheetError.badSeason(row: row, text: seasonText)
            }
            // An old name (a sheet written before the game's names) reads as the game's.
            guard let league = leagues.league(named: LeagueNames.current(leagueName)) else {
                throw ClubLeagueSheetError.unknownLeague(row: row, name: leagueName)
            }
            let club = field(clubColumn).trimmingCharacters(in: .whitespaces)
            result[ClubSeason(club: club, season: season)] = league.name
        }
        guard sawRow else { throw ClubLeagueSheetError.empty }
        return result
    }

    /// RFC 4180: quoted fields, `""` for a quote inside one, records ended by `\n` or `\r\n`. Blank lines come back as
    /// one empty field; a missing last newline is allowed; a leading byte-order mark is dropped.
    private static func parse(_ text: String) -> [[String]] {
        var records: [[String]] = []
        var record: [String] = []
        var field = ""
        var quoted = false
        var pending = false  // a record has begun (so a last line without a newline still counts)
        let characters = Array(text.unicodeScalars.drop(while: { $0 == "\u{FEFF}" }))
        var index = 0
        func endRecord() {
            record.append(field)
            records.append(record)
            record = []
            field = ""
            pending = false
        }
        while index < characters.count {
            let c = characters[index]
            if quoted {
                if c == "\"" {
                    if index + 1 < characters.count, characters[index + 1] == "\"" {
                        field.unicodeScalars.append(c)
                        index += 1
                    } else {
                        quoted = false
                    }
                } else {
                    field.unicodeScalars.append(c)
                }
            } else {
                switch c {
                case "\"": quoted = true; pending = true
                case ",": record.append(field); field = ""; pending = true
                case "\r":
                    if index + 1 < characters.count, characters[index + 1] == "\n" { index += 1 }
                    endRecord()
                case "\n": endRecord()
                default: field.unicodeScalars.append(c); pending = true
                }
            }
            index += 1
        }
        if pending { endRecord() }
        return records
    }
}
