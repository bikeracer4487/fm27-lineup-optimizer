/// The Loan record's words: its heading, the names of its rows, its figures and each month's line.
extension AdvisorText {
    /// "From 381 imports, 26 Jan 2030 to 2 Jul 2031. 412 loan months and 1,108 home months counted."
    public static func loanRecordHeading(_ report: LoanRecordReport) -> String {
        guard let first = report.firstDay, let last = report.lastDay else {
            return report.imports == 0
                ? "No imports are kept yet: each import from now on is counted."
                : "From \(counted(report.imports, "import")), with no player of the club's own in them."
        }
        let span = first == last ? "on \(fullDay(first))" : "\(fullDay(first)) to \(fullDay(last))"
        return "From \(counted(report.imports, "import")), \(span). \(counted(report.loanMonths, "loan month")) and "
            + "\(counted(report.homeMonths, "home month")) counted."
    }

    /// "Sky Bet League One", "League not set", "Regular (3 or more starts a month)", "Some (1 to 2)", "None", "Starts
    /// not known". The bands are named from `rules`, the engine's own by default.
    public static func loanRecordRowName(_ key: LoanRecordRowKey,
                                         rules: LoanRecordRules = LoanOutRules.fm27.record.value) -> String {
        switch key {
        case .league(let name): return name
        case .leagueNotSet: return "League not set"
        case .startsNotKnown: return "Starts not known"
        case .playingTime(let band):
            switch band {
            case .regular: return "Regular (\(rules.regularStartsFrom) or more starts a month)"
            case .some:
                let top = rules.regularStartsFrom - 1
                return top == rules.someStartsFrom
                    ? "Some (\(rules.someStartsFrom))" : "Some (\(rules.someStartsFrom) to \(top))"
            case .none: return "None"
            }
        }
    }

    /// A change a month, signed, to one decimal: "+0.9", "−0.2" (a true minus, U+2212), "0.0" for anything that rounds
    /// to nothing.
    public static func loanRecordFigure(_ value: Double) -> String {
        let tenths = Int((value * 10).rounded())
        let digits = "\(tenths.magnitude / 10).\(tenths.magnitude % 10)"
        return tenths > 0 ? "+\(digits)" : tenths < 0 ? "\u{2212}\(digits)" : digits
    }

    /// The note on one player's loan months with no home baseline (the panel's line).
    public static let loanRecordNoBaseline = "No home months of his age and room to compare with yet."

    /// The note on a row of the record with no home baseline, which may gather several players.
    public static let loanRecordRowNoBaseline = "No home months of these players' age and room to compare with yet."

    /// The note on the "League not set" row, which may gather several clubs and seasons.
    public static let loanRecordLeagueNotSet = "Set these clubs' leagues for their seasons below to count these months."

    /// What the "League not set" row shows in place of its figures, which are out of the league figures.
    public static let loanRecordNotCounted = "(not counted)"

    /// "Sep 2030 · Barnet (Sky Bet League One) · 4 starts · +1 ability · +3 attributes · at home +0.5 ability · reach
    /// +0.8 ability"; a home month "Sep 2030 · at home (U21s) · 2 starts · +1 ability · +3 attributes". The home
    /// baseline and the reach are ability a month whichever measure is chosen, and say so, so neither is read as
    /// attributes beside the attributes' change. A stalled month says "stalled"; a changed potential is said last.
    public static func loanRecordMonthLine(_ line: LoanRecordMonthLine) -> String {
        let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let month = line.month
        var parts = ["\(months[month.month - 1]) \(month.year)"]
        switch month.situation {
        case .onLoan(let clubSeason): parts.append("\(clubSeason.club) (\(line.league ?? "league not set"))")
        case .home(let squad): parts.append("at home (\(name(squad)))")
        }
        parts.append(month.starts.map { counted($0, "start") } ?? "starts not known")
        parts.append("\(change(month.abilityChange)) ability")
        parts.append("\(change(month.attributeChange)) \(month.attributeChange.magnitude == 1 ? "attribute" : "attributes")")
        if case .onLoan = month.situation {
            parts.append("at home \(line.abilityBaseline.map { "\(loanRecordFigure($0)) ability" } ?? "ability not known")")
            parts.append("reach \(loanRecordFigure(month.reachPerMonth)) ability")
        }
        if month.isStalled { parts.append("stalled") }
        if month.potentialChanged { parts.append("potential changed") }
        return parts.joined(separator: " · ")
    }

    /// A row's figure without its stalled months, under the row: "Without 39 stalled months: 30 months, +0.7 ability a
    /// month, −0.4 against home."; "home not known" when no month left has a baseline; "All 13 of its months are
    /// stalled." when none is left; nil for a row with no stalled month.
    public static func loanRecordWithoutStalled(_ row: LoanRecordRow, _ measure: LoanRecordMeasure) -> String? {
        guard row.stalledMonths > 0 else { return nil }
        guard let figure = row.figureWithoutStalled(measure) else {
            return row.stalledMonths == 1 ? "Its 1 month is stalled."
                : "All \(Display.money(row.stalledMonths, symbol: "")) of its months are stalled."
        }
        let unit = measure == .ability ? "ability" : "attributes"
        let home = figure.difference.map { "\(loanRecordFigure($0)) against home" } ?? "home not known"
        return "Without \(counted(row.stalledMonths, "stalled month")): \(counted(figure.months, "month")), "
            + "\(loanRecordFigure(figure.change)) \(unit) a month, \(home)."
    }

    /// The notice after the owner's sheet of club leagues was read: "Read 42 club leagues from the sheet."
    public static func clubLeaguesRead(_ count: Int) -> String {
        "Read \(counted(count, "club league")) from the sheet."
    }

    /// What the Loan record shows while the kept imports are read: "Reading 381 imports…".
    public static func loanRecordReading(imports: Int) -> String {
        "Reading \(counted(imports, "import"))\u{2026}"
    }

    /// Why the Loan record cannot be read while the app does not know the club.
    public static let loanRecordClubNotKnown =
        "Your club is not known yet: import a squad, or name the club in Settings, to tell a loan out from a loan in."

    /// The notice naming the kept imports that could not be read, which the record leaves out.
    public static func loanRecordUnreadable(_ names: [String]) -> String {
        let one = names.count == 1
        return "\(counted(names.count, "kept import")) could not be read and \(one ? "is" : "are") left out of the "
            + "Loan record: \(names.joined(separator: ", "))."
    }

    /// The player panel's line for a player with loan months: "On loan: 7 months, +0.4 ability a month against home (5
    /// compared)."; with stalled loan months, "On loan: 7 months, 3 of them stalled, …"; nil for one with none.
    public static func loanRecordPanelLine(_ player: LoanRecordPlayer) -> String? {
        guard let figure = player.figure(.ability) else { return nil }
        let stalled = player.months.filter { if case .onLoan = $0.month.situation { $0.month.isStalled } else { false } }.count
        let noted = stalled == 0 ? "" : figure.months == 1 ? ", stalled" : ", \(stalled) of them stalled"
        let months = "On loan: \(counted(figure.months, "month"))\(noted)"
        guard let difference = figure.difference else { return "\(months). \(loanRecordNoBaseline)" }
        return "\(months), \(loanRecordFigure(difference)) ability a month against home "
            + "(\(Display.money(figure.monthsWithBaseline, symbol: "")) compared)."
    }

    /// What Loan candidates expected of a loan beside what he got: "Loan candidates expected 3.4 starts a month and +9
    /// ability over the loan. He has had 4.8 a month and +7 so far."; "He had …" for a loan that has ended; the starts
    /// left out of either half that has none.
    public static func loanExpectationLine(_ line: LoanExpectationLine) -> String {
        let growth = "\(change(Int(line.expected.growth.rounded()))) ability over the loan."
        let expected = line.expected.startsAMonth.map { "Loan candidates expected \(oneDecimal($0)) starts a month and \(growth)" }
            ?? "Loan candidates expected \(growth)"
        let seen: String
        if let starts = line.startsAMonth {
            seen = line.isRunning ? "He has had \(oneDecimal(starts)) a month and \(change(line.growth)) so far."
                : "He had \(oneDecimal(starts)) a month and \(change(line.growth))."
        } else {
            seen = line.isRunning ? "He has gained \(change(line.growth)) so far." : "He gained \(change(line.growth))."
        }
        return "\(expected) \(seen)"
    }

    /// "+1", "0", "−2" (a true minus, U+2212).
    private static func change(_ value: Int) -> String {
        value > 0 ? "+\(value)" : signedNumber(value)
    }

    /// "1 import", "1,108 home months".
    private static func counted(_ count: Int, _ noun: String) -> String {
        "\(Display.money(count, symbol: "")) \(noun)\(count == 1 ? "" : "s")"
    }
}
