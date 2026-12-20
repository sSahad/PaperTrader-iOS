//
//  SwiftDataPortfolioRepository.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation
import SwiftData

@MainActor
final class SwiftDataPortfolioRepository: PortfolioRepository {
    private let modelContainer: ModelContainer
    private let context: ModelContext
    private let portfolioID = "default_portfolio"

    init(inMemory: Bool = false) throws {
        let schema = Schema([
            PortfolioEntity.self,
            TradeRecordEntity.self
        ])
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        self.modelContainer = try ModelContainer(
            for: schema,
            configurations: [configuration]
        )
        self.context = modelContainer.mainContext
    }

    func load() async throws -> Portfolio {
        if let entity = try fetchPortfolioEntity() {
            let sortedTrades = entity.trades
                .sorted { $0.date > $1.date }
                .compactMap { tradeEntity -> TradeRecord? in
                    guard let side = TradeSide(rawValue: tradeEntity.sideRawValue) else {
                        return nil
                    }
                    return TradeRecord(
                        id: tradeEntity.id,
                        date: tradeEntity.date,
                        side: side,
                        btcQuantity: tradeEntity.btcQuantity,
                        price: tradeEntity.price,
                        quoteAmount: tradeEntity.quoteAmount
                    )
                }

            return Portfolio(
                cashUSD: entity.cashUSD,
                btc: entity.btc,
                trades: sortedTrades
            )
        } else {
            let initial = Portfolio.initial
            try await save(initial)
            return initial
        }
    }

    func save(_ portfolio: Portfolio) async throws {
        let entity: PortfolioEntity
        if let existing = try fetchPortfolioEntity() {
            entity = existing
        } else {
            entity = PortfolioEntity(id: portfolioID)
            context.insert(entity)
        }

        entity.cashUSD = portfolio.cashUSD
        entity.btc = portfolio.btc

        // Replace existing trades cleanly when resetting or updating
        for oldTrade in entity.trades {
            context.delete(oldTrade)
        }
        entity.trades.removeAll()

        for trade in portfolio.trades {
            let tradeEntity = TradeRecordEntity(
                id: trade.id,
                date: trade.date,
                sideRawValue: trade.side.rawValue,
                btcQuantity: trade.btcQuantity,
                price: trade.price,
                quoteAmount: trade.quoteAmount,
                portfolio: entity
            )
            entity.trades.append(tradeEntity)
        }

        try context.save()
    }

    private func fetchPortfolioEntity() throws -> PortfolioEntity? {
        let targetID = portfolioID
        let descriptor = FetchDescriptor<PortfolioEntity>(
            predicate: #Predicate { $0.id == targetID }
        )
        return try context.fetch(descriptor).first
    }
}
