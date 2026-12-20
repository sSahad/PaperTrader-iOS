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
    @Published private(set) var lastTickDate: Date?
    @Published private(set) var candles: [Candle] = []
    @Published private(set) var connectionStatus = "Connecting…"
    @Published private(set) var isLoadingPortfolio = true
    @Published private(set) var isLoadingCandles = false
    @Published private(set) var isExecutingTrade = false
    @Published private(set) var tradeError: String?

    private let marketService: MarketDataService
    private let portfolioRepository: PortfolioRepository
    private let tradingEngine: PaperTradingEngine

    private var hasStarted = false
    private var streamTask: Task<Void, Never>?
    private var watchdogTask: Task<Void, Never>?

    init(
        marketService: MarketDataService,
        portfolioRepository: PortfolioRepository,
        tradingEngine: PaperTradingEngine = PaperTradingEngine()
    ) {
        self.marketService = marketService
        self.portfolioRepository = portfolioRepository
        self.tradingEngine = tradingEngine
    }

    var isLiveConnection: Bool {
        guard connectionStatus == "Live", let lastTickDate else {
            return false
        }
        return Date().timeIntervalSince(lastTickDate) < 6.0
    }

    var portfolioValue: Decimal? {
        portfolio?.totalValueUSD(currentPrice: currentPrice)
    }

    var currentPriceDouble: Double? {
        guard let currentPrice else { return nil }
        return NSDecimalNumber(decimal: currentPrice).doubleValue
    }

    func start() {
        guard !hasStarted else { return }
        hasStarted = true

        Task {
            await loadPortfolio()
        }

        Task {
            await loadCandles()
        }

        restartPriceStream()
        startWatchdog()
    }

    func handleSceneDidBecomeActive() {
        guard hasStarted else { return }
        // Force fresh socket connection on foreground resume so suspended sockets recover immediately
        connectionStatus = "Reconnecting…"
        restartPriceStream()

        if candles.isEmpty {
            Task {
                await loadCandles()
            }
        }
    }

    func handleSceneDidEnterBackground() {
        streamTask?.cancel()
        streamTask = nil
        if connectionStatus == "Live" {
            connectionStatus = "Paused"
        }
    }

    func inlineValidationError(side: TradeSide, amountText: String) -> String? {
        let trimmed = amountText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let portfolio else { return nil }

        let normalized = trimmed.replacingOccurrences(of: ",", with: ".")
        guard let amount = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")) else {
            return "Enter a valid number."
        }

        return tradingEngine.validateInput(
            side: side,
            amount: amount,
            portfolio: portfolio
        )?.errorDescription
    }

    func executeTrade(side: TradeSide, amountText: String) async {
        guard !isExecutingTrade else { return }

        guard isLiveConnection else {
            tradeError = PaperTradingError.staleMarketPrice.errorDescription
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

            try await portfolioRepository.save(updatedPortfolio)
            self.portfolio = updatedPortfolio
        } catch {
            tradeError = error.localizedDescription
        }
    }

    func resetPortfolio() async {
        guard !isExecutingTrade else { return }

        do {
            let freshPortfolio = Portfolio.initial
            try await portfolioRepository.save(freshPortfolio)
            self.portfolio = freshPortfolio
        } catch {
            tradeError = "Could not reset portfolio: \(error.localizedDescription)"
        }
    }

    func dismissTradeError() {
        tradeError = nil
    }

    private func loadPortfolio() async {
        do {
            portfolio = try await portfolioRepository.load()
        } catch {
            tradeError = "Could not load your saved portfolio: \(error.localizedDescription)"
        }

        isLoadingPortfolio = false
    }

    func loadCandles() async {
        guard !isLoadingCandles else { return }
        isLoadingCandles = true
        defer { isLoadingCandles = false }

        do {
            candles = try await marketService.fetchCandles()
        } catch {
            // Leave candles empty so automatic retry can recover once online
        }
    }

    private func restartPriceStream() {
        streamTask?.cancel()
        streamTask = Task {
            await runPriceStream()
        }
    }

    private func startWatchdog() {
        watchdogTask?.cancel()
        watchdogTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2))
                guard !Task.isCancelled else { break }

                if connectionStatus == "Live",
                   let lastTickDate,
                   Date().timeIntervalSince(lastTickDate) >= 6.0 {
                    connectionStatus = "Reconnecting…"
                    restartPriceStream()
                }
            }
        }
    }

    private func runPriceStream() async {
        while !Task.isCancelled {
            let stream = await marketService.priceStream()

            do {
                for try await tick in stream {
                    guard !Task.isCancelled else { break }
                    let wasDisconnected = connectionStatus != "Live"
                    currentPrice = tick.price
                    lastTickDate = Date()
                    connectionStatus = "Live"
                    updateLiveCandle(with: tick)

                    // Automatically retry historical K-lines once WebSocket connects if chart was empty
                    if wasDisconnected && candles.isEmpty {
                        Task {
                            await loadCandles()
                        }
                    }
                }

                if !Task.isCancelled {
                    connectionStatus = "Reconnecting…"
                }
            } catch {
                if !Task.isCancelled {
                    connectionStatus = "Reconnecting…"
                }
            }

            guard !Task.isCancelled else { break }
            try? await Task.sleep(for: .seconds(2))
        }
    }

    private func updateLiveCandle(with tick: MarketTick) {
        guard !candles.isEmpty else { return }

        let priceDouble = NSDecimalNumber(decimal: tick.price).doubleValue
        guard priceDouble > 0 else { return }

        let calendar = Calendar.current
        let minuteBucket = calendar.date(
            from: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: tick.time)
        ) ?? tick.time

        if let lastIndex = candles.indices.last {
            let last = candles[lastIndex]
            if last.time == minuteBucket {
                candles[lastIndex] = Candle(
                    time: last.time,
                    open: last.open,
                    high: max(last.high, priceDouble),
                    low: min(last.low, priceDouble),
                    close: priceDouble
                )
            } else if minuteBucket > last.time {
                candles.append(
                    Candle(
                        time: minuteBucket,
                        open: priceDouble,
                        high: priceDouble,
                        low: priceDouble,
                        close: priceDouble
                    )
                )
                if candles.count > 100 {
                    candles.removeFirst()
                }
            }
        }
    }
}
