//
//  TradeHistoryView.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import SwiftUI

struct TradeHistoryView: View {
    let trades: [TradeRecord]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Trade history")
                .font(.headline)

            if trades.isEmpty {
                Text("Your completed paper trades will appear here.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                ForEach(trades) { trade in
                    tradeRow(trade)

                    if trade.id != trades.last?.id {
                        Divider()
                    }
                }
            }
        }
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(.quaternary, lineWidth: 1)
        }
    }

    private func tradeRow(_ trade: TradeRecord) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: trade.side == .buy ? "arrow.down.left" : "arrow.up.right")
                .font(.headline)
                .foregroundStyle(trade.side == .buy ? .green : .red)
                .frame(width: 36, height: 36)
                .background(.quaternary, in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text("\(trade.side.title) BTC")
                    .fontWeight(.semibold)

                Text(DisplayFormatting.dateTime(trade.date))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(
                    "\(DisplayFormatting.bitcoin(trade.btcQuantity)) at "
                    + DisplayFormatting.currency(trade.price)
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            Text(DisplayFormatting.currency(trade.quoteAmount))
                .fontWeight(.semibold)
        }
    }
}
