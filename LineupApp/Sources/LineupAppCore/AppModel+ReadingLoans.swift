import Foundation
import LineupEngine

extension AppModel {
    /// Fills the loans of readings saved before loans were recorded from the kept imports, so a player back from a loan
    /// is not judged on matches played while he was away (16 December 2026). Reads the imports off the main actor, once
    /// a launch, and only when some reading lacks its loan; with something filled, saves the readings and plans again.
    public func fillReadingLoans() async {
        guard !readingLoansFilled else { return }
        readingLoansFilled = true
        guard fitness.readings.values.contains(where: { $0.contains { !$0.loanKnown } }) else { return }
        let archive = snapshotArchive
        let names = archive.fileNames()
        guard !names.isEmpty else { return }
        let snapshots = await Task.detached { archive.read(names).snapshots }.value
        // Applied to the readings as they stand now: an import while reading has added readings that know their loan.
        var state = fitness
        guard state.fillLoans(from: snapshots) else { return }
        fitness = state
        save(.fitness)
        replan()
    }
}
