import Foundation

/// The four lists a pasted player can be on, one for each thing the owner shops for (his words of 13 December 2026:
/// "more starters, more depth, or more young players"), and a fourth so that nobody pasted disappears.
public enum CandidateList: String, CaseIterable, Sendable { case firstEleven, secondEleven, futureStarter, others }

/// A pasted player on one list, with the slot he is listed under there.
public struct ListedCandidate: Equatable, Sendable, Identifiable {
    public var id: PlayerID { candidate.id }
    public let candidate: Candidate
    /// nil when he can play no slot of the tactic.
    public let slot: CandidateSlot?
}

/// One slot of the tactic, as the position groups need it.
struct TacticSlot: Equatable, Sendable {
    let slot: SlotID
    let ipPosition: Position
    let oopPosition: Position
}

/// The slots of a tactic that share their two positions: three striker slots are one group.
struct TacticGroup: Equatable, Sendable {
    let id: String
    let slots: [SlotID]
    let ipPosition: Position
    let oopPosition: Position
    let namesOutOfPossession: Bool
}

/// The players of one list who are listed under the slots of one position, best first.
public struct CandidatePositionGroup: Equatable, Sendable, Identifiable {
    /// The two positions' raw values joined by a hyphen; "none" for the players who can play no slot.
    public let id: String
    /// The group's slots in the tactic's order; empty for "none".
    public let slots: [SlotID]
    public let ipPosition: Position?
    public let oopPosition: Position?
    /// Another group of the tactic has the same in-possession position, so the heading names this one's
    /// out-of-possession position too.
    public let namesOutOfPossession: Bool
    /// One of the group's slots has a better-player need.
    public let needsBetterPlayer: Bool
    /// One of the group's slots has a depth need.
    public let needsMoreDepth: Bool
    public let candidates: [ListedCandidate]

    static let noSlotID = "none"
}

extension CandidateSlot {
    /// His rating over the second choice's, minus 1; nil with no second choice.
    public var marginOverSecond: Double? { secondChoice.map { rating / $0.rating - 1 } }
}

extension Candidate {
    /// Whether he is on `list`. Others takes whoever is on none of the other three, a player who can play no slot of
    /// the tactic among them.
    public func isOn(_ list: CandidateList) -> Bool {
        switch list {
        case .firstEleven, .secondEleven, .futureStarter: listedAt[list] != nil
        case .others: listedAt[.firstEleven] == nil && listedAt[.secondEleven] == nil && listedAt[.futureStarter] == nil
        }
    }

    /// The slots his opened row shows besides `listed`, in the tactic's order (16 December 2026): every slot he can play,
    /// and any other where he would start or make the second eleven today, or whose reach could pass the first choice
    /// or make the second eleven. An outfield player is judged at every outfield slot, so the rest are left out.
    public func otherSlotsShown(besides listed: SlotID?) -> [CandidateSlot] {
        slots.filter { slot in
            guard slot.slot != listed else { return false }
            if slot.isPlayable { return true }
            switch slot.level {
            case .wouldStart, .wouldMakeSecond: return true
            case .wouldCountAsCover, .belowCover: break
            }
            switch slot.later?.level {
            case .couldPassFirst?, .couldMakeSecond?: return true
            case .couldBeCover?, .markedlyLower?, nil: return false
            }
        }
    }

    /// The slot he is listed under on `list`; nil when he is not on it, or can play no slot.
    public func slot(on list: CandidateList) -> CandidateSlot? {
        listedAt[list].flatMap { id in slots.first { $0.slot == id } }
    }
}

extension Scouting {
    /// The greatest value among `list`, nil counting as the greatest; an earlier slot wins a tie.
    static func greatest(_ list: [CandidateSlot], by value: (CandidateSlot) -> Double?) -> CandidateSlot? {
        var best: CandidateSlot?
        for s in list {
            guard let current = best else { best = s; continue }
            switch (value(s), value(current)) {
            case (nil, nil), (_?, nil): break
            case (nil, _?): best = s
            case (let x?, let y?): if x > y + roundingNoise { best = s }
            }
        }
        return best
    }

    /// Where a slot stands on Others, best first: a place in the second eleven he holds while rating under
    /// `depthCoverShare` of the first choice ranks below cover.
    static func othersRank(_ slot: CandidateSlot, parameters: EngineParameters) -> Int {
        switch slot.level {
        case .wouldStart: 0
        case .wouldMakeSecond: isRealSecondElevenPlace(slot, parameters: parameters) ? 1 : 3
        case .wouldCountAsCover: 2
        case .belowCover: 4
        }
    }

    /// He would make the second eleven at the slot and rates within `depthCoverShare` of its first choice. A place
    /// that is open takes anyone who can play the slot, whatever his rating, and so does one whose second choice is
    /// far under the first; this keeps one thin slot from putting every such player on Second XI.
    static func isRealSecondElevenPlace(_ slot: CandidateSlot, parameters: EngineParameters) -> Bool {
        slot.level == .wouldMakeSecond
            && Depth.isWithinCoverShare(rating: slot.rating, firstChoiceRating: slot.firstChoice?.rating, parameters: parameters)
    }

    /// The slot he is listed under on each list he is on (`slots` in the tactic's order):
    ///
    /// | List | He is on it when | Listed under |
    /// |---|---|---|
    /// | First XI | he would start at a slot | the greatest margin over the first choice |
    /// | Second XI | he would start nowhere and holds a real second-eleven place | the greatest margin over the second choice |
    /// | Future Starter | he would start nowhere and his reach could pass a first choice | the greatest reach margin |
    /// | Others | he is on none of those | the best level today, then the greatest margin over the first choice |
    ///
    /// A missing rival counts as the greatest margin, and the earlier slot wins a tie. A player with no slot has no
    /// entry and is on Others.
    static func listings(of slots: [CandidateSlot], parameters: EngineParameters) -> [CandidateList: SlotID] {
        var found: [CandidateList: SlotID] = [:]
        if let s = greatest(slots.filter { $0.level == .wouldStart }, by: \.marginOverFirst) {
            found[.firstEleven] = s.slot
            return found
        }
        let second = slots.filter { isRealSecondElevenPlace($0, parameters: parameters) }
        if let s = greatest(second, by: \.marginOverSecond) { found[.secondEleven] = s.slot }
        if let s = greatest(slots.filter { $0.later?.level == .couldPassFirst }, by: \.reachMargin) {
            found[.futureStarter] = s.slot
        }
        if found.isEmpty, let best = slots.map({ othersRank($0, parameters: parameters) }).min(),
           let s = greatest(slots.filter { othersRank($0, parameters: parameters) == best }, by: \.marginOverFirst) {
            found[.others] = s.slot
        }
        return found
    }
}

extension CandidatesReport {
    /// The tactic's slots grouped by their two positions, in the order of each group's first slot.
    static func tacticGroups(_ slots: [TacticSlot]) -> [TacticGroup] {
        var order: [String] = []
        var members: [String: [TacticSlot]] = [:]
        for slot in slots {
            let id = "\(slot.ipPosition.rawValue)-\(slot.oopPosition.rawValue)"
            if members[id] == nil { order.append(id) }
            members[id, default: []].append(slot)
        }
        return order.map { id in
            let group = members[id]!
            let first = group[0]
            let sharesName = order.contains { other in other != id && members[other]![0].ipPosition == first.ipPosition }
            return TacticGroup(id: id, slots: group.map(\.slot), ipPosition: first.ipPosition,
                               oopPosition: first.oopPosition, namesOutOfPossession: sharesName)
        }
    }

    /// How many players are on `list`.
    public func count(on list: CandidateList) -> Int { candidates.count { $0.isOn(list) } }

    /// The list's position groups in the tactic's order, without empty ones; on Others, the players who can play no
    /// slot are a last group of their own. Inside a group, best first:
    ///
    /// | List | By |
    /// |---|---|
    /// | First XI | margin over the first choice |
    /// | Second XI | margin over the second choice |
    /// | Future Starter | reach margin |
    /// | Others | level today, then margin over the first choice |
    ///
    /// A player with no rival to be measured against comes first; the rating at the slot breaks a tie, then the key.
    public func groups(for list: CandidateList) -> [CandidatePositionGroup] {
        let listed = candidates.filter { $0.isOn(list) }.map { ListedCandidate(candidate: $0, slot: $0.slot(on: list)) }
        var found = Self.tacticGroups(tacticSlots).compactMap { group -> CandidatePositionGroup? in
            let members = listed.filter { one in one.slot.map { group.slots.contains($0.slot) } == true }
            guard !members.isEmpty else { return nil }
            return CandidatePositionGroup(
                id: group.id, slots: group.slots, ipPosition: group.ipPosition, oopPosition: group.oopPosition,
                namesOutOfPossession: group.namesOutOfPossession,
                needsBetterPlayer: group.slots.contains(where: betterPlayerSlots.contains),
                needsMoreDepth: group.slots.contains(where: moreDepthSlots.contains),
                candidates: sorted(members, on: list))
        }
        let nowhere = listed.filter { $0.slot == nil }
        if !nowhere.isEmpty {
            found.append(CandidatePositionGroup(
                id: CandidatePositionGroup.noSlotID, slots: [], ipPosition: nil, oopPosition: nil,
                namesOutOfPossession: false, needsBetterPlayer: false, needsMoreDepth: false,
                candidates: nowhere.sorted { $0.candidate.player.id.key < $1.candidate.player.id.key }))
        }
        return found
    }

    /// A slot's place among those of Others, best first. Nobody on Others holds a real second-eleven place (he would
    /// be on Second XI), so a second-eleven place here is one held under the cover share of the first choice (the
    /// place is open, or its second choice is further under still), and ranks below cover, as `Scouting.othersRank`
    /// has it.
    static func rankOnOthers(_ slot: CandidateSlot) -> Int {
        switch slot.level {
        case .wouldStart: 0
        case .wouldCountAsCover: 2
        case .wouldMakeSecond: 3
        case .belowCover: 4
        }
    }

    private func sorted(_ members: [ListedCandidate], on list: CandidateList) -> [ListedCandidate] {
        func value(_ slot: CandidateSlot) -> Double? {
            switch list {
            case .firstEleven, .others: slot.marginOverFirst
            case .secondEleven: slot.marginOverSecond
            case .futureStarter: slot.reachMargin
            }
        }
        return members.sorted { a, b in
            guard let x = a.slot, let y = b.slot else { return a.candidate.player.id.key < b.candidate.player.id.key }
            if list == .others, Self.rankOnOthers(x) != Self.rankOnOthers(y) {
                return Self.rankOnOthers(x) < Self.rankOnOthers(y)
            }
            switch (value(x), value(y)) {
            case (nil, nil): break
            case (nil, _?): return true
            case (_?, nil): return false
            case (let p?, let q?): if abs(p - q) > Scouting.roundingNoise { return p > q }
            }
            if abs(x.rating - y.rating) > Scouting.roundingNoise { return x.rating > y.rating }
            return a.candidate.player.id.key < b.candidate.player.id.key
        }
    }
}

// MARK: Everyone in one list

/// The two orders of the list of every pasted player, whatever his position.
public enum CandidateOrder: String, CaseIterable, Sendable { case leaguePoints, reach }

extension Candidate {
    /// He would start at a slot, holds a second-eleven place within the cover share of its first choice, or his reach
    /// could pass a first choice or make the second eleven at a slot: the owner's "would start in neither XI nor grow
    /// into either XI" (13 December 2026), turned round. A player whose reach could only make the second eleven is on
    /// Others and still makes an eleven here.
    public var makesAnEleven: Bool {
        if listedAt[.firstEleven] != nil || listedAt[.secondEleven] != nil || listedAt[.futureStarter] != nil { return true }
        return slots.contains { slot in
            switch slot.later?.level {
            case .couldPassFirst, .couldMakeSecond: true
            case .couldBeCover, .markedlyLower, nil: false
            }
        }
    }

    /// The league points a season he would add over the first choice, and the slot the figure is at: the greatest
    /// figure (a cost is a figure too; the earlier slot on a tie) among the slots where he stands as well today as at
    /// the slot he is listed under on the first list he is on, counting only the slots he can play
    /// (`leaguePointsLevel`), since one he has not learnt carries no figure. The figure takes both players as at home at the slot, so
    /// at a slot where he would be below cover it says nothing of what he would add; a starter is placed by a figure
    /// at a slot he would start at. nil when none of those slots has a measured figure: a slot with no first choice
    /// has none, nor a position the FM27 test had no player at.
    public var bestLeaguePoints: (slot: CandidateSlot, points: Double)? {
        guard let standing = leaguePointsLevel ?? firstListedSlot?.level else { return nil }
        var best: (slot: CandidateSlot, points: Double)?
        for slot in slots where slot.level == standing {
            guard case .points(let points)? = slot.results?.figure else { continue }
            if best.map({ points > $0.points }) ?? true { best = (slot, points) }
        }
        return best
    }

    /// The ability the tool believes he could reach; his current ability when he has no estimate (he is over
    /// `developingUpToAge`, or was pasted with no ability).
    public var reachAbility: Double { outlook?.estimate.reach ?? Double(player.currentAbility) }

    /// The slot he is listed under on the first of the four lists he is on; nil when he can play no slot.
    var firstListedSlot: CandidateSlot? { CandidateList.allCases.lazy.compactMap { self.slot(on: $0) }.first }
}

extension CandidatesReport {
    /// How many candidates make neither eleven, now or later (`Candidate.makesAnEleven`).
    public var outsiderCount: Int { candidates.count { !$0.makesAnEleven } }

    /// Every candidate in one list, best first, each with the slot he is shown at; without those who make neither
    /// eleven when `hidingOutsiders`.
    ///
    /// | Order | By | Shown at |
    /// |---|---|---|
    /// | League points | his figure (`Candidate.bestLeaguePoints`); those with none after, by rating at the slot shown | that figure's slot; with none, as for Reach |
    /// | Reach | his reach, or his current ability with none; then his current ability | the slot of the first list he is on |
    ///
    /// The key breaks a tie. In the league-points order a player with no slot is last among those with no figure. Every
    /// comparison is exact, so the order is a strict one.
    public func everyone(orderedBy order: CandidateOrder, hidingOutsiders: Bool) -> [ListedCandidate] {
        let shown = candidates.filter { !hidingOutsiders || $0.makesAnEleven }
        let listed = shown.map { candidate -> (listed: ListedCandidate, key: [Double]) in
            let fallback = candidate.firstListedSlot
            switch order {
            case .leaguePoints:
                let best = candidate.bestLeaguePoints
                let slot = best?.slot ?? fallback
                // With a figure before without; then the figure; then the rating at the slot shown.
                return (ListedCandidate(candidate: candidate, slot: slot),
                        [best == nil ? 0 : 1, best?.points ?? 0, slot?.rating ?? -.infinity])
            case .reach:
                return (ListedCandidate(candidate: candidate, slot: fallback),
                        [candidate.reachAbility, Double(candidate.player.currentAbility)])
            }
        }
        return listed.sorted { a, b in
            for (x, y) in zip(a.key, b.key) where x != y { return x > y }
            return a.listed.candidate.player.id.key < b.listed.candidate.player.id.key
        }.map(\.listed)
    }
}
