//
//  DisplayFormatting.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation

enum DisplayFormatting {
    static func currency(_ value: Decimal, maximumFractionDigits: Int = 2) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = maximumFractionDigits
        formatter.minimumFractionDigits = 2

        return formatter.string(from: value as NSDecimalNumber) ?? "$0.00"
    }

    static func bitcoin(_ value: Decimal) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 8

        return "\(formatter.string(from: value as NSDecimalNumber) ?? "0") BTC"
    }

    static func dateTime(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }
}
