//
//  Portfolio.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation

/// The complete local paper-trading account.
nonisolated struct Portfolio: Codable, Equatable, Sendable {
    var cashUSD: Decimal
    var btc: Decimal
    var trades: [TradeRecord]

    static let initial = Portfolio(
        cashUSD: Decimal(10_000),
        btc: .zero,
        trades: []
    )

    func totalValueUSD(currentPrice: Decimal?) -> Decimal? {
        guard let currentPrice else {
            return nil
        }

        return cashUSD + (btc * currentPrice)
    }
}
