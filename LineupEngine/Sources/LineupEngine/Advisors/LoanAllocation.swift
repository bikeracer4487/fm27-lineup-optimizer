/// Which of the clubs bidding each player should accept, when all he would grow about as much at are accepted at once and
/// no club may take two players who share a position (the owner's way of using the tab, 22 December 2026).
struct LoanAllocation {
    struct Offer: Equatable {
        let club: Int
        let growth: Double
        /// Over staying; never less than nothing.
        let gain: Double
    }

    struct Bidder {
        let positions: Set<Position>
        /// Best first.
        let offers: [Offer]
    }

    /// Branches looked at in one group before the best found so far is taken: far more than a real gathering needs.
    static let mostSteps = 200_000

    /// Each bidder's clubs. First each gets one club, so that together they gain the most over staying; then each club
    /// within `margin` of a bidder's best is added for the bidder who loses least by it. No club goes to two bidders who
    /// share a position. Two answers alike are settled by the order given, so the same bidders always get the same clubs.
    static func clubs(for bidders: [Bidder], within margin: Double) -> [Set<Int>] {
        func rivals(_ a: Int, _ b: Int) -> Bool { a != b && !bidders[a].positions.isDisjoint(with: bidders[b].positions) }
        let wanted = bidders.map { Set($0.offers.map(\.club)) }
        func contested(_ club: Int, by one: Int) -> Bool {
            bidders.indices.contains { rivals(one, $0) && wanted[$0].contains(club) }
        }
        // Below a club nobody else can want, a bidder needs none.
        let needed = bidders.indices.map { one in
            let free = bidders[one].offers.firstIndex { !contested($0.club, by: one) }
            return Array(bidders[one].offers.prefix(free.map { $0 + 1 } ?? bidders[one].offers.count))
        }

        var first = [Offer?](repeating: nil, count: bidders.count)
        var seen: Set<Int> = []
        for start in bidders.indices where !seen.contains(start) {
            // The bidders tied to one another by clubs they both need.
            var group = [start], next = 0
            seen.insert(start)
            while next < group.count {
                let one = group[next], his = Set(needed[one].map(\.club))
                next += 1
                for other in bidders.indices where !seen.contains(other) && rivals(one, other)
                    && needed[other].contains(where: { his.contains($0.club) }) {
                    seen.insert(other)
                    group.append(other)
                }
            }
            for (one, offer) in best(group.sorted(), needed, rivals) { first[one] = offer }
        }

        var clubs = first.map { $0.map { Set([$0.club]) } ?? [] }
        let more = bidders.indices.flatMap { one in
            bidders[one].offers.compactMap { offer in
                first[one].flatMap { offer.club != $0.club && $0.growth - offer.growth < margin ? (one: one, offer: offer, loss: $0.growth - offer.growth) : nil }
            }
        }.sorted { a, b in
            if a.loss != b.loss { return a.loss < b.loss }
            if a.offer.gain != b.offer.gain { return a.offer.gain > b.offer.gain }
            return a.one != b.one ? a.one < b.one : a.offer.club < b.offer.club
        }
        for (one, offer, _) in more where !bidders.indices.contains(where: { rivals(one, $0) && clubs[$0].contains(offer.club) }) {
            clubs[one].insert(offer.club)
        }
        return clubs
    }

    /// One club each for the group, the most gained together; a bidder may be left with none.
    private static func best(_ group: [Int], _ offers: [[Offer]], _ rivals: (Int, Int) -> Bool) -> [(Int, Offer)] {
        // A club is worth a little in itself, so nobody is left without one he could have.
        func worth(_ offer: Offer) -> Double { offer.gain + 1e-6 }
        // The most the bidders from each place on could still add.
        var rest = [Double](repeating: 0, count: group.count + 1)
        for place in group.indices.reversed() { rest[place] = rest[place + 1] + (offers[group[place]].map(worth).max() ?? 0) }
        var chosen: [(Int, Offer)] = [], found: [(Int, Offer)] = []
        var most = -1.0, steps = 0
        func look(_ place: Int, _ total: Double) {
            guard steps < mostSteps, total + rest[place] > most + 1e-9 else { return }
            steps += 1
            guard place < group.count else { most = total; found = chosen; return }
            let one = group[place]
            for offer in offers[one] where !chosen.contains(where: { $0.1.club == offer.club && rivals(one, $0.0) }) {
                chosen.append((one, offer))
                look(place + 1, total + worth(offer))
                chosen.removeLast()
            }
            look(place + 1, total)
        }
        look(0, 0)
        return found
    }
}
