//
//  PaperTradingEngine.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation

/// Pure business logic for executing local paper trades.
///
/// This type does not perform networking or persistence. It takes a portfolio
/// and returns an updated copy, which makes it straightforward to unit test.
struct PaperTradingEngine {
    func execute(
        side: TradeSide,
        amount: Decimal,
        price: Decimal,
        portfolio: Portfolio,
        date: Date = Date()
    ) throws -> Portfolio {
        guard amount > .zero else {
            throw PaperTradingError.invalidAmount
        }

        guard price > .zero else {
            throw PaperTradingError.invalidPrice
        }

        var updatedPortfolio = portfolio

        switch side {
        case .buy:
            // The buy amount is entered in USD.
            guard amount <= portfolio.cashUSD else {
                throw PaperTradingError.insufficientCash
            }

            let btcQuantity = amount / price

            updatedPortfolio.cashUSD -= amount
            updatedPortfolio.btc += btcQuantity
            updatedPortfolio.trades.insert(
                TradeRecord(
                    date: date,
                    side: .buy,
                    btcQuantity: btcQuantity,
                    price: price,
                    quoteAmount: amount
                ),
                at: 0
            )

        case .sell:
            // The sell amount is entered in BTC.
            guard amount <= portfolio.btc else {
                throw PaperTradingError.insufficientBitcoin
            }

            let proceeds = amount * price

            updatedPortfolio.btc -= amount
            updatedPortfolio.cashUSD += proceeds
            updatedPortfolio.trades.insert(
                TradeRecord(
                    date: date,
                    side: .sell,
                    btcQuantity: amount,
                    price: price,
                    quoteAmount: proceeds
                ),
                at: 0
            )
        }

        return updatedPortfolio
    }
}
