import Foundation
import LineupEngine

/// The parts of the player panel, in the order it shows them.
public enum PanelSectionKind: CaseIterable, Hashable, Sendable {
    case development, selling, contract, training, mentoring, matchDay

    public var title: String {
        switch self {
        case .development: "Development"
        case .selling: "Selling and loans"
        case .contract: "Contract"
        case .training: "Training"
        case .mentoring: "Mentoring"
        case .matchDay: "Match day"
        }
    }
}

/// Where a block's link leads, set so the screen opens on him: his squad on Mentoring, the eleven he is in, his first
/// slot on Depth, his row open on Player Removal.
public struct PanelLink: Equatable, Sendable {
    public let tab: AreaTab
    /// The tab's name: "Player Removal".
    public let title: String
    public let squad: Squad?
    public let eleven: ElevensView?
    public let slot: SlotID?
    public let opensRemovalRow: Bool

    /// The link's words: "Player Removal ›".
    public var buttonTitle: String { "\(title) ›" }

    init(_ tab: AreaTab, squad: Squad? = nil, eleven: ElevensView? = nil, slot: SlotID? = nil,
         opensRemovalRow: Bool = false) {
        self.tab = tab; title = tab.title; self.squad = squad; self.eleven = eleven; self.slot = slot
        self.opensRemovalRow = opensRemovalRow
    }
}

/// One thing a screen says about him: a title, a stamp, the screen's sentences as written, and the evidence note.
public struct PanelBlock: Equatable, Identifiable, Sendable {
    public let id: String
    public let title: String?
    public let stamp: StatusStamp?
    public let lines: [String]
    /// In brackets: "(this tool's estimate)"; nil for FM27 evidence.
    public let note: String?
    public let link: PanelLink?
}

public struct PanelSection: Equatable, Identifiable, Sendable {
    public var id: PanelSectionKind { kind }
    public let kind: PanelSectionKind
    /// The kind's title; Match day's names the primary tactic: "Match day · Sample 4-2-3-1".
    public let heading: String
    public let blocks: [PanelBlock]
}

/// The top of the panel: what the squad table shows of him, and his salary and contract when Player Removal has them.
public struct PanelHead: Equatable, Sendable {
    public let name: String
    /// "24 · First team · D C, DM".
    public let detailLine: String
    public let abilityText: String
    public let potentialText: String
    public let conditionMeter: Meter
    public let conditionText: String
    public let sharpnessMeter: Meter
    public let sharpnessText: String
    public let jadednessText: String
    public let stamps: [StatusStamp]
    public let factsLine: String?
}

/// Everything the app advises about one player, taken from the rows each screen builds, so it says what they say.
public struct PlayerPanel: Equatable, Sendable {
    public let player: PlayerID
    public let head: PanelHead
    /// Development first, always; then the others in `PanelSectionKind`'s order, each left out when it has nothing for
    /// him. While the advice is not ready, Selling and loans says why and Contract, Training and Match day, which rest
    /// on the same advice, are left out rather than say it again.
    public let sections: [PanelSection]
}

public enum PlayerPanelPresentation {
    /// The label before his level in the hierarchy: "Hierarchy: Team Leader".
    public static let hierarchyLabel = "Hierarchy"
    /// The close button's name; Esc closes the panel too.
    public static let closeTitle = "Close"
    /// The block's title for his individual training.
    public static let individualTitle = "Individual training"
    /// The block's title for his ability record.
    public static let recordTitle = "Ability"
    /// The block's title for the holiday line.
    public static let holidayTitle = "Holiday"
    public static let offersTitle = "Offers"
    public static let depthTitle = "Depth"
    public static let restTitle = "Rest"
    /// The block's title for his line from the Loan record.
    public static let loanRecordTitle = "Loan record"
    /// How the panel is named to assistive technology: "Advice for Jack Smith".
    public static func accessibilityLabel(_ name: String) -> String { "Advice for \(name)" }
}

extension AppModel {
    /// The panel for the player the navigation has chosen; nil when none is, or he is in no squad held, which closes
    /// the panel. It only reads: a stale choice is harmless and is replaced at the next click.
    public func panelPlayer(_ navigation: Navigation) -> PlayerPanel? {
        navigation.squadSelection.flatMap(playerPanel(for:))
    }

    /// Whether the panel is open: a player is chosen and is in a squad held. Cheap, so the Squad screen can decide its
    /// table's width without building the panel, which the panel's own view does.
    public func panelIsOpen(_ navigation: Navigation) -> Bool {
        guard let chosen = navigation.squadSelection else { return false }
        return squad.book.allPlayers.contains { $0.id == chosen }
    }

    /// Follows a panel link with the Player Removal rows it may open one of.
    public func follow(_ link: PanelLink, in navigation: Navigation) {
        let rows = AdvicePresentation.report(adviceState).map { removalSheet($0).rows } ?? []
        navigation.follow(link, rows: rows)
    }

    /// The panel for the player; nil when he is in no squad held.
    public func playerPanel(for player: PlayerID) -> PlayerPanel? {
        guard let row = squadRows(in: nil, matching: "").first(where: { $0.id == player }),
              let held = squad.book.allPlayers.first(where: { $0.id == player }) else { return nil }
        let report = AdvicePresentation.report(adviceState)
        let removal = report.map(removalSheet)
        let facts = removal?.rows.first { $0.id == player }?.facts?.moneyLine
        let head = PanelHead(
            name: row.name, detailLine: "\(row.age) · \(row.squadName) · \(row.positions)",
            abilityText: String(row.currentAbility), potentialText: String(row.potentialAbility),
            conditionMeter: row.conditionMeter, conditionText: row.conditionText, sharpnessMeter: row.sharpnessMeter,
            sharpnessText: row.sharpnessText, jadednessText: row.jadednessText, stamps: row.stamps, factsLine: facts)

        var sections = [PanelSection(kind: .development, heading: PanelSectionKind.development.title,
                                     blocks: developmentBlocks(held, removal: removal))]
        func add(_ kind: PanelSectionKind, _ blocks: [PanelBlock], heading: String? = nil) {
            if !blocks.isEmpty { sections.append(PanelSection(kind: kind, heading: heading ?? kind.title, blocks: blocks)) }
        }
        if let report, let removal {
            add(.selling, sellingBlocks(player, report: report, removal: removal))
            add(.contract, contractBlocks(player))
            add(.training, trainingBlocks(player))
            add(.mentoring, mentoringBlocks(held))
            let tactic = primaryTactic.map { "\(PanelSectionKind.matchDay.title) · \($0.tactic.name)" }
            add(.matchDay, matchDayBlocks(player, report: report), heading: tactic)
        } else {
            add(.selling, notReadyBlocks(adviceState))
            add(.mentoring, mentoringBlocks(held))
        }
        return PlayerPanel(player: player, head: head, sections: sections)
    }

    // MARK: Development

    private func developmentBlocks(_ player: Player, removal: RemovalSheet?) -> [PanelBlock] {
        developmentRecordBlocks(player, removal: removal) + loanRecordBlocks(player.id)
    }

    /// His line from the Loan record, once it has been read, when he has loan months in it, linking to his months there.
    private func loanRecordBlocks(_ player: PlayerID) -> [PanelBlock] {
        guard case .ready(let report) = loanRecordState,
              let line = report.players.first(where: { $0.player == player }).flatMap(AdvisorText.loanRecordPanelLine)
        else { return [] }
        return [PanelBlock(id: "loanRecord", title: PlayerPanelPresentation.loanRecordTitle, stamp: nil, lines: [line],
                           note: nil, link: PanelLink(.loanRecord))]
    }

    private func developmentRecordBlocks(_ player: Player, removal: RemovalSheet?) -> [PanelBlock] {
        let record: PanelBlock
        if case .stalled(let stall)? = growthContext.trends[player.id] {
            record = PanelBlock(id: "record", title: PlayerPanelPresentation.recordTitle, stamp: nil,
                                lines: [AdvisorText.stallLine(stall)], note: nil, link: nil)
        } else {
            let found = Growth.abilityRecord(of: player, readings: fitness.readings[player.id] ?? [],
                                             asOf: planStartDay ?? settings.currentDate, parameters: planParameters)
            record = PanelBlock(id: "record", title: PlayerPanelPresentation.recordTitle, stamp: nil,
                                lines: [AdvisorText.abilityRecordLine(found)],
                                note: AdvisorText.note(for: found.basis).map { "(\($0))" }, link: nil)
        }
        guard let young = removal?.young.first(where: { $0.id == player.id }) else { return [record] }
        // The young block's working already ends with the stall line, so it is not said twice.
        let stalled = if case .stalled? = growthContext.trends[player.id] { true } else { false }
        return (stalled ? [] : [record]) + [PanelBlock(id: "young", title: Self.title(young.actionText, unless: young.stamp),
                                   stamp: young.stamp, lines: young.lines, note: nil,
                                   link: PanelLink(.removal, opensRemovalRow: true))]
    }

    // MARK: Selling and loans

    private func sellingBlocks(_ player: PlayerID, report: AdvisorsReport, removal: RemovalSheet) -> [PanelBlock] {
        var blocks: [PanelBlock] = []
        if let row = removal.rows.first(where: { $0.id == player }) {
            let lines = [ "\(RemovalPresentation.scoreLabel) \(row.scoreText)", row.whyText]
                + row.reasons.map(\.spokenText) + [row.costsText] + [row.markText, row.replaceFirstText].compactMap { $0 }
            blocks.append(PanelBlock(id: "removal", title: Self.title(row.actionText, unless: row.stamp),
                                     stamp: row.stamp, lines: lines,
                                     note: row.noteText, link: PanelLink(.removal, opensRemovalRow: true)))
        } else if let loan = removal.loans.first(where: { $0.id == player }) {
            let lines = ["\(RemovalPresentation.scoreLabel) \(loan.scoreText)"] + loan.reasons.map(\.spokenText)
                + [loan.replaceFirstText].compactMap { $0 }
            blocks.append(PanelBlock(id: "removal", title: RemovalPresentation.loansHeading, stamp: loan.stamp,
                                     lines: lines, note: loan.noteText, link: PanelLink(.removal)))
        }
        let loans = loansSheet(report)
        if let (section, row) = loans.sections.lazy.compactMap({ section in
            section.rows.first { $0.player == player }.map { (section, $0) } }).first {
            blocks.append(PanelBlock(id: "loans", title: section.heading, stamp: nil, lines: row.lines, note: nil,
                                     link: PanelLink(.loans)))
        } else if let skipped = report.removal.loanOut.notConsidered.first(where: { $0.player == player }) {
            blocks.append(PanelBlock(id: "loans", title: LoansPresentation.notConsideredHeading, stamp: nil,
                                     lines: [NotConsideredGroup(skipped.reason).label], note: nil, link: PanelLink(.loans)))
        }
        let offers = offersSheet(clubs: [:])
        if let block = (offers.toSell + offers.toLoanOut).first(where: { $0.id == player }) {
            let terms = block.needsValue.map { [$0] } ?? block.general?.lines ?? []
            blocks.append(PanelBlock(id: "offers", title: PlayerPanelPresentation.offersTitle, stamp: nil,
                                     lines: terms + block.deals.map(\.heading), note: nil, link: PanelLink(.offers)))
        }
        return blocks
    }

    // MARK: Contract

    private func contractBlocks(_ player: PlayerID) -> [PanelBlock] {
        switch contractsSheet {
        case .notReady(let state):
            return notReadyBlocks(state, link: PanelLink(.contracts))
        case .failed(let lines):
            return [PanelBlock(id: "contract", title: nil, stamp: nil, lines: lines, note: nil, link: PanelLink(.contracts))]
        case .ready(let sheet):
            let parts: [(String?, [ContractRow])] = [(nil, sheet.rows),
                                                     (ContractsPresentation.notRecommendedHeading, sheet.notRecommended),
                                                     (ContractsPresentation.notRenewingHeading, sheet.dismissed)]
            for (title, rows) in parts {
                guard let row = rows.first(where: { $0.id == player }) else { continue }
                let lines = [row.standingLine] + [row.timingLine, row.worthLine, row.resultsLine].compactMap { $0 }
                    + row.tierRollLines + row.reasonLines + [row.replaceFirstText, row.wantedLine, row.cautionVerdictLine]
                        .compactMap { $0 } + row.verdictLines
                return [PanelBlock(id: "contract", title: title, stamp: nil, lines: lines, note: nil,
                                   link: PanelLink(.contracts))]
            }
            return []
        }
    }

    // MARK: Training

    private func trainingBlocks(_ player: PlayerID) -> [PanelBlock] {
        var blocks: [PanelBlock] = []
        let link = PanelLink(.retraining)
        if case .notReady(let state) = retrainingOptions { blocks += notReadyBlocks(state, link: link) }
        if case .failed(let lines) = retrainingOptions {
            blocks.append(PanelBlock(id: "retraining", title: nil, stamp: nil, lines: lines, note: nil, link: link))
        }
        for part in trainingParts {
            switch part {
            case .recommended(let cards, _):
                for card in cards where card.choice.player == player {
                    let lines = [card.headline] + [card.coversText].compactMap { $0 }
                        + ["\(TrainingPresentation.familiarityLabel) \(card.familiarityText)"]
                        + card.reasons.map(\.text) + card.cautions
                    blocks.append(PanelBlock(id: "recommended-\(card.choice.position)", title: part.heading, stamp: nil,
                                             lines: lines, note: card.noteText, link: link))
                }
            case .underWay(let rows):
                for row in rows where row.choice.player == player {
                    let lines = [row.positionText, row.acceptedText]
                        + [row.progressText, row.notNeededText, row.leavingText].compactMap { $0 }
                    blocks.append(PanelBlock(id: "underway-\(row.choice.position)", title: part.heading,
                                             stamp: row.departedStamp, lines: lines, note: nil, link: link))
                }
            case .everyPlayer(let table):
                for row in table.groups.flatMap(\.rows) where row.id == player {
                    let prefix = "\(row.name), "
                    let lines = row.cells.compactMap { $0 }.map {
                        $0.spokenText.hasPrefix(prefix) ? String($0.spokenText.dropFirst(prefix.count)) : $0.spokenText
                    }
                    blocks.append(PanelBlock(id: "every", title: part.heading, stamp: nil, lines: lines, note: nil,
                                             link: link))
                }
            case .recruit, .turnedDown:
                break
            }
        }
        let individual = PanelLink(.individual)
        switch individualTraining {
        case .notReady(let state):
            if case .notReady = retrainingOptions {} else { blocks += notReadyBlocks(state, link: individual) }
        case .failed(let lines):
            blocks.append(PanelBlock(id: "individual", title: PlayerPanelPresentation.individualTitle, stamp: nil,
                                     lines: lines, note: nil, link: individual))
        case .ready(let report):
            let list = IndividualTrainingPresentation.list(report, set: training.individualSet,
                                                           movedOn: training.individualFocusesMovedOn,
                                                           offeredAgain: training.individualFocusesOfferedAgain)
            if let row = list.groups.flatMap(\.rows).first(where: { $0.id == player }) {
                let lines = ["\(IndividualTrainingPresentation.focusLabel) \(row.focus)",
                             "\(IndividualTrainingPresentation.ipLabel) \(row.ipRole)",
                             "\(IndividualTrainingPresentation.oopLabel) \(row.oopRole)"]
                    + [row.worthMost, row.judgedAt, row.changed].compactMap { $0 } + row.offeredAgain
                blocks.append(PanelBlock(id: "individual", title: PlayerPanelPresentation.individualTitle, stamp: nil,
                                         lines: lines, note: nil, link: individual))
            } else if let hidden = list.hidden.first(where: { $0.id == player }) {
                blocks.append(PanelBlock(id: "individual", title: PlayerPanelPresentation.individualTitle, stamp: nil,
                                         lines: [hidden.settingsText] + [hidden.setOnText].compactMap { $0 }, note: nil,
                                         link: individual))
            }
        }
        return blocks
    }

    // MARK: Mentoring

    private func mentoringBlocks(_ player: Player) -> [PanelBlock] {
        let squad = player.squad
        let link = PanelLink(.mentoring, squad: squad)
        let sheet = mentoringSheet(for: squad)
        if let notReady = sheet.notReady {
            return [PanelBlock(id: "mentoring", title: nil, stamp: nil, lines: [notReady], note: nil, link: link)]
        }
        var blocks: [PanelBlock] = []
        if !sheet.failures.isEmpty {
            blocks.append(PanelBlock(id: "mentoring", title: nil, stamp: nil, lines: sheet.failures, note: nil, link: link))
        }
        if let needs = sheet.needsHierarchyText {
            blocks.append(PanelBlock(id: "hierarchy", title: nil, stamp: nil, lines: [needs], note: nil, link: link))
        } else {
            let standing = mentoring.dynamics(for: squad)[player.id]?.standing ?? .others
            blocks.append(PanelBlock(id: "hierarchy", title: nil, stamp: nil,
                                     lines: ["\(PlayerPanelPresentation.hierarchyLabel): \(AdvisorText.name(standing))"],
                                     note: nil, link: link))
        }
        let arrow = { (line: ArrowLine) in "\(line.titleText) \(line.strengthText): \(line.detailText)" }
        for card in sheet.yours where card.members.contains(where: { $0.id == player.id }) {
            blocks.append(PanelBlock(id: "group-\(card.id)", title: card.titleText, stamp: nil,
                                     lines: [card.sinceText] + card.noticeTexts + card.arrows.map(arrow) + card.warnings,
                                     note: card.noteText, link: link))
        }
        for card in sheet.suggested where card.suggestion.members.contains(where: { $0.player == player.id }) {
            blocks.append(PanelBlock(id: "suggested-\(card.id)", title: card.titleText, stamp: nil,
                                     lines: card.arrows.map(arrow) + card.cautions, note: nil, link: link))
        }
        return blocks
    }

    // MARK: Match day

    private func matchDayBlocks(_ player: PlayerID, report: AdvisorsReport) -> [PanelBlock] {
        var blocks: [PanelBlock] = []
        switch elevens(for: nil) {
        case .notReady(let state):
            blocks += notReadyBlocks(state, link: PanelLink(.elevens))
        case .failed(let lines):
            blocks.append(PanelBlock(id: "elevens", title: nil, stamp: nil, lines: lines, note: nil,
                                     link: PanelLink(.elevens)))
        case .ready(let elevens, let depth):
            for (eleven, view) in [(Eleven.first, ElevensView.first), (.second, .second)] {
                guard let row = elevenSheet(eleven, report: elevens, depth: depth).rows.first(where: { $0.player == player })
                else { continue }
                let figures = [row.abilityText.map { "CA \($0)" }, row.ratingText].compactMap { $0 }
                let lines = [row.placeLine] + (figures.isEmpty ? [] : [figures.joined(separator: " · ")])
                    + [row.familiarityText].compactMap { $0 } + row.stamps.map(\.text)
                blocks.append(PanelBlock(id: "eleven-\(view.title)", title: view.title, stamp: nil, lines: lines,
                                         note: nil, link: PanelLink(.elevens, eleven: view)))
            }
            var depthLines: [String] = []
            var firstSlot: SlotID?
            // Ranked among the options as the Depth screen lists them; one out on loan is under its own heading there.
            for slot in depth.slots.map(\.slot) {
                guard let detail = depthDetail(for: slot, in: depth) else { continue }
                let place: String, option: DepthOptionRow
                if let index = detail.options.firstIndex(where: { $0.player == player }) {
                    place = "\(index + 1) of \(detail.options.count)"
                    option = detail.options[index]
                } else if let loaned = detail.onLoan.first(where: { $0.player == player }) {
                    place = ElevensPresentation.onLoanHeading
                    option = loaned
                } else {
                    continue
                }
                if firstSlot == nil { firstSlot = slot }
                depthLines.append(["\(detail.title): \(place), \(option.ratingText)", option.belowShare,
                                   option.unavailable, option.alsoNeeded].compactMap { $0 }.joined(separator: " · "))
            }
            if let firstSlot {
                blocks.append(PanelBlock(id: "depth", title: PlayerPanelPresentation.depthTitle, stamp: nil,
                                         lines: depthLines, note: nil, link: PanelLink(.depth, slot: firstSlot)))
            }
        }
        if let row = restRows(report).first(where: { $0.id == player }) {
            let lines = [row.jadednessText] + [row.limitNotesText, row.clearText].compactMap { $0 }
                + row.reasons.map(\.text) + [row.planText].compactMap { $0 } + row.trendLines
                + [row.trendNoteText].compactMap { $0 }
            blocks.append(PanelBlock(id: "rest", title: Self.title(PlayerPanelPresentation.restTitle, unless: row.stamp),
                                     stamp: row.stamp, lines: lines,
                                     note: row.noteText, link: PanelLink(.rest)))
        }
        if let line = holidayLines[player] {
            blocks.append(PanelBlock(id: "holiday", title: PlayerPanelPresentation.holidayTitle, stamp: nil,
                                     lines: [line], note: nil, link: PanelLink(.rest)))
        }
        return blocks
    }

    // MARK: Not ready

    /// The advice's own sentence for why it is not ready, and its problems, as one block, with a link to the screen
    /// where it is put right (Tactics, or Players for want of a squad), else `link`.
    private func notReadyBlocks(_ state: AdviceState, link: PanelLink? = nil) -> [PanelBlock] {
        guard let notReady = AdvicePresentation.notReady(state) else { return [] }
        let fix = notReady.screen.flatMap { AreaTab.shown(screen: $0, elevensView: .first, trainingView: .retraining) }
        return [PanelBlock(id: "not-ready", title: nil, stamp: nil, lines: [notReady.message] + notReady.problems,
                           note: nil, link: fix.map { PanelLink($0) } ?? link)]
    }

    /// A block's title, left out where its stamp already says it: "Keep" beside a "Keep" stamp.
    private static func title(_ title: String, unless stamp: StatusStamp?) -> String? {
        title == stamp?.text ? nil : title
    }
}
