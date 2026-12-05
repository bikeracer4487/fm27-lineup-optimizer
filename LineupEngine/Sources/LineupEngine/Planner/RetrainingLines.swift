import Foundation

/// The familiarities between which a player learning a position is favoured for match experience at it. One source
/// covers the three, so they are kept as one parameter.
public struct RetrainingLines: Equatable, Sendable {
    /// Lowest familiarity at which a retrainee is favoured in a low or sharpness fixture.
    public var fromLow: Int
    /// Lowest familiarity at which a retrainee is favoured in a medium fixture.
    public var fromMedium: Int
    /// Familiarity at and above which a retrainee is no longer favoured.
    public var until: Int

    public init(fromLow: Int, fromMedium: Int, until: Int) {
        self.fromLow = fromLow
        self.fromMedium = fromMedium
        self.until = until
    }
}
