import Foundation
import LineupEngine

/// A column after a row's name: its label, and whether its figures are short (an age, a count of weeks or starts).
public struct RecordGridColumn: Equatable, Sendable {
    public let label: String
    public let isSmall: Bool
}

/// A row of a record's table: a name, the engine's note under it, and a figure for each column.
public struct RecordGridRow: Equatable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let note: String?
    public let cells: [String]
    /// The row as said to assistive technology: the name, the note, then each figure after its column's label.
    public let spokenText: String
}

/// One table of a record: its heading, the columns' labels, the rows, and the engine's sentence for when it has none.
public struct RecordGrid: Equatable, Sendable {
    public let heading: String
    public let columns: [RecordGridColumn]
    public let rows: [RecordGridRow]
    public let emptyText: String?

    init(heading: String, columns: [RecordGridColumn], rows: [(id: String, name: String, note: String?, cells: [String])],
         emptyText: String? = nil) {
        self.heading = heading
        self.columns = columns
        self.rows = rows.map { row in
            let figures = zip(columns, row.cells).map { "\($0.label) \($1)" }
            return RecordGridRow(id: row.id, name: row.name, note: row.note, cells: row.cells,
                                 spokenText: ([row.name] + [row.note].compactMap { $0 } + figures).joined(separator: ", "))
        }
        self.emptyText = rows.isEmpty ? emptyText : nil
    }
}

/// The Record tab: the engine's passage, the owner's retrainings by age band and one by one, then every run of rises by
/// age band and one by one.
public struct RetrainingRecordSheet: Equatable, Sendable {
    public let intro: [String]
    public let runBands: RecordGrid
    public let runs: RecordGrid
    public let spellBands: RecordGrid
    public let spells: RecordGrid
}

public enum RetrainingRecordPresentation {
    public static let title = "Record"
    public static let runBandsHeading = "Your retrainings, by age"
    public static let runsHeading = "Your retrainings"
    public static let spellBandsHeading = "Learnt by playing, by age"
    public static let spellsHeading = "Learnt by playing"
    /// A figure there is none of.
    public static let noFigure = "\u{2014}"

    private static let age = RecordGridColumn(label: "Age", isSmall: true)
    private static let versatility = RecordGridColumn(label: "Versatility", isSmall: false)
    private static let rating = RecordGridColumn(label: "Rating there", isSmall: false)
    private static let weeks = RecordGridColumn(label: "Weeks", isSmall: true)
    private static let starts = RecordGridColumn(label: "Starts there", isSmall: true)
    private static let pace = RecordGridColumn(label: "Points a week", isSmall: false)
    private static let estimate = RecordGridColumn(label: "Estimate's points a week", isSmall: false)

    /// The engine's line while the kept imports are read: "Reading 381 imports…".
    public static func readingLine(imports: Int) -> String {
        AdvisorText.loanRecordReading(imports: imports)
    }

    static func figure(_ pointsPerWeek: Double) -> String { String(format: "%.2f", pointsPerWeek) }
    static func whole(_ value: Int?) -> String { value.map(String.init) ?? noFigure }
    /// The whole weeks between two days, at least one.
    static func weeks(from start: Day, to end: Day) -> String {
        String(max(1, Int((Double(start.days(to: end)) / 7).rounded())))
    }

    public static func sheet(_ report: RetrainingRecordReport, parameters: EngineParameters) -> RetrainingRecordSheet {
        let rules = parameters.retrainingRecordRules.value
        /// Each band's name, which needs the age the band before it ends at.
        func named(_ bands: [BandPace]) -> [(name: String, band: BandPace)] {
            bands.enumerated().map { index, band in
                (AdvisorText.name(band.band, after: index == 0 ? nil : bands[index - 1].band.upToAge), band)
            }
        }
        let runBands = RecordGrid(
            heading: runBandsHeading,
            columns: [RecordGridColumn(label: "Retrainings", isSmall: false), pace, estimate],
            rows: named(report.runBands).map { name, band in
                (name, name, AdvisorText.bandStanding(band, rules: rules),
                 [String(band.count), band.count == 0 ? noFigure : figure(band.pointsPerWeek),
                  band.estimatedPointsPerWeek.map(figure) ?? noFigure])
            })
        let runs = RecordGrid(
            heading: runsHeading, columns: [age, versatility, rating, weeks, starts, pace, estimate],
            rows: report.runs.map { run in
                ("\(run.player.key)|\(run.position.rawValue)|\(run.start.iso)", run.name, AdvisorText.retrainingRunNote(run),
                 [whole(run.age), whole(run.versatility), "\(run.from) to \(run.to)", weeks(from: run.start, to: run.end),
                  String(run.starts), figure(run.pointsPerWeek), run.estimatedPointsPerWeek.map(figure) ?? noFigure])
            },
            emptyText: AdvisorText.noRetrainingRuns(rules))
        let spellBands = RecordGrid(
            heading: spellBandsHeading, columns: [RecordGridColumn(label: "Spells", isSmall: false), pace],
            rows: named(report.spellBands).map { name, band in
                (name, name, nil, [String(band.count), band.count == 0 ? noFigure : figure(band.pointsPerWeek)])
            })
        let spells = RecordGrid(
            heading: spellsHeading, columns: [age, versatility, rating, weeks, starts, pace],
            rows: report.spells.map { spell in
                ("\(spell.player.key)|\(spell.position.rawValue)|\(spell.start.iso)", spell.name,
                 AdvisorText.retrainingSpellNote(spell),
                 [String(spell.age), whole(spell.versatility), "\(spell.from) to \(spell.to)",
                  weeks(from: spell.start, to: spell.end), String(spell.starts), figure(spell.pointsPerWeek)])
            },
            emptyText: AdvisorText.noRetrainingSpells)
        return RetrainingRecordSheet(intro: AdvisorText.retrainingRecordIntro(rules), runBands: runBands, runs: runs,
                                     spellBands: spellBands, spells: spells)
    }
}
