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
    let livePrice: Double?

    private var yDomain: ClosedRange<Double> {
        var lows = candles.map(\.low)
        var highs = candles.map(\.high)

        if let livePrice {
            lows.append(livePrice)
            highs.append(livePrice)
        }

        guard let minLow = lows.min(),
              let maxHigh = highs.max() else {
            return 0...1
        }

        let spread = max(maxHigh - minLow, 10)
        let padding = spread * 0.12
        return (minLow - padding)...(maxHigh + padding)
    }

    var body: some View {
        Group {
            if candles.isEmpty {
                ContentUnavailableView(
                    "Chart unavailable",
                    systemImage: "chart.xyaxis.line",
                    description: Text(
                        "Historical market data could not be loaded."
                    )
                )
                .frame(height: 260)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("1m Candlestick")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        if let last = candles.last {
                            Text("H: \(last.high, format: .number.precision(.fractionLength(2)))  L: \(last.low, format: .number.precision(.fractionLength(2)))")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }

                    Chart {
                        ForEach(candles) { candle in
                            let isBullish = candle.close >= candle.open
                            let color: Color = isBullish ? .green : .red
                            let bodyLow = min(candle.open, candle.close)
                            let bodyHigh = max(candle.open, candle.close)
                            // Ensure flat candles still render a visible sliver
                            let adjustedHigh = bodyHigh == bodyLow ? bodyLow + 0.5 : bodyHigh

                            RuleMark(
                                x: .value("Time", candle.time),
                                yStart: .value("Low", candle.low),
                                yEnd: .value("High", candle.high)
                            )
                            .lineStyle(StrokeStyle(lineWidth: 1.2))
                            .foregroundStyle(color)

                            BarMark(
                                x: .value("Time", candle.time),
                                yStart: .value("Body low", bodyLow),
                                yEnd: .value("Body high", adjustedHigh),
                                width: .fixed(2.5)
                            )
                            .foregroundStyle(color)
                        }

                        if let livePrice {
                            RuleMark(y: .value("Live Price", livePrice))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                                .foregroundStyle(.blue.opacity(0.75))
                                .annotation(position: .top, alignment: .leading) {
                                    Text("Live \(livePrice, format: .number.precision(.fractionLength(2)))")
                                        .font(.caption2.monospacedDigit().weight(.semibold))
                                        .foregroundStyle(.blue)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 2)
                                        .background(.ultraThinMaterial, in: Capsule())
                                }
                        }
                    }
                    .chartYScale(domain: yDomain)
                    .chartYAxis {
                        AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                            AxisValueLabel {
                                if let price = value.as(Double.self) {
                                    Text(price, format: .number.precision(.fractionLength(0)))
                                        .font(.caption2.monospacedDigit())
                                }
                            }
                        }
                    }
                    .chartXAxis {
                        AxisMarks(values: .automatic(desiredCount: 4)) {
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            AxisValueLabel(format: .dateTime.hour().minute())
                                .font(.caption2)
                        }
                    }
                    .frame(height: 240)
                }
            }
        }
    }
}
