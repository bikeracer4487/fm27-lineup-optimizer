import Foundation
import LineupEngine

/// Where the Loan record is: not read since the last import, being read, ready, or why it could not be read.
public enum LoanRecordState: Equatable, Sendable {
    case notRead
    /// The kept imports found, which are being read: "Reading 381 imports…".
    case reading(imports: Int)
    case ready(LoanRecordReport)
    /// The engine's sentence.
    case failed(String)
}

/// What a read of the kept imports found, for one club: the engine's readings and how many imports they came from.
struct LoanRecordReadings: Sendable {
    let club: String
    let imports: Int
    let readings: [LoanRecordReading]
}

/// What a read off the main actor brings back: the readings, or the engine's sentence for why there are none; and the
/// files that could not be read.
private enum LoanRecordRead: Sendable {
    case read(LoanRecordReadings, unreadable: [String])
    case failed(String, unreadable: [String])
}

/// The Loan record: read from the kept imports off the main actor, and kept until the next import.
extension AppModel {
    /// The folder of the kept imports beside the app's files: the import writes to it and the Loan record reads it.
    var snapshotArchive: SnapshotArchive {
        SnapshotArchive(directory: store.directory.appendingPathComponent("snapshots"))
    }

    /// Reads the kept imports and makes the Loan record. Decoding them and the engine's readings run off the main actor,
    /// while the state says how many imports are being read; the record is then made on the main actor from what was
    /// read, which is kept until the next import, so a second call makes it again without reading. Nothing happens
    /// while a read is going. A read that an import overtook is dropped. Files that could not be read are left out and
    /// named once in a notice. Without a known club nothing is read: a loan out cannot be told from a loan in.
    public func readLoanRecord() async {
        if case .reading = loanRecordState { return }
        guard let club = ownClub else {
            loanRecordState = .failed(AdvisorText.loanRecordClubNotKnown)
            return
        }
        if let held = loanRecordReadings, held.club == club {
            loanRecordState = .ready(loanRecordReport(held))
            return
        }
        let archive = snapshotArchive
        let names = archive.fileNames()
        loanRecordRun &+= 1
        let run = loanRecordRun
        timesLoanRecordRead += 1
        loanRecordState = .reading(imports: names.count)
        let parameters = planParameters
        let read = await Task.detached { () -> LoanRecordRead in
            let found = archive.read(names)
            do {
                let readings = try LoanRecord.readings(from: found.snapshots, ownClub: club, parameters: parameters)
                return .read(LoanRecordReadings(club: club, imports: found.snapshots.count, readings: readings),
                             unreadable: found.unreadable)
            } catch {
                return .failed(ErrorDescriptions.describe(error), unreadable: found.unreadable)
            }
        }.value
        guard run == loanRecordRun else { return }

        let unreadable: [String]
        switch read {
        case .read(let readings, let names):
            loanRecordReadings = readings
            loanRecordState = .ready(loanRecordReport(readings))
            unreadable = names
        case .failed(let sentence, let names):
            loanRecordState = .failed(sentence)
            unreadable = names
        }
        if !unreadable.isEmpty {
            let text = AdvisorText.loanRecordUnreadable(unreadable)
            if !notices.contains(where: { $0.text == text }) { notice(text) }
        }
    }

    /// Whether the record is to be read: it has not been since the last import. The screen reads it when shown.
    public var loanRecordIsUnread: Bool {
        if case .notRead = loanRecordState { true } else { false }
    }

    /// The record made from what was read, with the club leagues and the app's own rules as they are now.
    func loanRecordReport(_ held: LoanRecordReadings) -> LoanRecordReport {
        LoanRecord.report(readings: held.readings, imports: held.imports, clubLeagues: loans.clubLeagues,
                          leagues: loanLeagues, rules: planParameters.loanOutRules.value.record.value)
    }

    /// After a change of the club leagues: the record, when it is showing, made again from what was read.
    func remakeLoanRecord() {
        guard case .ready = loanRecordState, let held = loanRecordReadings else { return }
        guard held.club == ownClub else { return forgetLoanRecord() }
        loanRecordState = .ready(loanRecordReport(held))
    }

    /// After an import, or a change of club: what was read is dropped, and so is a read still going.
    func forgetLoanRecord() {
        loanRecordRun &+= 1
        loanRecordReadings = nil
        if case .notRead = loanRecordState { return }
        loanRecordState = .notRead
    }

    /// The Loan record's sheet for one measure, with the app's table of leagues and its rules.
    public func loanRecordSheet(_ report: LoanRecordReport, measure: LoanRecordMeasure) -> LoanRecordSheet {
        LoanRecordPresentation.sheet(report, measure: measure, leagues: loanLeagues, parameters: planParameters)
    }
}
