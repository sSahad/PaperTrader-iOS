//
//  ContentView.swift
//  PaperTrader
//
//  Created by Sahad on 19/12/2026.
//

import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: DashboardViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    priceCard

                    PriceChartView(candles: viewModel.candles)
                        .padding(18)
                        .background(
                            .background,
                            in: RoundedRectangle(cornerRadius: 20)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 20)
                                .strokeBorder(.quaternary, lineWidth: 1)
                        }

                    walletCard

                    TradeEntryView(viewModel: viewModel)

                    if let portfolio = viewModel.portfolio {
                        TradeHistoryView(trades: portfolio.trades)
                    }
                }
                .padding()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Paper Trader")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Label(
                        viewModel.connectionStatus,
                        systemImage: viewModel.connectionStatus == "Live"
                            ? "dot.radiowaves.left.and.right"
                            : "arrow.triangle.2.circlepath"
                    )
                    .font(.caption)
                    .foregroundStyle(
                        viewModel.connectionStatus == "Live"
                            ? .green
                            : .secondary
                    )
                }
            }
            .task {
                viewModel.start()
            }
            .alert(
                "Unable to complete trade",
                isPresented: Binding(
                    get: { viewModel.tradeError != nil },
                    set: { isPresented in
                        if !isPresented {
                            viewModel.dismissTradeError()
                        }
                    }
                )
            ) {
                Button("OK", role: .cancel) {
                    viewModel.dismissTradeError()
                }
            } message: {
                Text(viewModel.tradeError ?? "")
            }
        }
    }

    private var priceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("BTC / USD")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if let price = viewModel.currentPrice {
                Text(DisplayFormatting.currency(price))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
            } else {
                Text("Waiting for live price…")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Text("Live market price • Binance BTCUSDT")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(.background, in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(.quaternary, lineWidth: 1)
        }
    }

    private var walletCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Your portfolio")
                .font(.headline)

            if viewModel.isLoadingPortfolio {
                ProgressView("Loading saved portfolio…")
            } else if let portfolio = viewModel.portfolio {
                HStack(alignment: .firstTextBaseline) {
                    Text("Total value")
                        .foregroundStyle(.secondary)

                    Spacer()

                    if let value = viewModel.portfolioValue {
                        Text(DisplayFormatting.currency(value))
                            .font(.title2.bold())
                    } else {
                        Text("Waiting for price")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Divider()

                balanceRow(
                    title: "USD wallet",
                    value: DisplayFormatting.currency(portfolio.cashUSD)
                )

                balanceRow(
                    title: "BTC wallet",
                    value: DisplayFormatting.bitcoin(portfolio.btc)
                )
            } else {
                Text("The saved portfolio could not be loaded.")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(.quaternary, lineWidth: 1)
        }
    }

    private func balanceRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .fontWeight(.medium)
        }
    }
}
