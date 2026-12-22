import Foundation
import LineupEngine

/// A bidding club's squad as FMRTE gave it, and the game's day then.
public struct LoanCandidateSquad: Equatable, Codable, Sendable {
    public var day: Day
    public var players: [Player]

    public init(day: Day, players: [Player]) { self.day = day; self.players = players }
}

/// What the Loan candidates tab keeps: the bids last read, when their file was written, and the squads fetched, by the
/// club's number. Kept in a file of its own.
public struct LoanCandidatesState: Equatable, Codable, Sendable {
    public var bids: LoanBids?
    public var readFrom: Date?
    public var squads: [Int: LoanCandidateSquad]

    public init(bids: LoanBids? = nil, readFrom: Date? = nil, squads: [Int: LoanCandidateSquad] = [:]) {
        self.bids = bids; self.readFrom = readFrom; self.squads = squads
    }
}
