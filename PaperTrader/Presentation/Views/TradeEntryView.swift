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
        selectedSide == .buy ? "Amount in USD (min $1.00)" : "Amount in BTC (min 0.00001)"
    }

    private var inlineError: String? {
        viewModel.inlineValidationError(side: selectedSide, amountText: amountText)
    }

    private var canTrade: Bool {
        viewModel.portfolio != nil
            && viewModel.currentPrice != nil
            && viewModel.isLiveConnection
            && !viewModel.isExecutingTrade
            && !amountText.trimmingCharacters(in: .whitespaces).isEmpty
            && inlineError == nil
    }

    private var estimatedPreview: String? {
        guard inlineError == nil else { return nil }

        let normalized = amountText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")

        guard let amount = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")),
              amount > .zero,
              let price = viewModel.currentPrice,
              price > .zero else {
            return nil
        }

        if selectedSide == .buy {
            let btc = amount / price
            return "≈ \(DisplayFormatting.bitcoin(btc))"
        } else {
            let usd = amount * price
            return "≈ \(DisplayFormatting.currency(usd))"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Place a paper trade")
                .font(.headline)

            Picker("Trade type", selection: $selectedSide) {
                Text("Buy").tag(TradeSide.buy)
                Text("Sell").tag(TradeSide.sell)
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedSide) { _, _ in
                amountText = ""
            }

            HStack(spacing: 8) {
                TextField(amountLabel, text: $amountText)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)

                Button("Max") {
                    fillMaxAmount()
                }
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
                .disabled(viewModel.portfolio == nil)
            }

            // Inline error or helper + conversion preview
            HStack(alignment: .top) {
                if let inlineError {
                    Label(inlineError, systemImage: "exclamationmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                } else {
                    Text(
                        selectedSide == .buy
                            ? "Min $1.00 USD • Up to 2 decimal places"
                            : "Min 0.00001 BTC • Up to 8 decimal places"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                if let estimatedPreview {
                    Text(estimatedPreview)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }

            if !viewModel.isLiveConnection {
                HStack(spacing: 6) {
                    Image(systemName: "wifi.exclamationmark")
                    Text("Trading paused until live price feed reconnects.")
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(.orange)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            }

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
                            : (viewModel.isLiveConnection ? selectedSide.title : "Waiting for Live Feed…")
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
            .opacity(canTrade ? 1 : 0.45)
        }
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(.quaternary, lineWidth: 1)
        }
    }

    private func fillMaxAmount() {
        guard let portfolio = viewModel.portfolio else { return }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = ""
        formatter.decimalSeparator = "."
        formatter.roundingMode = .down
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = selectedSide == .buy
            ? PaperTradingEngine.maxUSDDecimals
            : PaperTradingEngine.maxBTCDecimals

        let value = selectedSide == .buy ? portfolio.cashUSD : portfolio.btc
        amountText = formatter.string(from: value as NSDecimalNumber) ?? ""
    }
}
