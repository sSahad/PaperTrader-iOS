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
        let repository: JSONPortfolioRepository

        do {
            repository = try JSONPortfolioRepository()
        } catch {
            // The Documents folder should normally always be available.
            // This fallback keeps app initialization simple if it is not.
            fatalError("Could not initialize portfolio storage: \(error)")
        }

        _viewModel = StateObject(
            wrappedValue: DashboardViewModel(
                marketService: BinanceMarketDataService(),
                portfolioRepository: repository
            )
        )
    }

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
        }
    }
}
