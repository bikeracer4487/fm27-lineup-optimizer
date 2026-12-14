import Foundation
import LineupEngine

/// The sample's Loan fit tab and its running loans sharing a club: a loan club made from the engine's first-team capture
/// taken with FMRTE's `Id` column, every man renamed and given another id so that none is taken for the owner's, and
/// weaker, as a club a level or two down would be. Never the owner's save.
extension SampleData {
    /// The loan club the Loan fit pictures paste: its league for 2026/27 is set in the sample (League Two), so the tab
    /// starts on it.
    public static let loanFitClub = "Wallingford"
    /// A club with no league set, for the picture with no league.
    public static let loanFitClubWithNoLeague = "Banbury United"
    /// How much lower each renamed man's CA is than in the capture.
    static let loanFitAbilityBelow = 12
    /// The capture's men as the loan club's: each renamed. Fernando Forestieri, far the best, is left out, so the club
    /// reads as one a level or two down.
    static let loanFitNames = [
        "Alfie Potter": "Callum Reeve", "Jonny Maxted": "Harry Lomas", "Darnell Johnson": "Reece Okoro",
        "Ludwig Francillette": "Tom Ashworth", "Matty Taylor": "Jordan Pike", "Tyrone Marsh": "Lewis Garner",
        "Josh Ashby": "Sam Whitlock", "Canice Carroll": "Ryan Dunmore", "Scott Pollock": "Ben Cartwright",
        "Dillon De Silva": "Kieran Mayo", "Ewan Clark": "Joel Farrant", "Dejan Tetek": "Nathan Brierley",
        "Zac McEachran": "Adam Kershaw", "Ellis Brown": "Luke Haddon", "Evan Humphries": "Ollie Prentice",
        "Deago Nelson": "Marcus Ebbs", "Keegan Bloom": "Danny Royle",
    ]
    /// First choice at left back, by a clear margin, at the club with a league and at the one without.
    public static let loanFitFirstName = "Evan Humphries"
    /// His verdict there: his own renamed copy, `loanFitAbilityBelow` weaker, would take his place.
    static var loanFitFirstVerdict: String {
        AdvisorText.loanFitPlace(.first(.defenderLeft, margin: loanFitAbilityBelow, replacedBy: "Ollie Prentice"))
    }
    /// Second choice in goal, behind the owner's own `loanFitLoaneeName`, pasted with the club in place of his copy. A
    /// goalkeeper, since an outfield loanee ahead of him would be placed at another of his positions, leaving the place
    /// to him (the design's rule: a player starting elsewhere does not count against him). Max Treml is on loan at
    /// Wallingford in the capture, so the owner is weighing whether he would start there.
    public static let loanFitSecondName = "Max Treml"
    public static let loanFitLoaneeName = "Jonny Maxted"
    /// Comfortable only on the flanks, so 3-5-2 plays no position of his.
    public static let loanFitNotComfortableName = "Brayden Daniel"

    /// The Loan fit pictures' states.
    public enum LoanFitSample: Sendable {
        /// The club typed and the player chosen, nothing pasted: the line saying what to paste.
        case nothingPasted
        /// The club's squad pasted, no player chosen: the line asking for one.
        case noPlayer
        case firstChoice
        /// With the owner's loanee in the squad.
        case secondChoice
        case noLeague
        /// At a club abroad: a reputation band chosen, its games not yet typed.
        case abroad
        /// The same with the league's games typed.
        case abroadWithGames
        /// In 3-5-2.
        case notComfortable
        /// The owner's own first team pasted: refused.
        case refused
    }

    /// The sample model with the Loan fit tab in `sample`'s state, read through the scripted clipboard. It fails when
    /// the engine's verdict is not the one the state is for, so a change to the engine cannot quietly change a picture.
    @MainActor public static func modelWithLoanFit(_ sample: LoanFitSample, repositoryRoot: URL) throws -> AppModel {
        let (model, input) = try build(repositoryRoot: repositoryRoot)
        func choose(_ name: String) throws {
            guard let player = model.players.first(where: { $0.name == name }) else {
                throw SampleDataError(description: "The sample has no player called \(name) for Loan fit.")
            }
            model.choosePlayerForLoanFit(player.id)
        }
        func paste(_ text: String, grids: String) throws {
            input.clipboard = text
            input.config = .data(try fixture("captures/\(grids)", under: repositoryRoot))
            model.pasteLoanFitSquad()
        }
        let club = try loanFitClubText(repositoryRoot: repositoryRoot, keeping: sample == .secondChoice
                                        ? [loanFitLoaneeName] : [])
        var expected: String?
        switch sample {
        case .nothingPasted:
            model.setLoanFitClubName(loanFitClub)
            try choose(loanFitFirstName)
        case .noPlayer:
            model.setLoanFitClubName(loanFitClub)
            try paste(club, grids: "first-team-with-id.grids.json")
        case .firstChoice:
            model.setLoanFitClubName(loanFitClub)
            try choose(loanFitFirstName)
            try paste(club, grids: "first-team-with-id.grids.json")
            expected = loanFitFirstVerdict
        case .secondChoice:
            model.setLoanFitClubName(loanFitClub)
            try choose(loanFitSecondName)
            try paste(club, grids: "first-team-with-id.grids.json")
            expected = "Likely second choice at goalkeeper"
        case .noLeague:
            model.setLoanFitClubName(loanFitClubWithNoLeague)
            try choose(loanFitFirstName)
            try paste(club, grids: "first-team-with-id.grids.json")
            expected = loanFitFirstVerdict
        case .abroad, .abroadWithGames:
            model.setLoanFitClubName(loanFitClubWithNoLeague)
            try choose(loanFitFirstName)
            try paste(club, grids: "first-team-with-id.grids.json")
            // The longest band's name, so the pictures show the menu holds it.
            model.chooseLoanFitLeague(ReputationBand.belowAverage.leagueName)
            if sample == .abroadWithGames { model.setLoanFitGames("34") }
            expected = loanFitFirstVerdict
        case .notComfortable:
            model.setLoanFitClubName(loanFitClub)
            try choose(loanFitNotComfortableName)
            try paste(club, grids: "first-team-with-id.grids.json")
            model.chooseLoanFitFormation("3-5-2")
            expected = AdvisorText.loanFitPlace(.notComfortable)
        case .refused:
            model.setLoanFitClubName(loanFitClub)
            try choose(loanFitFirstName)
            try paste(String(decoding: try fixture("captures/first-team.tsv", under: repositoryRoot), as: UTF8.self),
                      grids: "first-team.grids.json")
        }
        let sheet = LoanFitPresentation.sheet(model: model)
        if let expected {
            guard sheet.problem == nil, sheet.verdict.first?.hasPrefix(expected) == true else {
                throw SampleDataError(description: "The Loan fit sample \(sample) reads \(sheet.verdict.first ?? "nothing")"
                                      + "\(sheet.problem.map { ", refused: \($0)" } ?? ""), not \(expected).")
            }
        }
        if sample == .refused, model.loanFitProblem == nil || model.loanFitPaste != nil {
            throw SampleDataError(description: "Pasting the sample's own first team on Loan fit was not refused.")
        }
        return model
    }

    /// The loan club's squad as FMRTE copies it: the first-team capture with `Id`, each man in `loanFitNames` renamed,
    /// given another id and `loanFitAbilityBelow` less CA, the men named in `keeping` as they are, in place of their
    /// copies (the owner's, on loan there), and any other left out.
    static func loanFitClubText(repositoryRoot: URL, keeping: [String]) throws -> String {
        let text = String(decoding: try fixture("captures/first-team-with-id.tsv", under: repositoryRoot), as: UTF8.self)
        // The name is the third field and the CA the sixth; the id is the last. Every field is in double quotes.
        var lines: [String] = []
        for line in text.components(separatedBy: "\r\n") where !line.isEmpty {
            var fields = line.components(separatedBy: "\t")
            guard fields.count > 5 else { continue }
            let name = fields[2].replacingOccurrences(of: "\"", with: "")
            if keeping.contains(name) {
                lines.append(line)
                continue
            }
            guard let renamed = loanFitNames[name] else { continue }
            guard let ability = Int(fields[5].replacingOccurrences(of: "\"", with: "")) else {
                throw SampleDataError(description: "The capture's CA for \(name) is not a number.")
            }
            fields[2] = "\"\(renamed)\""
            fields[5] = "\"\(ability - loanFitAbilityBelow)\""
            fields[fields.count - 1] = "\"9" + fields[fields.count - 1].replacingOccurrences(of: "\"", with: "") + "\""
            lines.append(fields.joined(separator: "\t"))
        }
        // A man kept is pasted in place of his renamed copy.
        let expected = loanFitNames.count + keeping.filter { loanFitNames[$0] == nil }.count
        guard lines.count == expected else {
            throw SampleDataError(description: "The loan club's squad has \(lines.count) men, not \(expected).")
        }
        return lines.joined(separator: "\r\n") + "\r\n"
    }

    // MARK: Two loans at one club

    /// The two loanees `modelWithSharedLoan` sends to `loanFitClub`, both right backs, and their starts there.
    public static let sharedLoanNames = ["Deago Nelson", "Keegan Bloom"]
    static let sharedLoanStarts = ["Deago Nelson": 14, "Keegan Bloom": 2]

    /// The sample model with two of the first team's right backs on loan at Wallingford, where Max Treml, a goalkeeper,
    /// is already: one starting regularly, one behind his starts. So the Loans tab shows a running loan behind, with the
    /// window in which he can be recalled (on the sample's day in November, the one opening on 1 January), and both
    /// loans saying they share right back there; Max Treml shares no position with them, so his loan says nothing of
    /// them.
    @MainActor public static func modelWithSharedLoan(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        for name in sharedLoanNames where !model.players.contains(where: { $0.name == name }) {
            throw SampleDataError(description: "The sample has no player called \(name) to loan out.")
        }
        edit(model) { player in
            guard let starts = sharedLoanStarts[player.name] else { return }
            player.loanedTo = loanFitClub
            player.extras["StatsContainer.OverallClub.Starts"] = "\(starts)"
        }
        guard case .ready(let report) = model.adviceState else {
            throw SampleDataError(description: "The shared loan sample's advice is not ready: \(model.adviceState)")
        }
        let checks = report.removal.loanOut.outOnLoan.filter { sharedLoanNames.contains($0.name) }
        guard checks.count == 2, checks.allSatisfy({ !$0.sharedWith.isEmpty }),
              checks.contains(where: { $0.state == .behind && $0.recall != nil }) else {
            throw SampleDataError(description: "The shared loan sample's loans do not share a place with one behind: "
                                  + "\(checks.map { "\($0.name) \($0.state)" })")
        }
        return model
    }
}
