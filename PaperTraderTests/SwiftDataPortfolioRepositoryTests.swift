//
//  SwiftDataPortfolioRepositoryTests.swift
//  PaperTraderTests
//
//  Created by Sahad on 20/12/2026.
//

import XCTest
@testable import PaperTrader

@MainActor
final class SwiftDataPortfolioRepositoryTests: XCTestCase {

    func testInitialLoadCreatesDefaultPortfolio() async throws {
        let repository = try SwiftDataPortfolioRepository(inMemory: true)
        let loaded = try await repository.load()

        XCTAssertEqual(loaded, Portfolio.initial)
    }

    func testSaveAndReloadPersistsWalletsAndSortedTrades() async throws {
        let repository = try SwiftDataPortfolioRepository(inMemory: true)

        let olderTrade = TradeRecord(
            date: Date(timeIntervalSince1970: 1_700_000_000),
            side: .buy,
            btcQuantity: Decimal(string: "0.05")!,
            price: Decimal(50_000),
            quoteAmount: Decimal(2_500)
        )
        let newerTrade = TradeRecord(
            date: Date(timeIntervalSince1970: 1_700_000_500),
            side: .sell,
            btcQuantity: Decimal(string: "0.02")!,
            price: Decimal(55_000),
            quoteAmount: Decimal(1_100)
        )

        let portfolioToSave = Portfolio(
            cashUSD: Decimal(8_600),
            btc: Decimal(string: "0.03")!,
            trades: [olderTrade, newerTrade] // Deliberately unsorted
        )

        try await repository.save(portfolioToSave)
        let reloaded = try await repository.load()

        XCTAssertEqual(reloaded.cashUSD, Decimal(8_600))
        XCTAssertEqual(reloaded.btc, Decimal(string: "0.03")!)
        XCTAssertEqual(reloaded.trades.count, 2)
        // Repository must return newest trade first
        XCTAssertEqual(reloaded.trades.first?.id, newerTrade.id)
        XCTAssertEqual(reloaded.trades.last?.id, olderTrade.id)
    }

    func testResetOverwritesExistingTradesAndBalances() async throws {
        let repository = try SwiftDataPortfolioRepository(inMemory: true)

        let tradedPortfolio = Portfolio(
            cashUSD: Decimal(5_000),
            btc: Decimal(string: "0.1")!,
            trades: [
                TradeRecord(
                    side: .buy,
                    btcQuantity: Decimal(string: "0.1")!,
                    price: Decimal(50_000),
                    quoteAmount: Decimal(5_000)
                )
            ]
        )

        try await repository.save(tradedPortfolio)
        try await repository.save(.initial)

        let reloaded = try await repository.load()
        XCTAssertEqual(reloaded, Portfolio.initial)
        XCTAssertTrue(reloaded.trades.isEmpty)
    }
}
