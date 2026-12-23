import LineupEngine

extension AppModel {
    /// Says how many matches a banned player still misses in each competition, from now on, and plans again. Empty: his
    /// ban is for none of the club's competitions. Nil: not said, so he misses the next match that takes bans. Counts
    /// of 0 are left out. Nothing happens when that is what is already said.
    public func setBan(_ matches: BanCounts?, for player: PlayerID) {
        let matches = matches?.filter { $0.value > 0 }
        // A ban all served has nothing left either, but is not one in none of the club's competitions.
        let isSaid = bans[player].map { $0.left == matches && $0.matches.isEmpty == (matches?.isEmpty == true) } ?? (matches == nil)
        guard !isSaid else { return }
        bans[player] = matches.map { StoredBan(matches: $0, enteredOn: settings.currentDate) }
        save(.bans)
        replan()
    }

    /// What the planner is told of each ban.
    var banCounts: [PlayerID: BanCounts] { bans.mapValues(\.left) }

    /// Counts a match just confirmed as served by each player banned in its competition who did not start it. A match
    /// from before his ban was entered is not counted. The caller plans again.
    func countServedBans(in record: ConfirmedRecord) {
        guard let competition = fixtures.first(where: { $0.id == record.lineup.fixture })?.competition else { return }
        let started = Set(record.lineup.starters.values)
        var kept = bans
        for (player, ban) in bans where !started.contains(player) && record.lineup.date >= ban.enteredOn
            && ban.left[competition] != nil {
            kept[player]?.servedIn[competition, default: []].insert(record.lineup.fixture)
        }
        keepBans(kept)
    }

    /// Puts back what a match unlocked or deleted took off. The caller plans again.
    func uncountServedBans(in fixture: FixtureID) {
        keepBans(bans.mapValues { ban in
            var ban = ban
            for competition in Array(ban.servedIn.keys) {
                ban.servedIn[competition]?.remove(fixture)
                if ban.servedIn[competition]?.isEmpty == true { ban.servedIn[competition] = nil }
            }
            return ban
        })
    }

    /// After `target` is imported on `date`, drops what was said of each of its players who is no longer banned, and of
    /// each whose matches were all served before `date` and who is banned still: that is a new ban, to be asked about.
    /// An import on the day of a match counts as made before kick-off, as `confirm` counts it. The caller plans again.
    func dropSpentBans(imported target: Squad, on date: Day) {
        let playedOn = Dictionary(history.map { ($0.lineup.fixture, $0.lineup.date) }, uniquingKeysWith: { first, _ in first })
        var kept = bans
        for player in squad.book.current[target] ?? [] {
            guard let ban = bans[player.id] else { continue }
            let lastServed = ban.servedIn.values.joined().compactMap { playedOn[$0] }.max()
            let isServed = ban.left.isEmpty && lastServed.map { $0 < date } ?? false
            if !player.isBanned || isServed { kept[player.id] = nil }
        }
        keepBans(kept)
    }

    private func keepBans(_ kept: [PlayerID: StoredBan]) {
        guard kept != bans else { return }
        bans = kept
        save(.bans)
    }
}
