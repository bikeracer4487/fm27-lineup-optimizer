import LineupEngine

/// The league table the owner pasted, the format he entered and the day he pasted it. Kept in a file of its own.
public struct LeagueState: Equatable, Codable, Sendable {
    /// How many places are promoted, play off and are relegated, and in a top division how many take each European
    /// place; nil until the first three are entered and the numbers fit the table.
    public var format: LeagueFormat?
    public var table: LeagueTable?
    /// The game's date when the table was pasted.
    public var pastedOn: Day?

    public init() {}
}

/// What the League screen's reading is, worked out from the state each time.
public enum LeagueReadingState: Equatable, Sendable {
    case noTable, noFormat
    case read(LeagueReading)
    /// The engine's sentence for why the table and format cannot be read.
    case failed(String)
}

/// The numbers as the owner is typing them: any may still be blank. The three European places are for a top division
/// and may stay blank, which reads as none.
public struct LeagueFormatDraft: Equatable, Sendable {
    public var promoted, playOffs, relegated: Int?
    public var championsLeague, europaLeague, conferenceLeague: Int?

    public init(promoted: Int? = nil, playOffs: Int? = nil, relegated: Int? = nil, championsLeague: Int? = nil,
                europaLeague: Int? = nil, conferenceLeague: Int? = nil) {
        self.promoted = promoted; self.playOffs = playOffs; self.relegated = relegated
        self.championsLeague = championsLeague; self.europaLeague = europaLeague; self.conferenceLeague = conferenceLeague
    }

    /// A saved format's numbers; a European place of none shows blank.
    public init(_ format: LeagueFormat?) {
        func shown(_ places: Int?) -> Int? { places == 0 ? nil : places }
        self.init(promoted: format?.promoted, playOffs: format?.playOffs, relegated: format?.relegated,
                  championsLeague: shown(format?.championsLeague), europaLeague: shown(format?.europaLeague),
                  conferenceLeague: shown(format?.conferenceLeague))
    }

    /// What a field shows: the number in digits with no grouping, or nothing when it is blank.
    public func text(_ field: LeagueFormatField) -> String {
        self[field].map { String($0) } ?? ""
    }

    /// Sets a field from what was typed in it, read as every typed amount is (`TypedNumber`): its digits, at most
    /// twelve, and text with no digit is blank, so a letter typed never shows and nothing is negative from the keyboard.
    public mutating func set(_ field: LeagueFormatField, text: String) {
        self[field] = TypedNumber.value(text)
    }

    private subscript(field: LeagueFormatField) -> Int? {
        get {
            switch field {
            case .promoted: promoted
            case .playOffs: playOffs
            case .relegated: relegated
            case .championsLeague: championsLeague
            case .europaLeague: europaLeague
            case .conferenceLeague: conferenceLeague
            }
        }
        set {
            switch field {
            case .promoted: promoted = newValue
            case .playOffs: playOffs = newValue
            case .relegated: relegated = newValue
            case .championsLeague: championsLeague = newValue
            case .europaLeague: europaLeague = newValue
            case .conferenceLeague: conferenceLeague = newValue
            }
        }
    }

    /// The format, when the first three are entered; a blank European place is none.
    var format: LeagueFormat? {
        guard let promoted, let playOffs, let relegated else { return nil }
        return LeagueFormat(promoted: promoted, playOffs: playOffs, relegated: relegated,
                            championsLeague: championsLeague ?? 0, europaLeague: europaLeague ?? 0,
                            conferenceLeague: conferenceLeague ?? 0)
    }
}
