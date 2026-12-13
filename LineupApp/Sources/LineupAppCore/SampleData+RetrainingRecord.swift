import Foundation
import LineupEngine

/// The sample's retraining record: retrainings ended and under way, and positions learnt by playing, so the Record tab
/// shows every part. Made from the captures' players, never the owner's.
extension SampleData {
    /// The sample with a retraining well behind (`modelWithRetrainingBehind`), and beside it: five U21 players whose
    /// retrainings ran from July to the sample's day and are kept as past, and two first-team players who learnt a
    /// position without one. Each learnt a position he now rates 8 to 19 at, one to three points a month; a second
    /// import of each squad is kept on each of `loanRecordDays` with his rating there as it was, the loans as the first
    /// has them.
    @MainActor public static func modelWithRetrainingRecord(repositoryRoot: URL) throws -> AppModel {
        let model = try modelWithRetrainingBehind(repositoryRoot: repositoryRoot)
        let onLoanThen = Dictionary(uniqueKeysWithValues: sampleLoans.map { ($0.name, $0.club) })
        let taken = Set(model.training.accepted.map(\.player))

        struct Learner { let player: Player; let position: Position; let aMonth: Int }
        func learners(in squad: Squad, count: Int) -> [Learner] {
            let own = (model.squad.book.current[squad] ?? []).filter {
                LoanStatus.of($0, ownClub: model.ownClub) == .own && onLoanThen[$0.name] == nil && !taken.contains($0.id)
            }.sorted { $0.name < $1.name }
            var found: [Learner] = []
            for player in own {
                guard found.count < count,
                      let position = Position.allCases.first(where: { (8...19).contains(player.familiarity[$0] ?? 0) })
                else { continue }
                found.append(Learner(player: player, position: position, aMonth: [1, 2, 1, 3, 2][found.count % 5]))
            }
            return found
        }
        let retrained = learners(in: .u21, count: 5)
        let played = learners(in: .firstTeam, count: 2)
        guard !retrained.isEmpty, !played.isEmpty else {
            throw SampleDataError(description: "The sample has nobody rated 8 to 19 at a second position for the retraining record.")
        }
        let byID = Dictionary(uniqueKeysWithValues: (retrained + played).map { ($0.player.id, $0) })
        /// His rating at the position with `months` still to come.
        func rated(_ learner: Learner, monthsToCome months: Int) -> Int {
            max(1, (learner.player.familiarity[learner.position] ?? 1) - learner.aMonth * months)
        }

        let archive = model.snapshotArchive
        let start = Date(timeIntervalSince1970: 1_784_116_800 + 3_600)
        for (index, day) in loanRecordDays.enumerated() {
            let monthsToCome = loanRecordDays.count - index
            for (offset, squad) in [Squad.firstTeam, .u21].enumerated() {
                let players = (model.squad.book.current[squad] ?? []).map { held -> Player in
                    var player = held
                    if let club = onLoanThen[player.name] { player.loanedTo = club }
                    if let learner = byID[player.id] {
                        player.familiarity[learner.position] = rated(learner, monthsToCome: monthsToCome)
                    }
                    return player
                }
                let takenAt = start.addingTimeInterval(Double(index) * 30 * 86_400 + Double(offset) * 60)
                _ = try archive.keep(squad: squad, day: day, includes: [], players: players, takenAt: takenAt)
            }
        }

        model.changeTraining(replanning: false) { state in
            for learner in retrained {
                let seen = loanRecordDays.enumerated().map { index, day in
                    FamiliarityObservation(day: day, familiarity: rated(learner, monthsToCome: loanRecordDays.count - index))
                } + [FamiliarityObservation(day: date, familiarity: rated(learner, monthsToCome: 0))]
                state.past.append(PastRetraining(player: learner.player.id, position: learner.position,
                                                 acceptedOn: loanRecordDays[0], endedOn: date, observations: seen))
                state.names[learner.player.id] = learner.player.name
            }
        }
        model.forgetRetrainingRecord()
        return model
    }

    /// The sample model while its retraining record is being read: the line saying how many kept imports are.
    @MainActor public static func modelReadingRetrainingRecord(repositoryRoot: URL) throws -> AppModel {
        let model = try model(repositoryRoot: repositoryRoot)
        model.retrainingRecordState = .reading(imports: model.snapshotArchive.fileNames().count)
        return model
    }
}
