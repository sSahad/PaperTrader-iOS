//
//  PaperTraderApp.swift
//  PaperTrader
//
//  Created by Sahad on 19/12/2026.
//

import SwiftUI

@main
struct PaperTraderApp: App {
    @StateObject private var viewModel: DashboardViewModel

    init() {
        do {
            let repository = try SwiftDataPortfolioRepository()

            _viewModel = StateObject(
                wrappedValue: DashboardViewModel(
                    marketService: BinanceMarketDataService(),
                    portfolioRepository: repository
                )
            )
        } catch {
            fatalError("Could not initialize SwiftData portfolio storage: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
        }
    }
}
