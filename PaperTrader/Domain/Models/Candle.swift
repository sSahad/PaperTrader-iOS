//
//  Candle.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation

/// One OHLC candle used to draw the historical price chart.
struct Candle: Identifiable, Equatable {
    let time: Date
    let open: Double
    let high: Double
    let low: Double
    let close: Double

    var id: Date { time }
}
