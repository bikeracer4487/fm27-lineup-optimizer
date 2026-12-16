import LineupEngine

extension AppModel {
    /// Sets the club's training facilities from what was typed: a whole number from 1 to 20 is kept, an empty field
    /// sets it back to not set, and anything else keeps the earlier value and shows the engine's refusal. Young
    /// players' reach is then worked out again.
    public func setTrainingFacilities(_ typed: String) {
        switch AppSettings.readTrainingFacilities(typed) {
        case .level(let level):
            guard level != settings.trainingFacilities else { return }
            var changed = settings
            changed.trainingFacilities = level
            update(changed)
        case .refused:
            notices.append(Notice(text: AdvisorText.trainingFacilitiesRefused(typed)))
        }
    }

    /// Takes the reputation typed for one of the English leagues: a whole number from 0 to 200 is kept; an empty field,
    /// or the bundled figure itself, goes back to the bundled figure; anything else, or a league that is not one of the
    /// English ones, is refused with a notice and the earlier figure kept. The table of leagues is made again and the
    /// advice worked out again.
    public func setEnglishReputation(_ typed: String, for league: String) {
        guard let bundled = bundledLoanLeagues.english.first(where: { $0.name == league }) else {
            notices.append(Notice(text: ErrorDescriptions.describe(LoanLeagueError.reputationNotSettable(league: league))))
            return
        }
        switch AppSettings.readWhole(typed, in: AppSettings.reputationRange) {
        case .number(let figure):
            var typedFigures = settings.englishLeagueReputations ?? [:]
            typedFigures[league] = figure == bundled.reputation ? nil : figure
            let kept = typedFigures.isEmpty ? nil : typedFigures
            guard kept != settings.englishLeagueReputations else { return }
            var changed = settings
            changed.englishLeagueReputations = kept
            update(changed)
        case .refused:
            notices.append(Notice(text: AdvisorText.leagueReputationRefused(typed)))
        }
    }

    /// The table of leagues with the Settings' English reputations laid over the bundled ones; the bundled table, with
    /// what is wrong, when they cannot be used (a file changed by hand).
    static func loanLeagues(bundled: LoanLeagueCatalog, settings: AppSettings) -> (table: LoanLeagueCatalog, problem: String?) {
        do {
            return (try bundled.settingReputations(settings.englishLeagueReputations ?? [:],
                                                   tiers: LoanOutRules.fm27.tiers.value), nil)
        } catch {
            return (bundled, ErrorDescriptions.describe(error))
        }
    }
}
