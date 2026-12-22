/// The numbers behind Loan candidates (docs/superpowers/specs/2026-12-22-fm27-loan-candidates-design.md, Part 3).
public struct LoanCandidateRules: Equatable, Codable, Sendable {
    /// The share of his club's league games so far from which a player is a regular.
    public var regularShare: Double
    /// The share under which he starts irregularly.
    public var irregularShare: Double
    /// The league games a club must have played before its players' starts are read.
    public var leastLeagueGames: Int
    /// The days since he joined within which few starts say nothing about a player.
    public var newArrivalDays: Int
    /// A league ending more than this many days after a club's last league match may have more to draw.
    public var stageGapDays: Int
    /// The percentage of its minutes from which a club's formation is read.
    public var leastFormationShare: Double
    /// The months a loan is never taken as shorter than.
    public var leastMonths: Double
    /// A club is recommended with the best when his likely growth there is less than this much under it.
    public var acceptWithin: Double

    public init(regularShare: Double, irregularShare: Double, leastLeagueGames: Int, newArrivalDays: Int,
                stageGapDays: Int, leastFormationShare: Double, leastMonths: Double, acceptWithin: Double) {
        self.regularShare = regularShare; self.irregularShare = irregularShare
        self.leastLeagueGames = leastLeagueGames; self.newArrivalDays = newArrivalDays
        self.stageGapDays = stageGapDays; self.leastFormationShare = leastFormationShare; self.leastMonths = leastMonths
        self.acceptWithin = acceptWithin
    }
}
