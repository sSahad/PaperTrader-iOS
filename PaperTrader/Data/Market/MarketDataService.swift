//
//  MarketDataService.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation

protocol MarketDataService {
    func fetchCandles() async throws -> [Candle]
    func priceStream() async -> AsyncThrowingStream<MarketTick, Error>
}
