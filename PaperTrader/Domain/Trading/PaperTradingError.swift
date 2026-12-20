//
//  PaperTradingError.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation

enum PaperTradingError: LocalizedError {
    case invalidAmount
    case invalidPrice
    case insufficientCash
    case insufficientBitcoin

    var errorDescription: String? {
        switch self {
        case .invalidAmount:
            return "Enter an amount greater than zero."
        case .invalidPrice:
            return "A valid live market price is not available yet."
        case .insufficientCash:
            return "There is not enough USD in your wallet for this purchase."
        case .insufficientBitcoin:
            return "There is not enough BTC in your wallet for this sale."
        }
    }
}
