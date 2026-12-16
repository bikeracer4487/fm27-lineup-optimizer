import Foundation

/// The words scouting's needs use, written once here: why a player is counted as going, the kinds of need, and a
/// sentence or more for each need.
extension AdvisorText {
    public static func name(_ reason: GoingReason) -> String {
        switch reason {
        case .onLoanHere: "on loan here"
        case .markedToSell: "marked to sell"
        case .markedToLoanOut: "marked to loan out"
        case .advisedToLeave: "advised to leave"
        case .notBeingRenewed: "not being renewed"
        }
    }

    public static func name(_ kind: BetterPlayerKind) -> String {
        switch kind {
        case .nobody: "Nobody"
        case .weak: "Weak"
        case .ageing: "Ageing"
        }
    }

    public static let betterPlayersHeading = "Better players"
    public static let moreDepthHeading = "More depth"

    /// "Counted as going: A (on loan here), B (advised to leave)."; nil for nobody.
    public static func countedAsGoing(_ going: [Going]) -> String? {
        guard !going.isEmpty else { return nil }
        return "Counted as going: " + going.map { "\($0.name) (\(name($0.reason)))" }.joined(separator: ", ") + "."
    }

    /// The lines for one better-player need, in order: the first choice who is going, the case's own line, and what
    /// would ease it. A weak first choice of `firstChoiceAgeNamedFrom` or over is named with his age.
    public static func betterPlayerLines(_ need: BetterPlayerNeed) -> [String] {
        var lines: [String] = []
        if let leaving = need.goingFirstChoice {
            lines.append("\(leaving.name), first choice today, is \(name(leaving.reason)).")
        }
        switch need.kind {
        case .nobody:
            if let first = need.firstChoice {
                lines.append("Nobody who stays can play here; \(first.name) would fill in out of position.")
            } else {
                lines.append("Nobody who stays can play here.")
            }
        case .weak:
            if let first = need.firstChoice {
                // "Sam Reed", "Sam Reed, 31,", "Sam Reed, the best who stays,", "Sam Reed, 31, the best who stays,".
                var parts = [first.name]
                if need.namesFirstChoiceAge { parts.append("\(first.age)") }
                if need.goingFirstChoice != nil { parts.append("the best who stays") }
                let subject = parts.count == 1 ? first.name : parts.joined(separator: ", ") + ","
                switch (need.measure, need.gap) {
                case (.rating?, let gap?):
                    lines.append("\(subject) rates \(Display.onePercentDecimal(gap)) under the average of your outfield first choices.")
                case (.ability(let his, let average)?, _):
                    lines.append("\(subject) has ability \(his) against an average of \(String(format: "%.0f", average)) "
                                 + "for your outfield first choices. Goalkeepers are rated on their own scale, so ability is compared.")
                case (.rating?, nil), (nil, _):
                    lines.append("\(subject) rates under the average of your outfield first choices.")
                }
            }
        case .ageing:
            if let first = need.firstChoice {
                lines.append("\(first.name) is \(first.age), and nobody is on course to pass him. "
                             + "Decline is not measured, so this is a prompt to look.")
            }
        }
        if need.kind != .ageing, let eased = need.easedBy {
            let who: String
            if eased.player == need.firstChoice?.player {
                who = "He"
            } else if let club = eased.onLoanAt {
                who = "\(eased.name), out on loan at \(club),"
            } else {
                who = eased.name
            }
            lines.append("\(who) is \(eased.age); his reach would bring him level (this tool's estimate).")
        }
        return lines
    }

    /// The lines for one depth need, each when it applies: the count and who counts; the next best against the first
    /// choice; who would count but for an injury, and that the need lasts only while they are out; cover that is going;
    /// and players out on loan who would count.
    public static func depthNeedLines(_ need: DepthNeed, parameters: EngineParameters) -> [String] {
        let slot = need.depth
        let counting = slot.options.filter(\.countsAsCover).map(\.name)
        var lines = [cover(slot, parameters: parameters) + (counting.isEmpty ? "" : ": " + andList(counting)) + "."]
        let nextName = slot.nextBest.flatMap { id in slot.options.first { $0.player == id }?.name }
        switch (nextName, need.firstChoice, need.nextBestShareUnder) {
        case (let next?, let first?, let share?):
            let size = Display.onePercentDecimal(share)
            let how = size == Display.onePercentDecimal(0) ? "level with" : share > 0 ? "\(size) under" : "\(size) above"
            lines.append("The next best, \(next), rates \(how) \(first.name).")
        case (let next?, _, _):
            lines.append("The next best is \(next).")
        case (nil, _, _):
            lines.append("Nobody else can step in.")
        }
        if !need.injured.isEmpty {
            let one = need.injured.count == 1
            lines.append("Not counting \(andList(need.injured.map(\.name))), who \(one ? "is" : "are") injured.")
            if need.lastsOnlyWhileInjured {
                lines.append("The need lasts only while \(one ? "he is" : "they are") out.")
            }
        }
        if !need.going.isEmpty {
            lines.append("Not counting \(andList(need.going.map(\.name))), who \(need.going.count == 1 ? "is" : "are") going.")
        }
        for back in need.returning {
            lines.append("\(back.name), out on loan at \(back.club), would count as cover.")
        }
        return lines
    }

    private static func andList(_ names: [String]) -> String {
        names.count <= 1 ? (names.first ?? "") : names.dropLast().joined(separator: ", ") + " and " + names[names.count - 1]
    }

    // MARK: The candidates

    public static func name(_ level: CandidateLevel) -> String {
        switch level {
        case .wouldStart: "Would start"
        case .wouldMakeSecond: "Would make the second eleven"
        case .wouldCountAsCover: "Would count as cover"
        case .belowCover: "Below cover"
        }
    }

    /// The four lists, as the Scouting screen's tabs name them.
    public static func name(_ list: CandidateList) -> String {
        switch list {
        case .firstEleven: "First XI"
        case .secondEleven: "Second XI"
        case .futureStarter: "Future Starter"
        case .others: "Others"
        }
    }

    /// The two orders of the list of every pasted player.
    public static func name(_ order: CandidateOrder) -> String {
        switch order {
        case .leaguePoints: "League points"
        case .reach: "Reach"
        }
    }

    /// The figure beside a player's name in the league-points order: "+8.1 league points a season", "0.6 league
    /// points a season less", "the same league points a season" within a twentieth of a point, and "league points not
    /// measured" with no figure. Against the first choice at the slot his row shows, which its sentence names.
    public static func leaguePointsFigure(_ points: Double?) -> String {
        guard let points else { return "league points not measured" }
        let rounded = (points * 10).rounded() / 10
        let size = String(format: "%.1f", abs(rounded))
        if rounded >= 0.1 { return "+\(size) league points a season" }
        if rounded <= -0.1 { return "\(size) league points a season less" }
        return "the same league points a season"
    }

    /// The figure beside a player's name in the reach order: "could reach about 93" with an estimate, "ability 72"
    /// without one.
    public static func reachFigure(_ candidate: Candidate) -> String {
        guard let estimate = candidate.outlook?.estimate else { return "ability \(candidate.player.currentAbility)" }
        return "could reach about \(Int(estimate.reach.rounded()))"
    }

    /// What the list of everyone says while its switch hides players: "12 players who would make neither eleven, now
    /// or later, are hidden."
    public static func outsidersHidden(_ count: Int) -> String {
        "\(count) \(count == 1 ? "player" : "players") who would make neither eleven, now or later, "
            + "\(count == 1 ? "is" : "are") hidden."
    }

    /// What the list of everyone says when its switch hides every pasted player.
    public static let nobodyMakesAnEleven = "None of the pasted players would make either eleven, now or later."

    /// The labels before a pasted player's lines for today and for later.
    public static let todayLabel = "Today"
    public static let laterLabel = "Later"

    /// A position group's heading: "Left back", "Left back · needs a better player", "Goalkeeper · needs more depth",
    /// "Centre-back · needs a better player and more depth"; "Striker (central attacking midfield out of possession)"
    /// where another group of the tactic is striker in possession too; "No position in this tactic" for the players
    /// who can play no slot.
    public static func heading(_ group: CandidatePositionGroup) -> String {
        guard let ip = group.ipPosition, let oop = group.oopPosition else { return "No position in this tactic" }
        var words = capitalised(PositionText.plain(ip))
        if group.namesOutOfPossession { words += " (\(PositionText.plain(oop)) out of possession)" }
        switch (group.needsBetterPlayer, group.needsMoreDepth) {
        case (true, true): return words + " · needs a better player and more depth"
        case (true, false): return words + " · needs a better player"
        case (false, true): return words + " · needs more depth"
        case (false, false): return words
        }
    }

    /// What a list with nobody on it says, while other lists have players.
    public static func nobody(on list: CandidateList) -> String {
        switch list {
        case .firstEleven: "None of the pasted players would start today."
        case .secondEleven: "None of the pasted players would make your second eleven without starting."
        case .futureStarter: "None of the pasted players is a young player whose reach could pass a first choice."
        case .others: "Every pasted player judged is on another tab."
        }
    }

    /// What every list says when no pasted player is left to judge: each is already the owner's or hidden.
    public static let nobodyToJudge = "Every pasted player is already yours or hidden, so there is nobody to judge."

    /// How he rates against the second choice at the slot, which is what Second XI is ordered by: "Rates 4.2% above
    /// Tom Jones, your second choice there."; "Nobody is second choice there." when the place is open.
    public static func againstSecondChoice(_ slot: CandidateSlot) -> String {
        guard let second = slot.secondChoice, let margin = slot.marginOverSecond else { return "Nobody is second choice there." }
        let size = Display.onePercentDecimal(margin)
        let how = size == Display.onePercentDecimal(0) ? "level with" : margin > 0 ? "\(size) above" : "\(size) under"
        return "Rates \(how) \(second.name), your second choice there."
    }

    /// On Others, after "Would make the second eleven": nobody on Others holds a second-eleven place within the cover
    /// share of the first choice (he would be on Second XI). He makes the second eleven because the place is open, or
    /// because he rates over a second choice who is himself far under the first; the sentence says the first only
    /// when nobody is second choice.
    public static func notOnSecondEleven(_ slot: CandidateSlot) -> String {
        let why = "he rates too far under your first choice to be listed on Second XI."
        return slot.secondChoice == nil ? "That place is open; " + why : "He" + why.dropFirst(2)
    }

    /// His lines for today at the slot he is listed under on `list`: `todayLines`, with the sentence against the
    /// second choice after the first on Second XI; on Others, for a second-eleven place, the first line goes on to
    /// say why he is not on Second XI (one line, since a closed row on Others shows only its first).
    public static func todayLines(_ slot: CandidateSlot, on list: CandidateList) -> [String] {
        var lines = todayLines(slot)
        switch list {
        case .secondEleven: lines.insert(againstSecondChoice(slot), at: min(1, lines.count))
        case .others:
            switch slot.level {
            case .wouldMakeSecond: if !lines.isEmpty { lines[0] += " " + notOnSecondEleven(slot) }
            case .wouldStart, .wouldCountAsCover, .belowCover: break
            }
        case .firstEleven, .futureStarter: break
        }
        return lines
    }

    /// How he would stand at the slot today, then whether he is solid there and whether the slot would stay weak.
    public static func todayLines(_ slot: CandidateSlot) -> [String] {
        let position = PositionText.plain(slot.slot)
        var lines: [String] = []
        // At a slot he cannot play the first line says so, since a closed row shows only that one.
        let level = name(slot.level) + (slot.isPlayable ? "" : slot.level == .wouldStart ? " out of position" : ", out of position")
        switch (slot.firstChoice, slot.marginOverFirst) {
        case (let first?, let margin?):
            let size = Display.onePercentDecimal(margin)
            let how = size == Display.onePercentDecimal(0) ? "level with" : margin > 0 ? "\(size) above" : "\(size) under"
            let who = slot.firstChoiceIsOutOfPosition
                ? "\(first.name), who fills in at \(position) out of position"
                : "\(first.name), your first choice at \(position)"
            lines.append("\(level): rates \(how) \(who)\(outOfPosition(slot)).")
        case (nil, _), (_, nil):
            lines.append("\(level): nobody who stays can play at \(position)\(outOfPosition(slot)).")
        }
        if slot.isPlayable && !slot.isSolid {
            lines.append("Not yet solid there: familiarity \(slot.ipFamiliarity) in possession, \(slot.oopFamiliarity) out.")
        }
        if let weak = slot.stillWeakBy {
            let lead = "The slot would still be weak with him: "
            switch weak.measure {
            case .rating:
                lines.append(lead + "\(Display.onePercentDecimal(weak.gap)) under the average of your outfield first choices.")
            case .ability(let his, let average):
                lines.append(lead + "ability \(his) against an average of \(String(format: "%.0f", average)) "
                             + "for your outfield first choices.")
            }
        }
        if let results = slot.results { lines.append(resultsLine(results)) }
        return lines
    }

    /// His lines for today at a slot in the list of everyone: as on Others for a player who is on Others, so that a
    /// second-eleven place he holds under the cover share says why he is not on Second XI, and a row the list's switch
    /// would hide never reads as a second-eleven player; `todayLines` for anyone else.
    public static func todayLines(_ slot: CandidateSlot, of candidate: Candidate) -> [String] {
        candidate.isOn(.others) ? todayLines(slot, on: .others) : todayLines(slot)
    }

    /// For the slot he is listed under: his reach and where it leaves him there, or that he is judged as he is. Empty
    /// when he can play no slot. Every sentence about his reach names the slot.
    public static func laterLines(_ candidate: Candidate, at slot: CandidateSlot?) -> [String] {
        guard let slot else { return [] }
        guard let outlook = candidate.outlook(at: slot) else {
            return ["Judged as he is today." + (candidate.isAgeNamed ? " He is \(candidate.player.age): decline is not measured." : "")]
        }
        let names: (SlotID) -> String = { PositionText.plain($0) }
        let learning = slot.retraining.map { [retrainingLine($0)] } ?? []
        if let later = slot.later, let reach = reachAt(later) {
            var lines = learning + [reach + ".", reachWorking(outlook.estimate)]
            if let standing = standing(outlook, names: names) { lines.append(standing) }
            switch slot.level {
            case .wouldCountAsCover, .belowCover:
                lines.append("The estimate assumes regular matches, which he may not get here.")
            case .wouldStart, .wouldMakeSecond: break
            }
            return lines
        }
        var lines = learning + [reachWorking(outlook.estimate)]
        if let weakLine = slot.laterAgainstWeakLine { lines.append(reachAgainst(weakLine, at: slot.slot) + ".") }
        return lines
    }

    /// At a slot he cannot play, his familiarity there in brackets: " (1 at defensive midfield in possession, 7 at
    /// centre-back out)", or " (2 at centre-back)" for a slot of one position; by phase when the positions are not known.
    /// Empty where he can play.
    static func outOfPosition(_ slot: CandidateSlot) -> String {
        guard !slot.isPlayable else { return "" }
        switch (slot.ipPosition, slot.oopPosition) {
        case (let ip?, let oop?) where ip == oop:
            return " (\(slot.ipFamiliarity) at \(PositionText.plain(ip)))"
        case (let ip?, let oop?):
            return " (\(slot.ipFamiliarity) at \(PositionText.plain(ip)) in possession, \(slot.oopFamiliarity) at "
                + "\(PositionText.plain(oop)) out)"
        case (nil, _), (_, nil):
            return " (familiarity \(slot.ipFamiliarity) in possession, \(slot.oopFamiliarity) out)"
        }
    }

    /// What he would learn to be solid at a slot, with the weeks: "Once retrained there: right midfield, about 6 weeks to
    /// be solid, then right back, about 14; about 20 weeks in all, at his age and Versatility." A step with no estimate
    /// ends the sentence "with no estimate of the weeks", and the total is not given. Whose pace the weeks are is said
    /// as the retraining screen says it: the owner's measured pace for his age, or his age and Versatility.
    public static func retrainingLine(_ retraining: CandidateRetraining) -> String {
        func weeks(_ count: Int) -> String { "\(count) \(count == 1 ? "week" : "weeks")" }
        var parts: [String] = []
        for (index, step) in retraining.steps.enumerated() {
            let lead = (index == 0 ? "" : "then ") + PositionText.plain(step.position)
            guard let count = step.weeks else {
                // A measured pace of nothing says why, as the retraining screen does.
                var why = ""
                switch step.basis {
                case .measured(let retrainings, let band, let after)?:
                    why = ": half or more of your \(retrainings) retrainings of players of \(name(band, after: after)) gained nothing"
                case .ownPace?, .estimate?, nil:
                    break
                }
                parts.append(lead + ", with no estimate of the weeks" + why)
                return "Once retrained there: " + parts.joined(separator: ", ") + "."
            }
            parts.append(lead + (index == 0 ? ", about \(weeks(count)) to be solid" : ", about \(count)"))
        }
        var line = "Once retrained there: " + parts.joined(separator: ", ")
        if retraining.steps.count > 1, let total = retraining.totalWeeks { line += "; about \(weeks(total)) in all" }
        let pace: String
        switch retraining.steps.first?.basis {
        case .measured(let count, let band, let after)?: pace = measuredPace(count: count, band: band, after: after)
        case .ownPace?, .estimate?, nil: pace = "at his age and Versatility"
        }
        return line + ", " + pace + "."
    }

    /// For a slot he is not listed under: his lines for today there, then, with a reach, one line for later.
    public static func otherSlotLines(_ slot: CandidateSlot) -> [String] {
        var lines = todayLines(slot)  // ends with the league-points line when there is one
        if let retraining = slot.retraining { lines.append(retrainingLine(retraining)) }
        if let later = slot.later, let reach = reachAt(later) {
            lines.append("Later: " + lowerFirst(reach) + ".")
        } else if let weakLine = slot.laterAgainstWeakLine {
            lines.append("Later: " + lowerFirst(reachAgainst(weakLine, at: slot.slot)) + ".")
        }
        return lines
    }

    /// A candidate's reach at one slot by its level, naming the slot: "Could pass Smith at left back". Player Removal's
    /// `reachLine` speaks of a squad player's best slot and of "any position"; a candidate's other slots may differ, so
    /// his is his own. nil for a slot with no first choice, which has no level.
    static func reachAt(_ later: SlotOutlook) -> String? {
        guard let level = later.level, let first = later.firstChoice else { return nil }
        let position = PositionText.plain(later.slot)
        switch level {
        case .couldPassFirst: return "Could pass \(first.name) at \(position)"
        case .couldMakeSecond: return "Could make the second eleven at \(position)"
        case .couldBeCover: return "Could become cover at \(position), no more"
        case .markedlyLower: return "Not expected to reach the level of cover at \(position)"
        }
    }

    /// "His reach would rate about 112 at left back, which clears the line for a weak slot"; at the goalkeeper's slot,
    /// "His reach of about 100 ability at goalkeeper clears the line for a weak slot"; and where the rating clears it and
    /// his ability does not, "His reach would rate about 112 at left back, which clears the line for a weak slot by
    /// rating, but his reach of about 72 ability is under it, about 83".
    static func reachAgainst(_ weakLine: WeakLineReach, at slot: SlotID) -> String {
        let position = PositionText.plain(slot)
        if case .rating(let reach) = weakLine.reach, let short = weakLine.shortByAbility {
            return "His reach would rate about \(Int(reach.rounded())) at \(position), which clears the line for a weak "
                + "slot by rating, but his reach of about \(Int(short.reach.rounded())) ability is under it, about "
                + "\(Int(short.line.rounded()))"
        }
        switch weakLine.reach {
        case .rating(let reach):
            return "His reach would rate about \(Int(reach.rounded())) at \(position), which "
                + (weakLine.clears ? "clears the line for a weak slot" : "is still under the line for a weak slot")
        case .ability(let reach):
            return "His reach of about \(Int(reach.rounded())) ability at \(position) "
                + (weakLine.clears ? "clears the line for a weak slot" : "is still under the line for a weak slot")
        }
    }

    private static func lowerFirst(_ words: String) -> String { words.prefix(1).lowercased() + words.dropFirst() }

    /// "Injury Proneness 16"; for Consistency and Important Matches the whole sentence of `cautionNote`.
    public static func caution(_ caution: CandidateCaution) -> String {
        switch caution.attribute {
        case .consistency, .importantMatches: cautionNote(caution.attribute, value: caution.value)
        default: "\(caution.attribute.rawValue) \(caution.value)"
        }
    }

    /// A caution that earns no points, with when it shows: Consistency and Important Matches (FM27 tests found both
    /// effects real and small). Any other attribute is its name and value.
    public static func cautionNote(_ attribute: Attribute, value: Int) -> String {
        switch attribute {
        case .consistency:
            "Consistency \(value): a caution, not counted. It shows most in cups and against weak sides (FM27 tests found its effect small)."
        case .importantMatches:
            "Important Matches \(value): a caution, not counted. It shows most in big league matches against strong sides (FM27 tests found its effect small)."
        default: "\(attribute.rawValue) \(value)"
        }
    }

    /// "Free agent" for a player with no contract and no club; "Darlington, out of contract" for one out of contract
    /// who is still at a club (FMRTE's `4`); else his club; nil when the paste carried none. A grid with no club column
    /// cannot tell the first two apart, and reads both as a free agent.
    public static func club(of player: Player) -> String? {
        switch player.contractType {
        case .outOfContract: player.club.map { "\($0), out of contract" } ?? "Free agent"
        case .fullTime, .youth, .other: player.club
        }
    }

    public static func onLoan(at club: String) -> String { "On loan at \(club)" }

    public static func askingPrice(_ amount: Int, _ style: MoneyStyle) -> String {
        "Asking " + Display.money(amount, symbol: style.symbol)
    }

    public static func playersRead(_ count: Int) -> String { "\(count) \(count == 1 ? "player" : "players") read." }

    /// "Left out, already yours: A and B."; nil for none.
    public static func leftOutAlreadyYours(_ names: [String]) -> String? {
        guard !names.isEmpty else { return nil }
        let list = names.count == 1 ? names[0] : names.dropLast().joined(separator: ", ") + " and " + names[names.count - 1]
        return "Left out, already yours: \(list)."
    }

    public static let everyPastedPlayerIsYours = "Every pasted player is already yours, so there is nobody to judge."
    public static let playsNoSlot = "He can play no slot of this tactic."

    private static func capitalised(_ words: String) -> String { words.prefix(1).uppercased() + words.dropFirst() }
}
