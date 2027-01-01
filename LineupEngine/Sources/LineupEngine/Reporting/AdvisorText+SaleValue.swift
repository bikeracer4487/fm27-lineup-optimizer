import Foundation

extension AdvisorText {
    /// What another season is worth for a player who is not in the team, under his reasons on Player Removal: "Keeping
    /// him another season should pay: about 9.8 points expected, 4.0 needed. His value would rise by about $4,650,000,
    /// $3,710,000 after his wage (this tool's estimate, from 102 players' values in your save)."; "Another season is
    /// not likely to pay: …"; or that his world reputation is not in the import.
    public static func saleLines(_ reading: SaleReading, rules: SaleValueRules) -> [String] {
        guard case .outlook(let sale) = reading else {
            return ["His world reputation is not in the import, so what another season is worth is not worked out."]
        }
        func amount(_ value: Double) -> String { saleFigure(abs(value), symbol: rules.symbol) }
        let estimate = "(this tool's estimate, from \(rules.players) players' values in your save)."
        let expected = sale.expectedGrowth < 0.05 ? "no growth expected"
            : "about \(oneDecimal(sale.expectedGrowth)) points expected"
        let needed = oneDecimal(sale.pointsNeeded)
        if sale.pays {
            return ["Keeping him another season should pay: \(expected), \(needed) needed. His value would rise by about "
                    + "\(amount(sale.valueChange)), \(amount(sale.net)) after his wage \(estimate)"]
        }
        let lead = "Another season is not likely to pay: \(expected), \(needed) needed for a year of age and "
            + "\(amount(sale.wageAYear)) in wages."
        // His value may still rise before his wage is counted: only what is left after it is said then.
        let falls = sale.valueChange < 0 ? "\(amount(sale.valueChange)), \(amount(sale.net))" : amount(sale.net)
        return ["\(lead) His value would fall by about \(falls) after his wage \(estimate)"]
    }

    /// An amount to three figures: "$4,650,000", "$87,400".
    static func saleFigure(_ amount: Double, symbol: String) -> String {
        let step = amount >= 1000 ? pow(10, log10(amount).rounded(.down) - 2) : 1
        return Display.money(Int(((amount / step).rounded() * step).rounded()), symbol: symbol)
    }
}
