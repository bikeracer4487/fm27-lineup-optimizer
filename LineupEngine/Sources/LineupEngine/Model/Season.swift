/// A football season, which starts on 1 August: a day in July belongs to the season starting that August.
/// Written "2030/31".
public struct Season: Hashable, Comparable, Codable, Sendable {
    public let startYear: Int

    public init(startYear: Int) { self.startYear = startYear }

    public init(containing day: Day) {
        self.startYear = day.month >= 7 ? day.year : day.year - 1
    }

    /// "2030/31": the start year and the last two digits of the next.
    public var label: String {
        let end = (startYear + 1) % 100
        return "\(startYear)/\(end < 10 ? "0" : "")\(end)"
    }

    /// Accepts exactly `YYYY/YY` where `YY` follows `YYYY`; nil otherwise.
    public init?(label: String) {
        let bytes = Array(label.utf8)
        guard bytes.count == 7, bytes[4] == UInt8(ascii: "/") else { return nil }
        var digits: [Int] = []
        for (index, byte) in bytes.enumerated() where index != 4 {
            guard byte >= UInt8(ascii: "0"), byte <= UInt8(ascii: "9") else { return nil }
            digits.append(Int(byte - UInt8(ascii: "0")))
        }
        let year = digits[0] * 1000 + digits[1] * 100 + digits[2] * 10 + digits[3]
        guard digits[4] * 10 + digits[5] == (year + 1) % 100 else { return nil }
        self.startYear = year
    }

    /// 1 August of its first year.
    public var start: Day { Day(year: startYear, month: 8, day: 1)! }

    public static func < (lhs: Season, rhs: Season) -> Bool { lhs.startYear < rhs.startYear }
}

/// A club in one season.
public struct ClubSeason: Hashable, Comparable, Codable, Sendable {
    public let club: String
    public let season: Season

    public init(club: String, season: Season) {
        self.club = club
        self.season = season
    }

    /// By season, then club.
    public static func < (lhs: ClubSeason, rhs: ClubSeason) -> Bool {
        lhs.season != rhs.season ? lhs.season < rhs.season : lhs.club < rhs.club
    }
}
