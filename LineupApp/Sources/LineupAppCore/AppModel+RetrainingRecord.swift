import Foundation
import LineupEngine

/// Where the retraining record is: not read since the last import, being read, ready, or why it could not be read.
public enum RetrainingRecordState: Equatable, Sendable {
    case notRead
    /// The kept imports found, which are being read.
    case reading(imports: Int)
    case ready(RetrainingRecordReport)
    /// The engine's sentence.
    case failed(String)
}

/// What a read of the kept imports found, for one club: the engine's readings and how many imports they came from.
struct RetrainingRecordReadings: Sendable {
    let club: String
    let imports: Int
    let readings: [RetrainingReading]
}

/// The retraining record: read from the kept imports off the main actor, and kept until the next import.
extension AppModel {
    /// Reads the kept imports and makes the retraining record. Decoding them and the engine's readings run off the main
    /// actor, while the state says how many imports are being read; the record is then made on the main actor from
    /// what was read, which is kept until the next import, so a second call makes it again without reading. Nothing
    /// happens while a read is going. A read that an import overtook is dropped. Files that could not be read are left
    /// out and named once in a notice. Without a known club nothing is read: a player on loan here cannot be told from
    /// the club's own.
    public func readRetrainingRecord() async {
        if case .reading = retrainingRecordState { return }
        guard let club = ownClub else {
            retrainingRecordState = .failed(AdvisorText.retrainingRecordClubNotKnown)
            return
        }
        if let held = retrainingRecordReadings, held.club == club {
            makeRetrainingRecord(held)
            return
        }
        let archive = snapshotArchive
        let names = archive.fileNames()
        retrainingRecordRun &+= 1
        let run = retrainingRecordRun
        timesRetrainingRecordRead += 1
        retrainingRecordState = .reading(imports: names.count)
        let read = await Task.detached { () -> (RetrainingRecordReadings, [String]) in
            let found = archive.read(names)
            let readings = RetrainingRecord.readings(from: found.snapshots, ownClub: club)
            return (RetrainingRecordReadings(club: club, imports: found.snapshots.count, readings: readings), found.unreadable)
        }.value
        guard run == retrainingRecordRun else { return }
        retrainingRecordReadings = read.0
        makeRetrainingRecord(read.0)
        if !read.1.isEmpty {
            let text = AdvisorText.retrainingRecordUnreadable(read.1)
            if !notices.contains(where: { $0.text == text }) { notice(text) }
        }
    }

    /// Whether the record has not been read since the last import: the tab's task follows it, so an import while the
    /// tab shows reads the record again (`retrainingRecordShown()`).
    public var retrainingRecordIsUnread: Bool {
        if case .notRead = retrainingRecordState { true } else { false }
    }

    /// The Record tab is shown: opened, or its record dropped by an import while it shows. The kept imports are read
    /// when the record has not been read since the last import or the last read failed; a record that is ready is made
    /// again from what was read, since a retraining may have been accepted or stopped since. Nothing while it is being
    /// read.
    public func retrainingRecordShown() async {
        switch retrainingRecordState {
        case .notRead, .failed: await readRetrainingRecord()
        case .ready:
            if let held = retrainingRecordReadings, held.club == ownClub { makeRetrainingRecord(held) }
        case .reading: return
        }
    }

    /// Makes the record from what was read, with the retrainings under way and past, the confirmed line-ups and the
    /// squads as they are now, and keeps its paces with the retrainings when they have changed: the Retraining tab's
    /// weeks use them. The paces do not reach the planner, so nothing is planned again; the suggestions and the review
    /// of the retrainings under way are worked out again when next read.
    private func makeRetrainingRecord(_ held: RetrainingRecordReadings) {
        do {
            let report = try RetrainingRecord.report(
                readings: held.readings, imports: held.imports, retrainings: training.everyRetraining,
                confirmed: history.map(\.lineup), players: squad.book.allPlayers, names: training.names,
                parameters: planParameters)
            retrainingRecordState = .ready(report)
            if report.paces != training.paces {
                changeTraining(replanning: false) { $0.paces = report.paces }
                adviceCache?.retrainingReview = nil
                adviceCache?.retrainingOptions = nil
                adviceCache?.squadPlan = [:]
            }
        } catch {
            retrainingRecordState = .failed(ErrorDescriptions.describe(error))
        }
    }

    /// After an import, or a change of club: what was read is dropped, and so is a read still going.
    func forgetRetrainingRecord() {
        retrainingRecordRun &+= 1
        retrainingRecordReadings = nil
        if case .notRead = retrainingRecordState { return }
        retrainingRecordState = .notRead
    }

    /// The Record tab's sheet, with the app's rules.
    public func retrainingRecordSheet(_ report: RetrainingRecordReport) -> RetrainingRecordSheet {
        RetrainingRecordPresentation.sheet(report, parameters: planParameters)
    }
}
