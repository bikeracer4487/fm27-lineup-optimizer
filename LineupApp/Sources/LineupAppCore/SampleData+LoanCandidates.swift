import Foundation
import LineupEngine

/// The sample's Loan candidates tab and its running loans sharing a club: bids, clubs and squads all invented, at the size
/// of a real gathering. Never the owner's save.
extension SampleData {
    /// 4-4-2, the goalkeeper first.
    static let fourFourTwo: [Position] = [
        .goalkeeper, .defenderLeft, .defenderCentral, .defenderCentral, .defenderRight,
        .midfielderLeft, .midfielderCentral, .midfielderCentral, .midfielderRight, .striker, .striker]
    private static let fourTwoThreeOne: [Position] = [
        .goalkeeper, .defenderLeft, .defenderCentral, .defenderCentral, .defenderRight, .defensiveMidfielder,
        .defensiveMidfielder, .attackingMidLeft, .attackingMidCentral, .attackingMidRight, .striker]
    private static let narrowDiamond: [Position] = [
        .goalkeeper, .defenderLeft, .defenderCentral, .defenderCentral, .defenderRight, .defensiveMidfielder,
        .midfielderCentral, .midfielderCentral, .attackingMidCentral, .striker, .striker]

    /// The bids as the Loan Scout plugin's file holds them.
    static func loanBidsFile(_ bids: LoanBids) throws -> Data {
        guard var root = try JSONSerialization.jsonObject(with: JSONEncoder().encode(bids)) as? [String: Any] else {
            throw SampleDataError(description: "The sample's loan bids are not a JSON object.")
        }
        root["version"] = 1
        return try JSONSerialization.data(withJSONObject: root)
    }

    /// The states of the tab the pictures draw.
    public enum LoanCandidatesSample: Sendable {
        case bids, fetching, refused
        /// The last two of the twenty have gone on loan since the bids were gathered, so their bids are left out.
        case away
    }

    // The first player's bids, by the club's place among the 121: each of these is one of his.
    private static let abroadClub = 20, secondStageClub = 40, lastSeasonClub = 60, fewGamesClub = 80, notRunningClub = 100, noLeagueClub = 120
    /// One of the second player's.
    private static let noLeagueAbroadClub = 101
    /// Two of the third player's, who plays only on the wings: they start every game with nobody wide. Only the first is fetched.
    private static let narrowClubs = [22, 42]
    private static let fetchedClubs = [0, 13, 20, 40, 60, 80, 120, 1, 21, 41, 2, 22]

    /// The sample model with 153 bids from 121 clubs on 20 of its players, and twelve of the clubs' squads fetched: every
    /// suitable one for the first player, some of the next two's. Throws if the engine does not read them so.
    @MainActor public static func modelWithLoanCandidates(_ state: LoanCandidatesSample, repositoryRoot: URL) throws -> AppModel {
        let (model, input) = try build(repositoryRoot: repositoryRoot)
        let ownClub = model.ownClub
        // Twenty of the owner's own not out on loan, the ablest first so that the first has clubs above and below him.
        let bidOn = Array(model.players.filter { LoanStatus.of($0, ownClub: ownClub) == .own }
            .sorted { ($0.currentAbility, $1.name) > ($1.currentAbility, $0.name) }.dropFirst(3).prefix(20))
            .sorted { PlayerID.normalise($0.name) < PlayerID.normalise($1.name) }
        guard bidOn.count == 20 else { throw SampleDataError(description: "The sample has \(bidOn.count) players to bid for, not 20.") }
        let men = model.players.filter { $0.name != bidOn[0].name }
        // Good enough for League Two and what is around it.
        let bidNames = Set(bidOn.map(\.name))
        // One of them in a youth squad is 17, and the imports show his last birthday: his youth squad's worth to him
        // is counted until he turns 18 on 6 February 2027, and his staying line says so.
        guard let kid = bidOn.first(where: { $0.squad != .firstTeam }) else {
            throw SampleDataError(description: "The sample has no player in a youth squad to bid for.")
        }
        edit(model) { player in
            guard bidNames.contains(player.name) else { return }
            player.currentAbility += 28
            player.potentialAbility += 28   // as much room to grow as he had
            if player.name == kid.name { player.age = 17 }
        }
        var seen = AgeSightings()
        if let before = Day(iso: "2026-02-05"), let birthday = Day(iso: "2026-02-06") {
            seen.see(age: 16, on: before)
            seen.see(age: 17, on: birthday)
        }
        model.loans.ages[kid.id] = seen
        let clubs = (0..<121).map { loanClub($0) }
        // Every club bids for one player and 32 for a second.
        let pairs = (0..<121).map { ($0 % 20, $0) } + (0..<32).map { (($0 + 7) % 20, $0) }
        let bids = LoanBids(
            gameDate: model.settings.currentDate, ownClub: clubName,
            bids: pairs.map { player, club in
                LoanBid(player: 2_002_100_000 + player, playerName: bidOn[player].name, club: 1000 + club, length: "End of season",
                        ends: Day(iso: "2027-06-30"), status: "Regular Starter", canPlayInCups: true, fee: "$4K p/m", wageShare: 100)
            },
            players: [LoanBidPlayer(id: 2_002_100_000, playedIn: [77])], clubs: clubs)
        input.loanBids = (try loanBidsFile(bids), Date(timeIntervalSince1970: 0))
        model.readLoanBids()
        guard model.loanCandidates.bids == bids else {
            throw SampleDataError(description: "The sample's bids were not read: \(model.loanCandidatesProblem ?? "no reason given")")
        }
        for club in fetchedClubs { model.loanCandidates.squads[1000 + club] = loanSquad(club, from: men, day: bids.gameDate) }
        // The sample's Loans tab keeps nobody in England, so the first player is judged as if it did.
        model.loanCandidatesCache = model.judgeLoanCandidates(bids, englandOnly: Set(bidOn.prefix(1).map(\.id)))

        guard let report = model.loanCandidatesReport, report.players.count == 20, let first = report.players.first else {
            throw SampleDataError(description: "The sample's bids could not be judged.")
        }
        func his(_ club: Int) -> LoanCandidate? { first.bids.first { $0.club.id == 1000 + club } }
        guard case .recommended = first.best, his(secondStageClub)?.games?.likely ?? 0 > 0, his(lastSeasonClub)?.games?.fromLastSeason == true,
              his(fewGamesClub)?.unsuitable != nil, his(notRunningClub)?.unsuitable == .leagueNotRunning, his(noLeagueClub)?.games?.assumed != nil,
              report.leftOut.contains(where: { !$0.alreadyThere }), report.players.contains(where: { $0.best == .nothingFetched }) else {
            throw SampleDataError(description: "The sample's bids do not read as meant: \(first.name) \(first.best), "
                + first.bids.map { "\($0.club.id) \(String(describing: $0.unsuitable)) \(String(describing: $0.startsAMonth)) \($0.problem ?? "")" }
                    .joined(separator: "; "))
        }
        switch state {
        case .bids: break
        case .away:
            let gone = Dictionary(uniqueKeysWithValues: zip(bidOn.suffix(2).map(\.name), awayLoanClubs))
            edit(model) { player in
                if let club = gone[player.name] { player.loanedTo = club }
            }
            model.loanCandidatesCache = model.judgeLoanCandidates(bids, englandOnly: Set(bidOn.prefix(1).map(\.id)))
            guard let report = model.loanCandidatesReport, report.away.count == 2, report.players.count == 18 else {
                throw SampleDataError(description: "The sample's players away on loan were not left out of the bids.")
            }
        case .fetching:
            model.opponentsProgress = RefreshProgress(part: .opponent, index: 9, count: model.loanClubsLeftToFetch.count,
                                                      opponent: clubs[23].name)
        case .refused:
            var others = bids
            others.ownClub = "Banbury United"
            input.loanBids = (try loanBidsFile(others), Date(timeIntervalSince1970: 1))
            model.readLoanBids()
        }
        return model
    }

    /// One of 121 invented clubs. Most have 28 league games to 8 May and a drawn cup tie.
    private static func loanClub(_ index: Int) -> LoanBidClub {
        let places = ["Ashdown", "Brackley Vale", "Calder", "Dunmere", "Eastwick", "Farrow", "Greybridge", "Holmley", "Ironstone",
                      "Kingsmoor", "Larkfield"]
        let endings = ["Town", "United", "Rovers", "City", "Athletic", "Albion", "Wanderers", "County", "Harriers", "Park", "Borough"]
        let name = "\(places[index % 11]) \(endings[index / 11])"
        let tables = [("Sky Bet League One", "England", 110), ("Sky Bet League Two", "England", 89),
                      ("German Third Division", "Germany", 104), ("Italian Serie C", "Italy", 92)]
        let (league, nation, reputation) = tables[index % 4]
        let ends = Day(iso: "2027-05-08")!
        var club = LoanBidClub(
            id: 1000 + index, name: name,
            league: LoanBidLeague(id: 10 + index % 4, name: league, nation: nation, reputation: reputation, scheduled: true, ends: ends),
            leagueGamesPlayed: 16,
            inPossession: [LoanBidFormation(name: "4-2-3-1 DM AM Wide", share: 72, positions: fourTwoThreeOne, started: 12),
                           LoanBidFormation(name: "4-4-2", share: 24, positions: fourFourTwo, started: 4)],
            outOfPossession: [LoanBidFormation(name: "4-4-2", share: 96, positions: fourFourTwo, started: 16)],
            fixtures: (0..<28).map { LoanBidFixture(date: date.adding(days: 1 + $0 * 6), competition: 10 + index % 4, name: league, kind: .league) }
                + [LoanBidFixture(date: date.adding(days: 9), competition: 77, name: "FA Cup", kind: .cup)])
        if narrowClubs.contains(index) {
            // Wide only by changing shape during matches.
            club.inPossession = [LoanBidFormation(name: "4-4-2 Diamond Narrow", share: 71, positions: narrowDiamond, started: 16),
                                 LoanBidFormation(name: "4-2-3-1 DM AM Wide", share: 29, positions: fourTwoThreeOne, started: 0)]
            club.outOfPossession = club.inPossession
        }
        switch index {
        case secondStageClub:
            club.fixtures = Array(club.fixtures.prefix(10))
            club.lastSeason = (0..<14).map { Day(iso: "2026-02-01")!.adding(days: $0 * 6) }
        case lastSeasonClub:
            club.fixtures = []
            club.league?.ends = nil
            club.lastSeason = (0..<38).map { Day(iso: "2025-08-10")!.adding(days: $0 * 7) }
        case abroadClub:
            club.league?.name = "German Third Division"
            club.league?.nation = "Germany"
        case fewGamesClub:
            // Too few games to grow him as much as staying would.
            club.fixtures = Array(club.fixtures.prefix(3))
            club.league = LoanBidLeague(id: 30, name: "Portuguese Third Division", nation: "Portugal", reputation: 45, scheduled: true, ends: ends)
        case notRunningClub:
            club.fixtures = []
            club.league = LoanBidLeague(id: 31, name: "Spanish Fourth Division", nation: "Spain", reputation: 82, scheduled: false)
        case noLeagueClub, noLeagueAbroadClub:
            club.fixtures = []
            club.league = nil
            club.leagueGamesPlayed = nil
            club.nation = index == noLeagueClub ? "England" : "Spain"
        default: break
        }
        club.starts = loanMenNames.enumerated().map { place, man in
            LoanBidStarter(id: (1000 + index) * 100 + place, name: "\(man) \(places[index % 11].prefix(1)).", league: (place * 5 + index) % 17)
        }
        return club
    }

    private static let loanMenNames = [
        "Callum Reeve", "Harry Lomas", "Reece Okoro", "Tom Ashworth", "Jordan Pike", "Lewis Garner", "Sam Whitlock", "Ryan Dunmore",
        "Ben Cartwright", "Kieran Mayo", "Joel Farrant", "Nathan Brierley", "Adam Kershaw", "Luke Haddon", "Ollie Prentice",
        "Marcus Ebbs", "Danny Royle", "Jack Tolley", "Owen Marsden", "Charlie Venn", "Dale Foxton", "Ethan Crewe", "Liam Sower",
        "Toby Arkell"]

    /// The club's squad: men with the sample's positions, renamed and renumbered as the club's starters are, a little
    /// weaker than the players bid for.
    private static func loanSquad(_ index: Int, from men: [Player], day: Day) -> LoanCandidateSquad {
        let club = loanClub(index)
        return LoanCandidateSquad(day: day, players: zip(men, club.starts).map { man, starter in
            var player = man
            player.id = .fmrte(starter.id)
            player.name = starter.name
            player.club = club.name
            player.loanedTo = nil
            player.currentAbility = man.currentAbility + 14 + index % 9
            return player
        })
    }

    /// Where the two players of the `away` sample have gone: neither is a club bidding.
    private static let awayLoanClubs = ["Thame United", "Didcot Town"]

    // MARK: Two loans at one club

    static let sharedLoanClub = "Wallingford"
    /// The two loanees `modelWithSharedLoan` sends to `sharedLoanClub`, both right backs, and their starts there.
    public static let sharedLoanNames = ["Deago Nelson", "Keegan Bloom"]
    static let sharedLoanStarts = ["Deago Nelson": 14, "Keegan Bloom": 2]
    /// The loanee of `modelWithSharedLoan` whose readings show no rise for two months of play.
    public static let flatLoanName = "Max Treml"

    /// The sample model with two of the first team's right backs on loan at Wallingford, where Max Treml, a goalkeeper,
    /// is already: one starting regularly, one behind his starts. So the Loans tab shows a running loan behind, with the
    /// window in which he can be recalled (on the sample's day in November, the one opening on 1 January), and both
    /// loans saying they share right back there; Max Treml shares no position with them, so his loan says nothing of
    /// them; his readings show no rise in ability for 90 days, so his loan is marked as flat.
    @MainActor public static func modelWithSharedLoan(repositoryRoot: URL) throws -> AppModel {
        let model = try build(repositoryRoot: repositoryRoot).model
        for name in sharedLoanNames where !model.players.contains(where: { $0.name == name }) {
            throw SampleDataError(description: "The sample has no player called \(name) to loan out.")
        }
        edit(model) { player in
            guard let starts = sharedLoanStarts[player.name] else { return }
            player.loanedTo = sharedLoanClub
            player.extras["StatsContainer.OverallClub.Starts"] = "\(starts)"
        }
        // Max Treml's readings show the same ability 90 days before the import: a loan on course in its starts whose
        // player has not risen for two months of play, marked so (1 January 2027).
        guard let flat = model.players.first(where: { $0.name == flatLoanName }),
              let last = model.fitness.readings[flat.id]?.last else {
            throw SampleDataError(description: "The sample has no reading of \(flatLoanName).")
        }
        let earlier = FitnessReading(day: last.day.adding(days: -90), jadedness: last.jadedness, condition: last.condition,
                                     sharpness: last.sharpness, isInjured: false, includes: [],
                                     currentAbility: flat.currentAbility, potentialAbility: flat.potentialAbility)
        model.fitness.readings[flat.id] = [earlier, last]
        model.save(.fitness)
        model.replan()
        guard case .ready(let report) = model.adviceState else {
            throw SampleDataError(description: "The shared loan sample's advice is not ready: \(model.adviceState)")
        }
        let checks = report.removal.loanOut.outOnLoan.filter { sharedLoanNames.contains($0.name) }
        guard checks.count == 2, checks.allSatisfy({ !$0.sharedWith.isEmpty }),
              checks.contains(where: { $0.state == .behind && $0.recall != nil }) else {
            throw SampleDataError(description: "The shared loan sample's loans do not share a place with one behind: "
                                  + "\(checks.map { "\($0.name) \($0.state)" })")
        }
        guard report.removal.loanOut.outOnLoan.contains(where: { $0.name == flatLoanName && $0.flat != nil }) else {
            throw SampleDataError(description: "The shared loan sample's \(flatLoanName) is not marked as flat.")
        }
        return model
    }
}
