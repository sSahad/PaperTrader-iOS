//
//  JSONPortfolioRepository.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation

enum PortfolioPersistenceError: LocalizedError {
    case invalidFileLocation

    var errorDescription: String? {
        switch self {
        case .invalidFileLocation:
            return "The app could not locate its local storage folder."
        }
    }
}

/// Stores the complete portfolio as a JSON file in the app's Documents folder.
actor JSONPortfolioRepository: PortfolioRepository {
    private let fileURL: URL

    init(fileManager: FileManager = .default) throws {
        guard let documentsDirectory = fileManager.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first else {
            throw PortfolioPersistenceError.invalidFileLocation
        }

        self.fileURL = documentsDirectory.appendingPathComponent("portfolio.json")
    }

    func load() async throws -> Portfolio {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return .initial
        }

        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode(Portfolio.self, from: data)
    }

    func save(_ portfolio: Portfolio) async throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let data = try encoder.encode(portfolio)
        try data.write(to: fileURL, options: .atomic)
    }
}
