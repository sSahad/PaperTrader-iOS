//
//  TradeRecord.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation

nonisolated enum TradeSide: String, Codable, Sendable {
    case buy
    case sell

    var title: String {
        switch self {
        case .buy:
            return "Buy"
        case .sell:
            return "Sell"
        }
    }
}

/// A locally executed paper trade.
nonisolated struct TradeRecord: Identifiable, Codable, Equatable, Sendable {

    let id: UUID
    let date: Date
    let side: TradeSide
    let btcQuantity: Decimal
    let price: Decimal
    let quoteAmount: Decimal

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        side: TradeSide,
        btcQuantity: Decimal,
        price: Decimal,
        quoteAmount: Decimal
    ) {
        self.id = id
        self.date = date
        self.side = side
        self.btcQuantity = btcQuantity
        self.price = price
        self.quoteAmount = quoteAmount
    }
}
