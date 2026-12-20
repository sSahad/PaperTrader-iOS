//
//  PaperTraderTests.swift
//  PaperTraderTests
//
//  Created by Sahad on 19/12/2026.
//

import XCTest
@testable import PaperTrader

final class PaperTraderTests: XCTestCase {
    private let engine = PaperTradingEngine()

    func testInitialPortfolioStartsWithTenThousandUSDAndZeroBTC() {
        let portfolio = Portfolio.initial
        XCTAssertEqual(portfolio.cashUSD, Decimal(10_000))
        XCTAssertEqual(portfolio.btc, .zero)
        XCTAssertTrue(portfolio.trades.isEmpty)
    }

    func testBuyDeductsUSDAndAddsRoundedDownBTC() throws {
        // $1,000 at $60,000 = 0.0166666666... -> rounds down to 0.01666666 BTC
        let updated = try engine.execute(
            side: .buy,
            amount: Decimal(1_000),
            price: Decimal(60_000),
            portfolio: .initial
        )

        XCTAssertEqual(updated.cashUSD, Decimal(9_000))
        XCTAssertEqual(updated.btc, Decimal(string: "0.01666666"))
        XCTAssertEqual(updated.trades.count, 1)
        XCTAssertEqual(updated.trades.first?.side, .buy)
        XCTAssertEqual(updated.trades.first?.quoteAmount, Decimal(1_000))
    }

    func testSellDeductsBTCAndAddsRoundedDownUSD() throws {
        var portfolio = Portfolio.initial
        portfolio.cashUSD = Decimal(5_000)
        portfolio.btc = Decimal(string: "0.10000000")!

        // 0.05123456 BTC * $60,000 = $3,074.0736 -> rounds down to $3,074.07
        let sellAmount = Decimal(string: "0.05123456")!
        let updated = try engine.execute(
            side: .sell,
            amount: sellAmount,
            price: Decimal(60_000),
            portfolio: portfolio
        )

        XCTAssertEqual(updated.btc, Decimal(string: "0.04876544"))
        XCTAssertEqual(updated.cashUSD, Decimal(string: "8074.07"))
        XCTAssertEqual(updated.trades.count, 1)
        XCTAssertEqual(updated.trades.first?.side, .sell)
    }

    func testChronologicalLedgerPrependsNewestTradeFirst() throws {
        let firstDate = Date(timeIntervalSince1970: 1_700_000_000)
        let secondDate = Date(timeIntervalSince1970: 1_700_000_060)

        let afterFirst = try engine.execute(
            side: .buy,
            amount: Decimal(500),
            price: Decimal(50_000),
            portfolio: .initial,
            date: firstDate
        )

        let afterSecond = try engine.execute(
            side: .sell,
            amount: Decimal(string: "0.005")!,
            price: Decimal(52_000),
            portfolio: afterFirst,
            date: secondDate
        )

        XCTAssertEqual(afterSecond.trades.count, 2)
        XCTAssertEqual(afterSecond.trades[0].side, .sell)
        XCTAssertEqual(afterSecond.trades[0].date, secondDate)
        XCTAssertEqual(afterSecond.trades[1].side, .buy)
        XCTAssertEqual(afterSecond.trades[1].date, firstDate)
    }

    func testRejectsBuyBelowMinimumOneDollar() {
        let dustAmount = Decimal(string: "0.99")!

        XCTAssertThrowsError(
            try engine.execute(
                side: .buy,
                amount: dustAmount,
                price: Decimal(50_000),
                portfolio: .initial
            )
        ) { error in
            XCTAssertEqual(
                error as? PaperTradingError,
                .amountTooSmall(minimumDescription: "$1.00 USD")
            )
        }
    }

    func testRejectsSellBelowMinimumBTC() {
        var portfolio = Portfolio.initial
        portfolio.btc = Decimal(1)

        let dustBTC = Decimal(string: "0.000009")!

        XCTAssertThrowsError(
            try engine.execute(
                side: .sell,
                amount: dustBTC,
                price: Decimal(50_000),
                portfolio: portfolio
            )
        ) { error in
            XCTAssertEqual(
                error as? PaperTradingError,
                .amountTooSmall(minimumDescription: "0.00001 BTC")
            )
        }
    }

    func testRejectsExcessiveDecimalPlaces() {
        let tooManyUSDDecimals = Decimal(string: "10.123")!
        XCTAssertThrowsError(
            try engine.execute(
                side: .buy,
                amount: tooManyUSDDecimals,
                price: Decimal(50_000),
                portfolio: .initial
            )
        ) { error in
            XCTAssertEqual(
                error as? PaperTradingError,
                .tooManyDecimalPlaces(maxDecimals: 2)
            )
        }

        var portfolio = Portfolio.initial
        portfolio.btc = Decimal(1)
        let tooManyBTCDecimals = Decimal(string: "0.123456789")!
        XCTAssertThrowsError(
            try engine.execute(
                side: .sell,
                amount: tooManyBTCDecimals,
                price: Decimal(50_000),
                portfolio: portfolio
            )
        ) { error in
            XCTAssertEqual(
                error as? PaperTradingError,
                .tooManyDecimalPlaces(maxDecimals: 8)
            )
        }
    }

    func testRejectsInsufficientBalances() {
        XCTAssertThrowsError(
            try engine.execute(
                side: .buy,
                amount: Decimal(10_001),
                price: Decimal(50_000),
                portfolio: .initial
            )
        ) { error in
            XCTAssertEqual(error as? PaperTradingError, .insufficientCash)
        }

        XCTAssertThrowsError(
            try engine.execute(
                side: .sell,
                amount: Decimal(string: "0.01")!,
                price: Decimal(50_000),
                portfolio: .initial
            )
        ) { error in
            XCTAssertEqual(error as? PaperTradingError, .insufficientBitcoin)
        }
    }

    func testDynamicPortfolioValueCalculation() {
        var portfolio = Portfolio.initial
        portfolio.cashUSD = Decimal(4_000)
        portfolio.btc = Decimal(string: "0.15")!

        XCTAssertNil(portfolio.totalValueUSD(currentPrice: nil))
        XCTAssertEqual(
            portfolio.totalValueUSD(currentPrice: Decimal(60_000)),
            Decimal(13_000) // $4,000 + (0.15 * $60,000)
        )
    }
}
