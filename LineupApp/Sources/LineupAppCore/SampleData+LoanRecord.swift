import Foundation
import LineupEngine

/// The sample's kept imports before its own, so the Loan record shows every part: months on loan in two leagues and at
/// a club with no league set, a home group large enough for a baseline, the club leagues and a player's months. Made
/// from the captures' players, never the owner's.
extension SampleData {
    /// A loan the sample's earlier imports show: the player, his club, its league for 2026/27 (nil: not set), and his
    /// starts a month.
    struct SampleLoan {
        let name: String
        let club: String
        let league: String?
        let startsAMonth: Int
    }

    /// The days of the kept imports before the sample's own on 13 November 2026: one a month from July, which belongs
    /// to the season starting that August, so every month to November is in 2026/27.
    static let loanRecordDays = [7, 8, 9, 10].map { Day(year: 2026, month: $0, day: 15)! }

    /// Max Treml is on loan at Wallingford in the capture, so his loan runs to the sample's own import, with regular
    /// starts. Aydin Ulas, 19, is at Barnet with a start a month, in the age and room of the three at home whose twelve
    /// months make a baseline; Evan Humphries, 20, at Banbury United, whose league is left unset, does not start. Both
    /// are back by the sample's own import, so their last month, which changed situation, is not counted.
    static let sampleLoans = [
        SampleLoan(name: "Max Treml", club: "Wallingford", league: "Sky Bet League Two", startsAMonth: 4),
        SampleLoan(name: "Aydin Ulas", club: "Barnet", league: "Enterprise National", startsAMonth: 1),
        SampleLoan(name: "Evan Humphries", club: "Banbury United", league: nil, startsAMonth: 0),
    ]

    /// The sample loanee whose loan Loan candidates had rated.
    static let expectedLoanName = "Max Treml"

    /// Ability gained a month, by name; any other player one. Caleb Moir, at home, gains none, so the home group's
    /// baseline is not a whole number.
    private static let abilityAMonth = ["Max Treml": 2, "Aydin Ulas": 2, "Caleb Moir": 0]

    /// Writes the kept imports of both squads on `loanRecordDays` into the store's `snapshots` folder and sets the
    /// club leagues of the loans: each player as the model holds him, his ability and attributes lower by what he
    /// gains in the months to come, the loanees on loan with their season's starts and minutes rising.
    @MainActor static func keepLoanRecordImports(in model: AppModel, directory: URL) throws {
        let archive = SnapshotArchive(directory: directory.appendingPathComponent("snapshots"))
        let loans = Dictionary(uniqueKeysWithValues: sampleLoans.map { ($0.name, $0) })
        for name in loans.keys where !model.players.contains(where: { $0.name == name }) {
            throw SampleDataError(description: "The sample has no player called \(name) for the Loan record.")
        }
        // Each squad is kept on each day, in a fixed order, a minute apart.
        let start = Date(timeIntervalSince1970: 1_784_116_800)
        for (index, day) in loanRecordDays.enumerated() {
            let monthsToCome = loanRecordDays.count - index
            for (offset, squad) in [Squad.firstTeam, .u21].enumerated() {
                let players = (model.squad.book.current[squad] ?? []).map { held -> Player in
                    var player = held
                    let gain = (abilityAMonth[player.name] ?? 1) * monthsToCome
                    player.currentAbility -= gain
                    // Three attribute points for each point of ability, taken from the attributes in turn.
                    for step in 0..<(gain * 3) {
                        let attribute = Attribute.allCases[step % Attribute.allCases.count]
                        if let value = player.attributes[attribute], value > 1 { player.attributes[attribute] = value - 1 }
                    }
                    if let loan = loans[player.name] {
                        player.loanedTo = loan.club
                        let starts = loan.startsAMonth * index
                        player.extras["StatsContainer.OverallClub.Starts"] = "\(starts)"
                        player.extras["StatsContainer.OverallClub.Minutes"] = Display.money(starts * 90, symbol: "")
                    }
                    return player
                }
                let takenAt = start.addingTimeInterval(Double(index) * 30 * 86_400 + Double(offset) * 60)
                _ = try archive.keep(squad: squad, day: day, includes: [], players: players, takenAt: takenAt)
            }
        }
        for loan in sampleLoans {
            model.setClubLeague(loan.league, for: ClubSeason(club: loan.club, season: Season(containing: date)))
        }
        // What Loan candidates expected of Max Treml's loan when it was rated in July, with his ability at the first
        // import that showed it, so the Loan record sets it against what he has had.
        if let treml = model.players.first(where: { $0.name == expectedLoanName }), let loan = loans[expectedLoanName] {
            let gained = (abilityAMonth[treml.name] ?? 1) * loanRecordDays.count
            model.loans.expectations[treml.id] = [ClubSeason(club: loan.club, season: Season(containing: date)):
                LoanExpectation(club: loan.club, startsAMonth: 3.4, growth: 14, staying: 9, months: 9.5, day: loanRecordDays[0],
                                abilityAtStart: treml.currentAbility - gained)]
            model.save(.loans)
        }
    }
}

extension SampleData {
    /// The sample model while its Loan record is being read: the line saying how many kept imports are.
    @MainActor public static func modelReadingLoanRecord(repositoryRoot: URL) throws -> AppModel {
        let model = try model(repositoryRoot: repositoryRoot)
        model.loanRecordState = .reading(imports: model.snapshotArchive.fileNames().count)
        return model
    }
}
