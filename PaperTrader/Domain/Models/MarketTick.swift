//
//  MarketTick.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation

/// A live price received from the market data stream.
struct MarketTick {
    let price: Decimal
    let time: Date
}
