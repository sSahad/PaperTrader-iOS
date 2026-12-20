//
//  DashboardViewModelTests.swift
//  PaperTraderTests
//
//  Created by Sahad on 20/12/2026.
//

import XCTest
@testable import PaperTrader

private final class MockMarketDataService: MarketDataService {
    var candlesResult: Result<[Candle], Error> = .success([])
    var fetchCandlesCallCount = 0
    private var continuation: AsyncThrowingStream<MarketTick, Error>.Continuation?

    func fetchCandles() async throws -> [Candle] {
        fetchCandlesCallCount += 1
        return try candlesResult.get()
    }

    func priceStream() async -> AsyncThrowingStream<MarketTick, Error> {
        AsyncThrowingStream { continuation in
            self.continuation = continuation
        }
    }

    func emitTick(price: Decimal, time: Date = Date()) {
        continuation?.yield(MarketTick(price: price, time: time))
    }

    func failStream() {
        continuation?.finish(throwing: MarketDataError.invalidResponse)
    }
}

@MainActor
final class DashboardViewModelTests: XCTestCase {

    func testBlocksTradeWhenConnectionIsNotLive() async throws {
        let mockMarket = MockMarketDataService()
        let repository = try SwiftDataPortfolioRepository(inMemory: true)
        let viewModel = DashboardViewModel(
            marketService: mockMarket,
            portfolioRepository: repository
        )

        viewModel.start()
        try await Task.sleep(for: .milliseconds(50))

        // Attempt trade before any WebSocket tick arrives
        await viewModel.executeTrade(side: .buy, amountText: "100")

        XCTAssertEqual(
            viewModel.tradeError,
            PaperTradingError.staleMarketPrice.errorDescription
        )
        XCTAssertEqual(viewModel.portfolio?.cashUSD, Decimal(10_000))
    }

    func testExecutesTradeWhenLiveAndPersistsToRepository() async throws {
        let mockMarket = MockMarketDataService()
        let repository = try SwiftDataPortfolioRepository(inMemory: true)
        let viewModel = DashboardViewModel(
            marketService: mockMarket,
            portfolioRepository: repository
        )

        viewModel.start()
        try await Task.sleep(for: .milliseconds(50))

        mockMarket.emitTick(price: Decimal(50_000))
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertTrue(viewModel.isLiveConnection)

        await viewModel.executeTrade(side: .buy, amountText: "2500")

        XCTAssertNil(viewModel.tradeError)
        XCTAssertEqual(viewModel.portfolio?.cashUSD, Decimal(7_500))
        XCTAssertEqual(viewModel.portfolio?.btc, Decimal(string: "0.05"))

        let persisted = try await repository.load()
        XCTAssertEqual(persisted.cashUSD, Decimal(7_500))
        XCTAssertEqual(persisted.trades.count, 1)
    }

    func testRetriesLoadingCandlesAutomaticallyWhenSocketConnects() async throws {
        let mockMarket = MockMarketDataService()
        // Simulate offline failure on initial launch
        mockMarket.candlesResult = .failure(MarketDataError.invalidResponse)

        let repository = try SwiftDataPortfolioRepository(inMemory: true)
        let viewModel = DashboardViewModel(
            marketService: mockMarket,
            portfolioRepository: repository
        )

        viewModel.start()
        try await Task.sleep(for: .milliseconds(50))

        XCTAssertTrue(viewModel.candles.isEmpty)
        XCTAssertEqual(mockMarket.fetchCandlesCallCount, 1)

        // Restore network & emit live tick -> should trigger candle retry
        let sampleCandle = Candle(
            time: Date(),
            open: 50_000,
            high: 50_100,
            low: 49_900,
            close: 50_050
        )
        mockMarket.candlesResult = .success([sampleCandle])
        mockMarket.emitTick(price: Decimal(50_050))
        try await Task.sleep(for: .milliseconds(100))

        XCTAssertEqual(mockMarket.fetchCandlesCallCount, 2)
        XCTAssertEqual(viewModel.candles.count, 1)
    }

    func testResetPortfolioRestoresInitialBalances() async throws {
        let mockMarket = MockMarketDataService()
        let repository = try SwiftDataPortfolioRepository(inMemory: true)
        let viewModel = DashboardViewModel(
            marketService: mockMarket,
            portfolioRepository: repository
        )

        viewModel.start()
        try await Task.sleep(for: .milliseconds(50))

        mockMarket.emitTick(price: Decimal(50_000))
        try await Task.sleep(for: .milliseconds(50))

        await viewModel.executeTrade(side: .buy, amountText: "1000")
        XCTAssertEqual(viewModel.portfolio?.cashUSD, Decimal(9_000))

        await viewModel.resetPortfolio()
        XCTAssertEqual(viewModel.portfolio, Portfolio.initial)
    }
}
