//
//  PriceChartView.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import SwiftUI
import Charts

struct PriceChartView: View {
    let candles: [Candle]

    var body: some View {
        Group {
            if candles.isEmpty {
                ContentUnavailableView(
                    "Chart unavailable",
                    systemImage: "chart.xyaxis.line",
                    description: Text("Historical market data could not be loaded.")
                )
                .frame(height: 260)
            } else {
                Chart {
                    ForEach(candles) { candle in
                        let color = candle.close >= candle.open
                            ? Color.green
                            : Color.red

                        RuleMark(
                            x: .value("Time", candle.time),
                            yStart: .value("Low", candle.low),
                            yEnd: .value("High", candle.high)
                        )
                        .foregroundStyle(color)

                        RectangleMark(
                            xStart: .value(
                                "Candle start",
                                candle.time.addingTimeInterval(-20)
                            ),
                            xEnd: .value(
                                "Candle end",
                                candle.time.addingTimeInterval(20)
                            ),
                            yStart: .value(
                                "Body low",
                                min(candle.open, candle.close)
                            ),
                            yEnd: .value(
                                "Body high",
                                max(candle.open, candle.close)
                            )
                        )
                        .foregroundStyle(color)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .trailing)
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4))
                }
                .frame(height: 260)
            }
        }
    }
}
