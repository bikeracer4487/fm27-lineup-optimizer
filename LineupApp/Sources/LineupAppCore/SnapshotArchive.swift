import Foundation
import LineupEngine

/// Keeps each import of a squad whole, one file for each under one folder, so that what the days between matches do
/// to a player can be measured later (`tools/save_study`) and the Loan record can be read from them. The app adds a file
/// here at each import and reads them all only when the Loan record is shown; it never thins, moves or deletes one, so
/// the folder costs nothing at launch.
struct SnapshotArchive: Sendable {
    /// The snapshots folder itself, made when the first snapshot is kept.
    let directory: URL

    init(directory: URL) {
        self.directory = directory
    }

    /// Why a snapshot was not kept, in words for the notice: no file's name, since the file is written under a random
    /// one first and three squads' imports must give one notice.
    enum Failure: Error, Equatable, CustomStringConvertible {
        case folder, file

        var description: String {
            switch self {
            case .folder: "the snapshots folder could not be made"
            case .file: "its file could not be written in the snapshots folder"
            }
        }
    }

    /// Writes the squad as the next snapshot of its day and returns its order: one more than the highest order among
    /// the files already named for that day and squad, so a second import on a day is a second file and a file is
    /// never written over. Other files in the folder are ignored.
    func keep(squad: Squad, day: Day, includes: [FixtureID], players: [Player], takenAt: Date) throws -> Int {
        let fileManager = FileManager.default
        guard (try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)) != nil,
              let names = try? fileManager.contentsOfDirectory(atPath: directory.path) else { throw Failure.folder }
        let start = "\(day.iso)-\(squad.rawValue)-"
        let end = ".json"
        let orders = names.compactMap { name -> Int? in
            guard name.hasPrefix(start), name.hasSuffix(end), name.count > start.count + end.count else { return nil }
            let digits = name.dropFirst(start.count).dropLast(end.count)
            return digits.allSatisfy(\.isASCII) && digits.allSatisfy(\.isNumber) ? Int(digits) : nil
        }
        let order = (orders.max() ?? 0) + 1
        let snapshot = SquadSnapshot(squad: squad, day: day, order: order, takenAt: takenAt, includes: includes, players: players)
        guard let data = try? SquadSnapshot.encoder().encode(snapshot) else { throw Failure.file }
        // Written beside its place and moved there, so a file under a snapshot's name is always whole; the move
        // refuses a name that is taken.
        let temporary = directory.appendingPathComponent(".\(UUID().uuidString).tmp")
        do {
            try data.write(to: temporary)
            try fileManager.moveItem(at: temporary, to: directory.appendingPathComponent(
                SquadSnapshot.fileName(day: day, squad: squad, order: order)))
        } catch {
            try? fileManager.removeItem(at: temporary)
            throw Failure.file
        }
        return order
    }

    /// The snapshot files in the folder, named as `SquadSnapshot.fileName` names them, in name order; none when the
    /// folder is not there or cannot be listed. Other files are not looked at, nor any other folder: the save study's
    /// `snapshots-set-aside` beside this one is the study's.
    func fileNames() -> [String] {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: directory.path) else { return [] }
        return names.filter(Self.isSnapshotName).sorted()
    }

    /// Whether the name is one `SquadSnapshot.fileName` gives: "2030-01-26-firstTeam-2.json".
    static func isSnapshotName(_ name: String) -> Bool {
        guard name.hasSuffix(".json") else { return false }
        let stem = name.dropLast(".json".count)
        let parts = stem.dropFirst(11).split(separator: "-", omittingEmptySubsequences: false)
        guard let day = Day(iso: String(stem.prefix(10))), parts.count == 2,
              let squad = Squad(rawValue: String(parts[0])), parts[1].allSatisfy({ $0.isASCII && $0.isNumber }),
              let order = Int(parts[1]) else { return false }
        return SquadSnapshot.fileName(day: day, squad: squad, order: order) == name
    }

    /// Every snapshot in the folder (`fileNames()`), whole, and the names of the files that could not be read or
    /// decoded, which are skipped and left where they are.
    func readAll() -> (snapshots: [SquadSnapshot], unreadable: [String]) {
        read(fileNames())
    }

    /// The snapshots of the files named, as `readAll()`.
    func read(_ names: [String]) -> (snapshots: [SquadSnapshot], unreadable: [String]) {
        let decoder = SquadSnapshot.decoder()
        var snapshots: [SquadSnapshot] = []
        var unreadable: [String] = []
        for name in names {
            if let data = try? Data(contentsOf: directory.appendingPathComponent(name), options: .mappedIfSafe),
               let snapshot = try? decoder.decode(SquadSnapshot.self, from: data) {
                snapshots.append(snapshot)
            } else {
                unreadable.append(name)
            }
        }
        return (snapshots, unreadable)
    }

    /// The notice for a snapshot that could not be written. The import is not undone for it.
    static func notKept(_ reason: String) -> String {
        "This refresh could not be kept for the save study (\(reason)). The import itself went ahead."
    }
}
