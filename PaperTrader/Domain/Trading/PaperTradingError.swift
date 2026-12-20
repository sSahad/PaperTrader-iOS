//
//  PaperTradingError.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation

nonisolated enum PaperTradingError: LocalizedError, Equatable, Sendable {
    case invalidAmount
    case amountTooSmall(minimumDescription: String)
    case tooManyDecimalPlaces(maxDecimals: Int)
    case invalidPrice
    case staleMarketPrice
    case insufficientCash
    case insufficientBitcoin

    var errorDescription: String? {
        switch self {
        case .invalidAmount:
            return "Enter an amount greater than zero."
        case .amountTooSmall(let minimumDescription):
            return "Minimum order size is \(minimumDescription)."
        case .tooManyDecimalPlaces(let maxDecimals):
            return "Enter at most \(maxDecimals) decimal places."
        case .invalidPrice:
            return "A valid live market price is not available yet."
        case .staleMarketPrice:
            return "Live connection lost. Wait for live price feed to reconnect before trading."
        case .insufficientCash:
            return "Not enough USD in your wallet for this purchase."
        case .insufficientBitcoin:
            return "Not enough BTC in your wallet for this sale."
        }
    }
}
