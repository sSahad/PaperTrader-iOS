//
//  PortfolioRepository.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation

protocol PortfolioRepository {
    func load() async throws -> Portfolio
    func save(_ portfolio: Portfolio) async throws
}
