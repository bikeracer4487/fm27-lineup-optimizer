import Foundation

/// The league names the table used before it took the game's names (docs/superpowers/specs/
/// 2026-12-09-fm27-leagues-as-the-game-names-them-design.md), and the name each became, so that a name stored under
/// the old table (a club's league in a season, "Established at", a loan's league) can be moved to the new one.
public enum LeagueNames {
    /// The regional leagues under Enterprise North and South, which the game does not run and gives no name.
    public static let belowNorthAndSouth = "Below Enterprise North/South"

    /// Old name → the game's name, as the design's "was" column gives them. No new name is itself an old one, so a
    /// name moved once stays.
    public static let renamed: [String: String] = [
        "Enterprise National League": "Enterprise National",
        "Enterprise National League North": "Enterprise North",
        "Enterprise National League South": "Enterprise South",
        "below the National League North and South": belowNorthAndSouth,
        "LaLiga": "First Division (Spain)",
        "Ligue 1": "Ligue 1 McDonald's",
        "Liga Portugal": "Premier League (Portugal)",
        "Belgian Pro League": "Jupiler Pro League",
        "Süper Lig": "Super League (Türkiye)",
        "Scottish Premiership": "William Hill Premiership",
        "Ekstraklasa": "PKO BP Ekstraklasa",
        "Austrian Bundesliga": "Premier Division (Austria)",
        "Swiss Super League": "Super League (Switzerland)",
        "Eliteserien": "Premier Division (Norway)",
        "Danish Superliga": "3F Superliga",
        "LaLiga 2": "Second Division (Spain)",
        "Allsvenskan": "Premier Division (Sweden)",
        "Croatian HNL": "First League (Croatia)",
        "Ligue 2": "Ligue 2 BKT",
        "Liga Portugal 2": "Second League (Portugal)",
        "Primera Federación": "Spanish Federation 1",
        "William Hill League One": "William Hill League 1",
        "Championnat National": "National",
        "William Hill League Two": "William Hill League 2",
    ]

    /// Each league outside England the table named until 14 December 2026, and the reputation band its figure then
    /// fell in (First Division (Spain) 182, Serie A 181, Bundesliga 178, Ligue 1 McDonald's 173, Premier League (Portugal) 168, Eredivisie 162, Jupiler Pro League 160, Super League (Türkiye) 159, William Hill Premiership 150, PKO BP Ekstraklasa 149, Premier Division (Austria) 147, Super League (Switzerland) 145, Premier Division (Norway) 145, 3F Superliga 141, Second Division (Spain) 131, Premier Division (Sweden) 130, First League (Croatia) 126, Ligue 2 BKT 126, Second League (Portugal) 112, William Hill Championship 100, 3. Liga 97, Division 3 93, Spanish Federation 1 92, William Hill League 1 76, National 70, William Hill League 2 58): a choice saved under its name reads as the band.
    public static let abroad: [String: ReputationBand] = [
        "First Division (Spain)": .superb,
        "Serie A": .superb,
        "Bundesliga": .excellent,
        "Ligue 1 McDonald's": .excellent,
        "Premier League (Portugal)": .excellent,
        "Eredivisie": .excellent,
        "Jupiler Pro League": .excellent,
        "Super League (Türkiye)": .impressive,
        "William Hill Premiership": .impressive,
        "PKO BP Ekstraklasa": .impressive,
        "Premier Division (Austria)": .impressive,
        "Super League (Switzerland)": .impressive,
        "Premier Division (Norway)": .impressive,
        "3F Superliga": .impressive,
        "Second Division (Spain)": .good,
        "Premier Division (Sweden)": .good,
        "First League (Croatia)": .good,
        "Ligue 2 BKT": .good,
        "Second League (Portugal)": .fairlyGood,
        "William Hill Championship": .fairlyGood,
        "3. Liga": .decent,
        "Division 3": .decent,
        "Spanish Federation 1": .decent,
        "William Hill League 1": .average,
        "National": .average,
        "William Hill League 2": .belowAverage,
    ]

    /// The game's name for an old one, compared after trimming spaces as the table compares; any other name unchanged.
    public static func current(_ name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let games = renamed[trimmed]
        if let band = abroad[games ?? trimmed] { return band.leagueName }
        return games ?? name
    }
}
