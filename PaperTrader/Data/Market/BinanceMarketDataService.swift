//
//  BinanceMarketDataService.swift
//  PaperTrader
//
//  Created by Sahad on 20/12/2026.
//

import Foundation

enum MarketDataError: LocalizedError {
    case invalidURL
    case invalidResponse
    case invalidCandleData
    case invalidPrice

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The market data URL is invalid."
        case .invalidResponse:
            return "The market data service returned an invalid response."
        case .invalidCandleData:
            return "The historical candle data could not be read."
        case .invalidPrice:
            return "The live market price could not be read."
        }
    }
}

private struct BinanceTradeMessage: Decodable {
    let price: String
    let eventTime: Double

    enum CodingKeys: String, CodingKey {
        case price = "p"
        case eventTime = "T"
    }
}

/// Reads public BTCUSDT market data from Binance.
///
/// This service only reads market data. It never sends trading orders.
final class BinanceMarketDataService: MarketDataService {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchCandles() async throws -> [Candle] {
        var components = URLComponents(
            string: "https://api.binance.com/api/v3/klines"
        )

        components?.queryItems = [
            URLQueryItem(name: "symbol", value: "BTCUSDT"),
            URLQueryItem(name: "interval", value: "1m"),
            URLQueryItem(name: "limit", value: "100")
        ]

        guard let url = components?.url else {
            throw MarketDataError.invalidURL
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 15

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode) else {
            throw MarketDataError.invalidResponse
        }

        guard let rows = try JSONSerialization.jsonObject(with: data) as? [[Any]] else {
            throw MarketDataError.invalidCandleData
        }

        return try rows.map { row in
            // Binance kline fields:
            // 0 = open time, 1 = open, 2 = high, 3 = low, 4 = close
            guard row.count > 4,
                  let openTime = (row[0] as? NSNumber)?.doubleValue,
                  let openString = row[1] as? String,
                  let highString = row[2] as? String,
                  let lowString = row[3] as? String,
                  let closeString = row[4] as? String,
                  let open = Double(openString),
                  let high = Double(highString),
                  let low = Double(lowString),
                  let close = Double(closeString) else {
                throw MarketDataError.invalidCandleData
            }

            return Candle(
                time: Date(timeIntervalSince1970: openTime / 1_000),
                open: open,
                high: high,
                low: low,
                close: close
            )
        }
    }

    func priceStream() async -> AsyncThrowingStream<MarketTick, Error> {
        AsyncThrowingStream { continuation in
            guard let url = URL(
                string: "wss://stream.binance.com:9443/ws/btcusdt@trade"
            ) else {
                continuation.finish(throwing: MarketDataError.invalidURL)
                return
            }

            let socket = session.webSocketTask(with: url)
            socket.resume()

            let receiveTask = Task {
                do {
                    while !Task.isCancelled {
                        let message = try await socket.receive()

                        let data: Data
                        switch message {
                        case .data(let receivedData):
                            data = receivedData
                        case .string(let text):
                            data = Data(text.utf8)
                        @unknown default:
                            continue
                        }

                        let decoded = try JSONDecoder().decode(
                            BinanceTradeMessage.self,
                            from: data
                        )

                        guard let price = Decimal(
                            string: decoded.price,
                            locale: Locale(identifier: "en_US_POSIX")
                        ) else {
                            throw MarketDataError.invalidPrice
                        }

                        let tick = MarketTick(
                            price: price,
                            time: Date(
                                timeIntervalSince1970: decoded.eventTime / 1_000
                            )
                        )

                        continuation.yield(tick)
                    }

                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { _ in
                receiveTask.cancel()
                socket.cancel(with: .goingAway, reason: nil)
            }
        }
    }
}
