import AppKit
import Foundation
import LineupAppCore
import LineupEngine

/// The world outside the app's files, as the running app sees it: the Mac's clock, the clipboard (read only, except
/// that the refresh copies to it and puts it back), FMRTE's settings file and FMRTE's window, which the refresh drives.
public enum LiveEnvironment {
    /// Where the app keeps its files: `~/Library/Application Support/FM27 Lineup Optimizer/`.
    public static var storeDirectory: URL {
        URL.applicationSupportDirectory.appendingPathComponent("FM27 Lineup Optimizer", isDirectory: true)
    }

    /// Where FMRTE keeps its settings: `~/Library/Application Support/FMRTE27/config.json`.
    public static var fmrteConfigFile: URL {
        URL.applicationSupportDirectory.appendingPathComponent("FMRTE27/config.json")
    }

    /// Where the Loan Scout plugin writes the bids: `BepInEx/LoanScout/bids.json` in the game's folder.
    public static var loanBidsFile: URL {
        URL.applicationSupportDirectory.appendingPathComponent(
            "Steam/steamapps/common/Football Manager 27/FM27-BepInEx/BepInEx/LoanScout/bids.json")
    }

    /// `fmrteConfigFile` with the home folder written as "~".
    public static var fmrteConfigFileForDisplay: String {
        NSString(string: fmrteConfigFile.path).abbreviatingWithTildeInPath
    }

    public static func make() -> AppEnvironment {
        AppEnvironment(
            today: { today() },
            clipboard: { NSPasteboard.general.string(forType: .string) },
            fmrteConfig: { path in
                let file = path.map { URL(fileURLWithPath: NSString(string: $0).expandingTildeInPath) } ?? fmrteConfigFile
                // A missing file throws Cocoa's file-not-found error, which the model turns into a sentence naming the path.
                return try Data(contentsOf: file)
            },
            fmrte: LiveFMRTE(),
            loanBids: {
                // Read only; the game's plugin writes it whole, then puts it in place.
                guard FileManager.default.fileExists(atPath: loanBidsFile.path) else { return nil }
                let written = try FileManager.default.attributesOfItem(atPath: loanBidsFile.path)[.modificationDate] as? Date
                return (try Data(contentsOf: loanBidsFile), written ?? .distantPast)
            })
    }

    /// Today in the Mac's own calendar and time zone.
    public static func today() -> Day {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        guard let year = parts.year, let month = parts.month, let day = parts.day,
              let today = Day(year: year, month: month, day: day) else {
            fatalError("The Mac's calendar gave a date that does not exist.")
        }
        return today
    }
}
