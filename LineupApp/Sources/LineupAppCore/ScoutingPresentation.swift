import Foundation
import LineupEngine

/// One need at one slot, as the Needs tab lists it: the slot's token and the engine's lines for the need.
public struct NeedRow: Identifiable, Equatable, Sendable {
    public var id: SlotID { slot }
    public let slot: SlotID
    /// The slot's token text: "D L".
    public var slotText: String { slot.displayName }
    /// The line the slot is in, for its magnet's colour.
    public var line: PitchLine { PitchLine(slot) }
    public let lines: [String]
    /// A young player who stays could bring the slot level in time, so the need is drawn muted.
    public let isEased: Bool
}

/// Everything the Needs tab shows for one tactic.
public struct NeedsSheet: Equatable, Sendable {
    /// The engine's line naming who is counted as going; nil for nobody.
    public let goingLine: String?
    /// In the engine's order.
    public let betterPlayers: [NeedRow]
    public let moreDepth: [NeedRow]
    /// The slots with neither need, in the tactic's order.
    public let fine: [SlotID]
    /// How well backed the needs are; nil for FM27 evidence.
    public let evidenceNote: String?

    /// The fine slots as tokens, in the tactic's order.
    public var fineTokens: [ScoutingSlotToken] { fine.map(ScoutingSlotToken.init) }
}

/// A slot's token on the Needs tab: its magnet's colour and "D L".
public struct ScoutingSlotToken: Identifiable, Equatable, Sendable {
    public var id: SlotID { slot }
    public let slot: SlotID
    public var slotText: String { slot.displayName }
    public var line: PitchLine { PitchLine(slot) }

    public init(_ slot: SlotID) {
        self.slot = slot
    }
}

/// One pasted player, as the Candidates tab shows him.
/// Named apart from Match Selection's `CandidateRow`, a player the picker offers for a slot.
public struct ScoutingCandidateRow: Identifiable, Equatable, Sendable {
    /// His key as pasted: two namesakes have a key each.
    public let id: PlayerID
    public let name: String
    public let age: Int
    /// As FMRTE writes them: "D/WB/M L".
    public let positions: String
    /// "Wrexham", "Darlington, out of contract", "Free agent"; nil when the paste carried no club.
    public let club: String?
    /// "On loan at Barnet"; nil when he is not on loan.
    public let onLoan: String?
    /// "Asking £25,250"; nil when the paste carried no price.
    public let askingPrice: String?
    /// In the paste's currency, by the year as every wage is shown: "£26,000 a year".
    public let wage: String
    /// What the paste says of him, on one line under his name (`ScoutingPresentation.details`): "Age 19 · D/WB L ·
    /// CA 112 · PA 140 · Banbury United · On loan at Barnet · Asking £25,250 · £26,000 a year", leaving out what the paste
    /// did not carry.
    public let detailsText: String
    public let isInjured: Bool
    /// How he would stand today at the slot he is listed under; the engine's sentence that he can play no slot when
    /// he has none.
    public let todayLines: [String]
    public let laterLines: [String]
    /// "Injury Proneness 16".
    public let cautions: [String]
    /// Each other slot he can play, in the tactic's order, with its lines.
    public let otherSlots: [ScoutingOtherSlot]
    /// The engine's lines on his wage against what his tier is paid here, for the opened row: the lead naming his tier
    /// and slot, the range, his wage now and what it is against the range, and that what he would ask is not known.
    /// Empty when he can play no slot or the elevens for the tactic shown are not ready.
    public let wageLines: [String]
    /// The engine's sentence, on the closed row, when his wage now is over the most the club can offer one player, over
    /// his tier's share of the wage budget, or above anything his tier is paid; nil otherwise, when his wage is in
    /// another currency than the squads', or when he is paid nothing.
    public let wageCaution: String?

    /// The figure the All tab's list is ordered by, beside his name, in the engine's words: "+8.1 league points a
    /// season", "could reach about 93". nil on the four list tabs.
    public let figureText: String?

    init(id: PlayerID, name: String, age: Int, positions: String, club: String?, onLoan: String?, askingPrice: String?,
         wage: String, detailsText: String, isInjured: Bool, todayLines: [String], laterLines: [String],
         cautions: [String], otherSlots: [ScoutingOtherSlot], wageLines: [String] = [], wageCaution: String? = nil,
         figureText: String? = nil) {
        self.id = id; self.name = name; self.age = age; self.positions = positions; self.club = club
        self.onLoan = onLoan; self.askingPrice = askingPrice; self.wage = wage; self.detailsText = detailsText
        self.isInjured = isInjured; self.todayLines = todayLines; self.laterLines = laterLines
        self.cautions = cautions; self.otherSlots = otherSlots; self.wageLines = wageLines
        self.wageCaution = wageCaution; self.figureText = figureText
    }

    /// Stamped beside his name: injured, which changes nothing else.
    public var stamps: [StatusStamp] { isInjured ? [ElevensPresentation.injuredStamp] : [] }

    /// The lines the row shows, open or closed: everything but his other slots and his wage lines, which show while it
    /// is open; on a brief list (Others), while closed, only his first line today (and his cautions, which always
    /// show). The wage caution shows while the row is closed: open, the same sentence is among his wage lines.
    public func linesShown(isBrief: Bool, isOpen: Bool) -> ScoutingRowLines {
        let brief = isBrief && !isOpen
        return ScoutingRowLines(today: brief ? Array(todayLines.prefix(1)) : todayLines,
                                later: brief ? [] : laterLines, otherSlots: isOpen ? otherSlots : [],
                                wageCaution: isOpen ? nil : wageCaution, wage: isOpen ? wageLines : [])
    }

    /// Whether opening the row shows anything more: his other slots or his wage lines, and, on a brief list, where a
    /// closed row shows only his first line today and his cautions, the lines it leaves out.
    public func opens(isBrief: Bool) -> Bool {
        !otherSlots.isEmpty || !wageLines.isEmpty || (isBrief && (todayLines.count > 1 || !laterLines.isEmpty))
    }
}

/// One slot a candidate can play other than the one he is listed under: the engine's lines for it, drawn together.
public struct ScoutingOtherSlot: Identifiable, Equatable, Sendable {
    public var id: SlotID { slot }
    public let slot: SlotID
    /// His lines for today there, then one for later when he has a reach; each names the position.
    public let lines: [String]

    public init(slot: SlotID, lines: [String]) {
        self.slot = slot
        self.lines = lines
    }
}

/// The lines a candidate's row shows under his name, by label; an empty list shows no label.
public struct ScoutingRowLines: Equatable, Sendable {
    public let today: [String]
    public let later: [String]
    public let otherSlots: [ScoutingOtherSlot]
    /// The wage caution, drawn after the cautions in the caution style; nil while the row is open.
    public let wageCaution: String?
    /// The wage lines, after his other slots; empty while the row is closed.
    public let wage: [String]

    init(today: [String], later: [String], otherSlots: [ScoutingOtherSlot], wageCaution: String? = nil,
         wage: [String] = []) {
        self.today = today; self.later = later; self.otherSlots = otherSlots
        self.wageCaution = wageCaution; self.wage = wage
    }
}

/// One position group of a list: its heading, how many players it holds and their rows, best first.
public struct CandidateGroupRows: Identifiable, Equatable, Sendable {
    /// The engine's id of the group: the same on every list and after every paste.
    public let id: String
    /// "Left back · needs a better player", in the engine's words.
    public let heading: String
    /// How many players the group holds, beside its heading: "3".
    public let countText: String
    /// Every player of the group, in the engine's order.
    public let rows: [ScoutingCandidateRow]

    /// What the heading says to assistive technology: "Left back · needs a better player, 3 players".
    public var spokenHeading: String { "\(heading), \(ScoutingPresentation.players(rows.count))" }
}

/// Everything one of the four list tabs shows for the held players.
public struct CandidatesSheet: Equatable, Sendable {
    public let list: CandidateList
    /// "6 players read."
    public let readLine: String
    /// The players left out as already the owner's; nil for none.
    public let leftOutLine: String?
    /// The list's position groups in the engine's order, without empty ones.
    public let groups: [CandidateGroupRows]
    /// The engine's sentence when nobody is on the list, or nobody is left to judge at all; nil otherwise.
    public let emptyLine: String?
    /// A closed row shows only his first line today and his cautions: Others.
    public let isBrief: Bool
    /// The pasted players the owner has hidden, in paste order.
    public let hidden: [ScoutingHiddenRow]
    /// How well backed the candidates shown are, once for them all; nil for FM27 evidence or none shown.
    public let evidenceNote: String?
    /// The engine's sentence on what a wage range is, while any row has wage lines; nil otherwise.
    public let wageEvidenceNote: String?

    /// The evidence note's lines, the wage sentence last.
    public var evidenceLines: [String] { [evidenceNote, wageEvidenceNote].compactMap { $0 } }

    /// The line the hidden players are closed behind, "3 hidden players"; nil when none is hidden.
    public var hiddenLine: String? { hidden.isEmpty ? nil : ScoutingPresentation.hiddenLine(hidden.count) }

    /// Every row of the list, so every row can be opened at once.
    public var rowIDs: Set<PlayerID> { Set(groups.flatMap(\.rows).map(\.id)) }

    /// The list's groups, for "Collapse all" and "Expand all".
    public var groupIDs: [String] { groups.map(\.id) }
}

/// What a long list says where it stops, and the buttons that show more of it.
public struct ScoutingMore: Equatable, Sendable {
    /// "59 more players are not shown yet."
    public let line: String
    /// "Show 50 more", or "Show 9 more" when no more than that are left.
    public let moreButton: String
    /// "Show all"; nil when the other button already shows them all.
    public let allButton: String?
}

/// A position group as a list shows it: closed, open with all its rows, or open with the first of them where the list
/// stops.
public struct ShownCandidateGroup: Identifiable, Equatable, Sendable {
    public var id: String { group.id }
    public let group: CandidateGroupRows
    public let isOpen: Bool
    /// The rows built: none while closed.
    public let rows: [ScoutingCandidateRow]
}

extension CandidatesSheet {
    /// The list as far as `limit` rows, counted over the open groups in order (`isOpen`, by group id). A closed group
    /// builds no row and counts for nothing. Where the limit falls, the group it falls in shows its first rows and the
    /// groups after it are left out, headings and all, until more are shown; `more` says how many rows wait, nil when
    /// none does.
    public func shown(limit: Int, isOpen: (String) -> Bool) -> (groups: [ShownCandidateGroup], more: ScoutingMore?) {
        var shown: [ShownCandidateGroup] = []
        var left = limit
        var waiting = 0
        var isCut = false
        for group in groups {
            let open = isOpen(group.id)
            if isCut {
                if open { waiting += group.rows.count }
                continue
            }
            guard open else {
                shown.append(ShownCandidateGroup(group: group, isOpen: false, rows: []))
                continue
            }
            let take = min(group.rows.count, left)
            if take < group.rows.count {
                isCut = true
                waiting += group.rows.count - take
                if take == 0 { continue }
            }
            left -= take
            shown.append(ShownCandidateGroup(group: group, isOpen: true, rows: Array(group.rows.prefix(take))))
        }
        return (shown, ScoutingPresentation.more(waiting: waiting))
    }
}

extension AllCandidatesSheet {
    /// The list's first `limit` rows, and what it says of the rest; nil when every row is shown.
    public func shown(limit: Int) -> (rows: [ScoutingCandidateRow], more: ScoutingMore?) {
        guard rows.count > limit else { return (rows, nil) }
        return (Array(rows.prefix(limit)), ScoutingPresentation.more(waiting: rows.count - limit))
    }
}

/// Everything the All tab shows for the held players: every candidate in one list, in the order chosen.
public struct AllCandidatesSheet: Equatable, Sendable {
    /// "6 players read."
    public let readLine: String
    /// The players left out as already the owner's; nil for none.
    public let leftOutLine: String?
    /// Every row in the engine's order, each with the figure it is ordered by; without the players the switch hides.
    public let rows: [ScoutingCandidateRow]
    /// The engine's sentence saying how many players the switch hides, while it hides some and rows are left.
    public let outsidersLine: String?
    /// The engine's sentence when there is no row: nobody is left to judge, or the switch hides everyone.
    public let emptyLine: String?
    /// The pasted players the owner has hidden, in paste order.
    public let hidden: [ScoutingHiddenRow]
    /// How well backed the candidates shown are; nil for FM27 evidence or none shown.
    public let evidenceNote: String?
    /// The engine's sentence on what a wage range is, while any row has wage lines; nil otherwise.
    public let wageEvidenceNote: String?

    /// The evidence note's lines, the wage sentence last.
    public var evidenceLines: [String] { [evidenceNote, wageEvidenceNote].compactMap { $0 } }

    /// The line the hidden players are closed behind, "3 hidden players"; nil when none is hidden.
    public var hiddenLine: String? { hidden.isEmpty ? nil : ScoutingPresentation.hiddenLine(hidden.count) }

    /// A closed row shows only his first line today and his cautions, under his name and the figure the list is
    /// ordered by: the list is of everyone pasted, to be read down, and a row opens to the rest.
    public var isBrief: Bool { true }
}

/// One hidden player, as the hidden list shows him: his name and what the paste says of him. Nothing of his judgement,
/// since a hidden player is not judged.
public struct ScoutingHiddenRow: Identifiable, Equatable, Sendable {
    /// His key as pasted.
    public let id: PlayerID
    public let name: String
    /// As a candidate's row has it (`ScoutingPresentation.details`).
    public let detailsText: String
}

/// What a pasted player's wage is set beside: what the whole squad's elevens for the tactic shown are paid, by tier
/// (`WageRange.tierWages`), the club's three figures, how the squads write money, and the parameters.
public struct CandidateWageBasis: Sendable {
    public let wages: [WageTier: [PlayerWage]]
    public let limits: WageLimits
    public let money: MoneyStyle
    public let parameters: EngineParameters
}

/// What the Scouting screen shows, in the engine's words; Core holds only the labels.
public enum ScoutingPresentation {
    /// How many rows a list builds at first, and how many more each "Show … more" adds. Every row of a list is built
    /// whether or not it is in sight (a lazy stack is not used: see the app's rules), and 500 of them took over three
    /// seconds to draw; fifty take about a quarter of one.
    public static let rowsShownAtFirst = 50

    /// What a list says where it stops with `waiting` rows not built; nil for none.
    static func more(waiting: Int) -> ScoutingMore? {
        guard waiting > 0 else { return nil }
        return ScoutingMore(line: "\(waiting) more \(waiting == 1 ? "player is" : "players are") not shown yet.",
                            moreButton: "Show \(min(waiting, rowsShownAtFirst)) more",
                            allButton: waiting > rowsShownAtFirst ? "Show all" : nil)
    }

    public static let pasteButton = "Paste players"
    public static let clearButton = "Clear"
    /// On a candidate's row, and on a hidden player's.
    public static let hideButton = "Hide"
    public static let showAgainButton = "Show again"
    /// Over the line the hidden players are closed behind, so they do not read as part of the rest above them.
    public static let hiddenHeading = "Hidden"
    /// Before the All tab's two orders, whose names are the engine's.
    public static let orderLabel = "Order by"
    /// The All tab's switch.
    public static let hideOutsidersLabel = "Hide players who would make neither eleven"

    /// The All tab's two orders, in the engine's words.
    public static var orderChoices: [(order: CandidateOrder, title: String)] {
        CandidateOrder.allCases.map { ($0, AdvisorText.name($0)) }
    }

    /// The two buttons that close and open every position group of the tab shown.
    public static let collapseAllButton = "Collapse all"
    public static let expandAllButton = "Expand all"
    public static let nothingPasted = "Copy the rows of a search or a shortlist in FMRTE, then paste them here."
    public static let fineHeading = "Fine"
    public static let betterPlayersHeading = AdvisorText.betterPlayersHeading
    public static let moreDepthHeading = AdvisorText.moreDepthHeading
    /// The labels before a candidate's lines.
    public static let todayLabel = AdvisorText.todayLabel
    public static let laterLabel = AdvisorText.laterLabel
    public static let otherSlotsLabel = "Other slots"
    public static let cautionsLabel = "Cautions"
    /// Before a candidate's wage lines in the opened row.
    public static let wageLabel = "Wage"
    /// Above the engine's sentences when the needs or the candidates for the tactic shown cannot be worked out.
    public static let failedLead = "Scouting cannot be worked out for this tactic."

    /// "Age 19".
    public static func ageText(_ age: Int) -> String { "Age \(age)" }

    /// "6 players", "1 player".
    public static func players(_ count: Int) -> String { "\(count) \(count == 1 ? "player" : "players")" }

    /// A tab's title: "First XI 3" for a list while players are held and judged; the plain title otherwise, and for
    /// the needs.
    public static func tabTitle(_ view: ScoutingView, report: CandidatesReport?) -> String {
        guard let report else { return view.title }
        switch view {
        case .needs: return view.title
        case .all: return "\(view.title) \(report.candidates.count)"
        case .firstEleven, .secondEleven, .futureStarter, .others:
            return view.list.map { "\(view.title) \(report.count(on: $0))" } ?? view.title
        }
    }

    /// What VoiceOver says for a row's "Hide", so the button names the player it acts on: "Hide Brad Walker".
    public static func hideLabel(_ name: String) -> String { "Hide \(name)" }

    /// What VoiceOver says for a hidden player's "Show again": "Show Brad Walker again".
    public static func showAgainLabel(_ name: String) -> String { "Show \(name) again" }

    /// "3 hidden players", "1 hidden player".
    public static func hiddenLine(_ count: Int) -> String { "\(count) hidden \(count == 1 ? "player" : "players")" }

    /// "CA 78 · PA 82": his current and potential ability as pasted, in the owner's words for them.
    public static func abilityText(current: Int, potential: Int) -> String { "CA \(current) · PA \(potential)" }

    /// What the paste says of a player, on one line: his age, positions and two abilities, then his club, where he is
    /// on loan and his asking price when the paste carried them, then his wage, in the paste's currency and period.
    public static func details(of player: Player, money: MoneyStyle) -> String {
        let carried = [AdvisorText.club(of: player), player.loanedTo.map(AdvisorText.onLoan(at:)),
                       player.askingPrice.map { AdvisorText.askingPrice($0, money) }].compactMap { $0 }
        return ([ageText(player.age), player.positionsText,
                 abilityText(current: player.currentAbility, potential: player.potentialAbility)]
                + carried + [Display.wage(perWeek: player.wagePerWeek, money)]).joined(separator: " · ")
    }

    /// What a click on a position group's heading, or on the hidden players' line, does.
    public static func groupHelp(_ isOpen: Bool) -> String { isOpen ? "Hide them" : "Show them" }

    /// What a click on a candidate's name does: his other slots and his wage lines show while it is open.
    public static func rowHelp(_ isOpen: Bool) -> String { isOpen ? "Show less" : "Show more" }

    public static func needsSheet(_ needs: ScoutingNeeds, parameters: EngineParameters) -> NeedsSheet {
        NeedsSheet(
            goingLine: AdvisorText.countedAsGoing(needs.going),
            betterPlayers: needs.betterPlayers.map { need in
                NeedRow(slot: need.slot, lines: AdvisorText.betterPlayerLines(need), isEased: need.easedBy != nil)
            },
            moreDepth: needs.moreDepth.map { need in
                NeedRow(slot: need.depth.slot, lines: AdvisorText.depthNeedLines(need, parameters: parameters),
                        isEased: false)
            },
            fine: needs.fine,
            evidenceNote: AdvisorText.note(for: needs.basis))
    }

    /// One list's sheet for the held players: `pasted` is how many players the paste held, and `money` how it wrote
    /// money. With `wages`, each row carries his wage set beside what his tier is paid; without, none does.
    public static func candidatesSheet(_ report: CandidatesReport, list: CandidateList, pasted: Int,
                                       money: MoneyStyle, wages: CandidateWageBasis? = nil) -> CandidatesSheet {
        let groups = report.groups(for: list).map { group in
            CandidateGroupRows(id: group.id, heading: AdvisorText.heading(group), countText: "\(group.candidates.count)",
                               rows: group.candidates.map { row($0, on: list, money: money, wages: wages) })
        }
        let hidden = report.hidden.map {
            ScoutingHiddenRow(id: $0.id, name: $0.name, detailsText: details(of: $0, money: money))
        }
        let anyWage = groups.contains { group in group.rows.contains { !$0.wageLines.isEmpty } }
        let isBrief: Bool
        switch list {
        case .firstEleven, .secondEleven, .futureStarter: isBrief = false
        case .others: isBrief = true
        }
        // With nobody judged at all (each pasted player is the owner's or hidden) no list has anyone, and every tab
        // says that; otherwise a list with nobody says who is missing from it.
        let emptyLine = report.candidates.isEmpty ? AdvisorText.nobodyToJudge
            : groups.isEmpty ? AdvisorText.nobody(on: list) : nil
        return CandidatesSheet(list: list, readLine: AdvisorText.playersRead(pasted),
                               leftOutLine: AdvisorText.leftOutAlreadyYours(report.leftOut), groups: groups,
                               emptyLine: emptyLine, isBrief: isBrief,
                               hidden: hidden, evidenceNote: groups.isEmpty ? nil : report.basis.flatMap(AdvisorText.note(for:)),
                               wageEvidenceNote: anyWage ? AdvisorText.wageEvidenceSentence : nil)
    }

    /// The All tab's sheet for the held players: every candidate in the engine's `order`, each row with the figure it
    /// is ordered by and his lines at the slot the engine shows him at; without those who would make neither eleven
    /// when `hidingOutsiders`.
    public static func allSheet(_ report: CandidatesReport, order: CandidateOrder, hidingOutsiders: Bool, pasted: Int,
                                money: MoneyStyle, wages: CandidateWageBasis? = nil) -> AllCandidatesSheet {
        let rows = report.everyone(orderedBy: order, hidingOutsiders: hidingOutsiders).map { listed -> ScoutingCandidateRow in
            let figure: String
            switch order {
            case .leaguePoints: figure = AdvisorText.leaguePointsFigure(listed.candidate.bestLeaguePoints?.points)
            case .reach: figure = AdvisorText.reachFigure(listed.candidate)
            }
            return row(listed, todayLines: listed.slot.map { AdvisorText.todayLines($0, of: listed.candidate) },
                       figure: figure, money: money, wages: wages)
        }
        let hidden = report.hidden.map {
            ScoutingHiddenRow(id: $0.id, name: $0.name, detailsText: details(of: $0, money: money))
        }
        let outsiders = report.outsiderCount
        let emptyLine = report.candidates.isEmpty ? AdvisorText.nobodyToJudge
            : rows.isEmpty ? AdvisorText.nobodyMakesAnEleven : nil
        let anyWage = rows.contains { !$0.wageLines.isEmpty }
        return AllCandidatesSheet(
            readLine: AdvisorText.playersRead(pasted), leftOutLine: AdvisorText.leftOutAlreadyYours(report.leftOut),
            rows: rows,
            outsidersLine: hidingOutsiders && outsiders > 0 && !rows.isEmpty ? AdvisorText.outsidersHidden(outsiders) : nil,
            emptyLine: emptyLine, hidden: hidden,
            evidenceNote: rows.isEmpty ? nil : report.basis.flatMap(AdvisorText.note(for:)),
            wageEvidenceNote: anyWage ? AdvisorText.wageEvidenceSentence : nil)
    }

    /// His wage lines and the closed row's caution (`ScoutingCandidateRow.wageLines` and `wageCaution`): his best
    /// level's tier at its slot, with the range in the squads' money style; his wage now set beside it only when the
    /// paste's currency is the squads'. Nothing without `basis`, for a player who can play no slot, or while the
    /// parameters have problems, which the advice reports itself.
    static func wageLines(_ candidate: LineupEngine.Candidate, pasteMoney: MoneyStyle,
                          basis: CandidateWageBasis?) -> (lines: [String], caution: String?) {
        guard let basis,
              let found = try? WageRange.candidateGuide(candidate, wages: basis.wages, limits: basis.limits,
                                                        parameters: basis.parameters) else { return ([], nil) }
        let money = basis.money
        var lines = [AdvisorText.candidateWageLead(level: found.level, slot: found.slot)]
            + AdvisorText.wageGuideLines(found.guide, money: money)
        var caution: String?
        if pasteMoney.symbol == money.symbol {
            // A candidate's wage is kept by the week, so a paste in another period is compared as it is.
            let wage = candidate.player.wagePerWeek
            lines.append(AdvisorText.candidatePresentWage(perWeek: wage, money: money))
            if wage > 0 {
                let verdicts = WageRange.verdict(figurePerWeek: wage, guide: found.guide, presentWagePerWeek: nil)
                func line(_ verdict: WageVerdict) -> String {
                    AdvisorText.wageVerdictLine(verdict, figure: .presentWage, guide: found.guide, money: money)
                }
                lines += verdicts.map(line)
                caution = WageRange.caution(in: verdicts).map(line)
            }
        } else {
            lines.append(AdvisorText.candidateWageOtherCurrency)
        }
        lines.append(AdvisorText.candidateAskNotKnown)
        return (lines, caution)
    }

    /// His row on `list`: his lines for today and for later at the slot he is listed under there, and every other
    /// slot he can play behind the opened row.
    static func row(_ listed: ListedCandidate, on list: CandidateList, money: MoneyStyle,
                    wages: CandidateWageBasis? = nil) -> ScoutingCandidateRow {
        row(listed, todayLines: listed.slot.map { AdvisorText.todayLines($0, on: list) }, figure: nil, money: money,
            wages: wages)
    }

    /// His row with the lines given for today (nil: he can play no slot, and the engine's sentence says so), his
    /// lines for later at the slot he is shown at, every other slot behind the opened row, and `figure` beside his name.
    static func row(_ listed: ListedCandidate, todayLines: [String]?, figure: String?, money: MoneyStyle,
                    wages: CandidateWageBasis?) -> ScoutingCandidateRow {
        let candidate = listed.candidate, player = candidate.player
        let wage = wageLines(candidate, pasteMoney: money, basis: wages)
        return ScoutingCandidateRow(
            id: candidate.id, name: player.name, age: player.age, positions: player.positionsText,
            club: AdvisorText.club(of: player), onLoan: player.loanedTo.map(AdvisorText.onLoan(at:)),
            askingPrice: player.askingPrice.map { AdvisorText.askingPrice($0, money) },
            wage: Display.wage(perWeek: player.wagePerWeek, money), detailsText: details(of: player, money: money),
            isInjured: player.isInjured,
            todayLines: todayLines ?? [AdvisorText.playsNoSlot],
            laterLines: AdvisorText.laterLines(candidate, at: listed.slot),
            cautions: candidate.cautions.map(AdvisorText.caution),
            otherSlots: candidate.otherSlotsShown(besides: listed.slot?.slot).map {
                ScoutingOtherSlot(slot: $0.slot, lines: AdvisorText.otherSlotLines($0))
            },
            wageLines: wage.lines, wageCaution: wage.caution, figureText: figure)
    }
}
