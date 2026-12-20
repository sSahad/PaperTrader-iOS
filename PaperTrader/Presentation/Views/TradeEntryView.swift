//
//  TradeEntryView.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import SwiftUI

struct TradeEntryView: View {
    @ObservedObject var viewModel: DashboardViewModel

    @State private var selectedSide: TradeSide = .buy
    @State private var amountText = ""

    private var amountLabel: String {
        selectedSide == .buy ? "Amount in USD" : "Amount in BTC"
    }

    private var canTrade: Bool {
        viewModel.portfolio != nil
        && viewModel.currentPrice != nil
        && !viewModel.isExecutingTrade
        && !amountText.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Place a paper trade")
                .font(.headline)

            Picker("Trade type", selection: $selectedSide) {
                Text("Buy").tag(TradeSide.buy)
                Text("Sell").tag(TradeSide.sell)
            }
            .pickerStyle(.segmented)

            TextField(amountLabel, text: $amountText)
                .keyboardType(.decimalPad)
                .textFieldStyle(.roundedBorder)

            Text(
                selectedSide == .buy
                    ? "Enter how much USD you want to spend."
                    : "Enter how much BTC you want to sell."
            )
            .font(.caption)
            .foregroundStyle(.secondary)

            Button {
                Task {
                    await viewModel.executeTrade(
                        side: selectedSide,
                        amountText: amountText
                    )

                    if viewModel.tradeError == nil {
                        amountText = ""
                    }
                }
            } label: {
                HStack {
                    if viewModel.isExecutingTrade {
                        ProgressView()
                            .tint(.white)
                    }

                    Text(
                        viewModel.isExecutingTrade
                            ? "Executing…"
                            : selectedSide.title
                    )
                    .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .foregroundStyle(.white)
                .background(
                    selectedSide == .buy ? Color.green : Color.red,
                    in: RoundedRectangle(cornerRadius: 14)
                )
            }
            .disabled(!canTrade)
            .opacity(canTrade ? 1 : 0.55)
        }
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(.quaternary, lineWidth: 1)
        }
    }
}
