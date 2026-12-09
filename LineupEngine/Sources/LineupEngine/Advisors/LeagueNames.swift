import Foundation

/// The league names the table used before it took the game's names (docs/superpowers/specs/
/// 2026-12-09-fm27-leagues-as-the-game-names-them-design.md), and the name each became, so that a name stored under
/// the old table (a club's league in a season, "Established at", a loan's league) can be moved to the new one.
public enum LeagueNames {
    /// Old name → the game's name, as the design's "was" column gives them. No new name is itself an old one, so a
    /// name moved once stays.
    public static let renamed: [String: String] = [
        "Enterprise National League": "Enterprise National",
        "Enterprise National League North": "Enterprise North",
        "Enterprise National League South": "Enterprise South",
        "below the National League North and South": "Below Enterprise North/South",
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

    /// The game's name for an old one, compared after trimming spaces as the table compares; any other name unchanged.
    public static func current(_ name: String) -> String {
        renamed[name.trimmingCharacters(in: .whitespaces)] ?? name
    }
}
