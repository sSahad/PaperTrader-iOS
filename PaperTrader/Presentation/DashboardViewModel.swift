//
//  DashboardViewModel.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation
import Combine

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published private(set) var portfolio: Portfolio?
    @Published private(set) var currentPrice: Decimal?
    @Published private(set) var candles: [Candle] = []
    @Published private(set) var connectionStatus = "Connecting…"
    @Published private(set) var isLoadingPortfolio = true
    @Published private(set) var isExecutingTrade = false
    @Published private(set) var tradeError: String?

    private let marketService: MarketDataService
    private let portfolioRepository: PortfolioRepository
    private let tradingEngine: PaperTradingEngine

    private var hasStarted = false

    init(
        marketService: MarketDataService,
        portfolioRepository: PortfolioRepository,
        tradingEngine: PaperTradingEngine = PaperTradingEngine()
    ) {
        self.marketService = marketService
        self.portfolioRepository = portfolioRepository
        self.tradingEngine = tradingEngine
    }

    var portfolioValue: Decimal? {
        portfolio?.totalValueUSD(currentPrice: currentPrice)
    }

    func start() {
        guard !hasStarted else {
            return
        }

        hasStarted = true

        Task {
            await loadPortfolio()
        }

        Task {
            await loadCandles()
        }

        Task {
            await runPriceStream()
        }
    }

    func executeTrade(side: TradeSide, amountText: String) async {
        guard !isExecutingTrade else {
            return
        }

        guard let portfolio else {
            tradeError = "Your portfolio is still loading."
            return
        }

        guard let currentPrice, currentPrice > .zero else {
            tradeError = "Wait for a live market price before placing a trade."
            return
        }

        let normalizedAmount = amountText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")

        guard let amount = Decimal(
            string: normalizedAmount,
            locale: Locale(identifier: "en_US_POSIX")
        ) else {
            tradeError = "Enter a valid number."
            return
        }

        isExecutingTrade = true
        defer { isExecutingTrade = false }

        do {
            let updatedPortfolio = try tradingEngine.execute(
                side: side,
                amount: amount,
                price: currentPrice,
                portfolio: portfolio
            )

            // Update the UI only after persistence succeeds.
            try await portfolioRepository.save(updatedPortfolio)
            self.portfolio = updatedPortfolio
        } catch {
            tradeError = error.localizedDescription
        }
    }

    func dismissTradeError() {
        tradeError = nil
    }

    private func loadPortfolio() async {
        do {
            portfolio = try await portfolioRepository.load()
        } catch {
            tradeError = """
            Could not load your saved portfolio: \(error.localizedDescription)
            """
        }

        isLoadingPortfolio = false
    }

    private func loadCandles() async {
        do {
            candles = try await marketService.fetchCandles()
        } catch {
            // The screen remains usable if historical data is unavailable.
            connectionStatus = "Chart data unavailable"
        }
    }

    private func runPriceStream() async {
        while !Task.isCancelled {
            let stream = await marketService.priceStream()

            do {
                for try await tick in stream {
                    currentPrice = tick.price
                    connectionStatus = "Live"
                }

                if !Task.isCancelled {
                    connectionStatus = "Reconnecting…"
                }
            } catch {
                if !Task.isCancelled {
                    connectionStatus = "Reconnecting…"
                }
            }

            guard !Task.isCancelled else {
                break
            }

            try? await Task.sleep(for: .seconds(2))
        }
    }
}
