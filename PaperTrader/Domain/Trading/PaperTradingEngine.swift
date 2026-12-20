//
//  PaperTradingEngine.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation

nonisolated struct PaperTradingEngine: Sendable {
    static let minimumBuyUSD = Decimal(string: "1.00", locale: Locale(identifier: "en_US_POSIX"))!
    static let minimumSellBTC = Decimal(string: "0.00001", locale: Locale(identifier: "en_US_POSIX"))!
    static let maxUSDDecimals = 2
    static let maxBTCDecimals = 8

    func validateInput(
        side: TradeSide,
        amount: Decimal,
        portfolio: Portfolio
    ) -> PaperTradingError? {
        guard amount > .zero else {
            return .invalidAmount
        }

        let maxDecimals = side == .buy ? Self.maxUSDDecimals : Self.maxBTCDecimals
        if decimalPlaces(of: amount) > maxDecimals {
            return .tooManyDecimalPlaces(maxDecimals: maxDecimals)
        }

        switch side {
        case .buy:
            if amount < Self.minimumBuyUSD {
                return .amountTooSmall(minimumDescription: "$1.00 USD")
            }
            if amount > portfolio.cashUSD {
                return .insufficientCash
            }
        case .sell:
            if amount < Self.minimumSellBTC {
                return .amountTooSmall(minimumDescription: "0.00001 BTC")
            }
            if amount > portfolio.btc {
                return .insufficientBitcoin
            }
        }

        return nil
    }

    func execute(
        side: TradeSide,
        amount: Decimal,
        price: Decimal,
        portfolio: Portfolio,
        date: Date = Date()
    ) throws -> Portfolio {
        guard price > .zero else {
            throw PaperTradingError.invalidPrice
        }

        if let validationError = validateInput(side: side, amount: amount, portfolio: portfolio) {
            throw validationError
        }

        var updatedPortfolio = portfolio

        switch side {
        case .buy:
            let rawBTC = amount / price
            let btcQuantity = roundDown(rawBTC, scale: Self.maxBTCDecimals)

            guard btcQuantity > .zero else {
                throw PaperTradingError.amountTooSmall(minimumDescription: "$1.00 USD")
            }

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
            let rawProceeds = amount * price
            let proceeds = roundDown(rawProceeds, scale: Self.maxUSDDecimals)

            guard proceeds > .zero else {
                throw PaperTradingError.amountTooSmall(minimumDescription: "0.00001 BTC")
            }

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

    private func decimalPlaces(of value: Decimal) -> Int {
        max(0, -value.exponent)
    }

    private func roundDown(_ value: Decimal, scale: Int) -> Decimal {
        var input = value
        var result = Decimal()
        NSDecimalRound(&result, &input, scale, .down)
        return result
    }
}
