//
//  SwiftDataModels.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation
import SwiftData

@Model
final class PortfolioEntity {
    @Attribute(.unique) var id: String
    var cashUSD: Decimal
    var btc: Decimal

    @Relationship(deleteRule: .cascade, inverse: \TradeRecordEntity.portfolio)
    var trades: [TradeRecordEntity]

    init(
        id: String = "default_portfolio",
        cashUSD: Decimal = Decimal(10_000),
        btc: Decimal = .zero,
        trades: [TradeRecordEntity] = []
    ) {
        self.id = id
        self.cashUSD = cashUSD
        self.btc = btc
        self.trades = trades
    }
}

@Model
final class TradeRecordEntity {
    @Attribute(.unique) var id: UUID
    var date: Date
    var sideRawValue: String
    var btcQuantity: Decimal
    var price: Decimal
    var quoteAmount: Decimal
    var portfolio: PortfolioEntity?

    init(
        id: UUID,
        date: Date,
        sideRawValue: String,
        btcQuantity: Decimal,
        price: Decimal,
        quoteAmount: Decimal,
        portfolio: PortfolioEntity? = nil
    ) {
        self.id = id
        self.date = date
        self.sideRawValue = sideRawValue
        self.btcQuantity = btcQuantity
        self.price = price
        self.quoteAmount = quoteAmount
        self.portfolio = portfolio
    }
}
