# PaperTrader — Native iOS BTC/USD Paper Trading Simulator

`Swift 6` • `iOS 17.0+` • `SwiftUI` • `Swift Charts` • `SwiftData` • `Zero Third-Party Dependencies`

A native iOS paper-trading simulator for the **BTC/USD** spot market built with **SwiftUI**, **Swift Charts**, **SwiftData**, and **Swift Concurrency (`async/await`)**—with **zero third-party dependencies**.

The app streams live market data from Binance's public APIs while executing all buy/sell market orders completely offline against a persistent on-device wallet starting at **\$10,000.00 USD** and **0 BTC**.

---

## App Demo

<p align="center">
  <img src="assets/demo.gif" alt="PaperTrader iOS Simulator Demo" width="320" />
</p>

---

## Features

- **Real-Time Price Ticker:** Streams live trades via Binance's public WebSocket (`wss://stream.binance.com:9443/ws/btcusdt@trade`) using `URLSessionWebSocketTask`.
- **Interactive Historical & Live K-Line Chart:** Fetches historical 1-minute OHLC candles from Binance's REST API (`/api/v3/klines`) and renders a zoomed-in candlestick chart with **Swift Charts**, updating the active candle and a horizontal live price indicator in real time.
- **Offline Paper Trading Engine:** Simulates instant market **Buy** (in USD) and **Sell** (in BTC) orders locally using `Decimal` arithmetic—zero order execution network requests.
- **SwiftData On-Device Persistence:** Persists dual-wallet balances (`USD` and `BTC`) and a reverse-chronological trade ledger across app restarts via **SwiftData** (`@Model`).
- **Dynamic Portfolio Valuation:** Continuously recalculates total portfolio value (`cashUSD + (btc * livePrice)`) on every incoming tick, with a one-tap portfolio reset option.

---

## Architecture

The codebase follows a clean, layered **MVVM + Clean Architecture** structure with strict separation of concerns:

```text
PaperTrader/
├── assets/
│   └── demo.gif                           # 2x looping simulator walkthrough
├── Domain/
│   ├── Models/
│   │   ├── Candle.swift                   # OHLC data model for Swift Charts
│   │   ├── MarketTick.swift               # Live tick model using Decimal
│   │   ├── Portfolio.swift                # Wallet state & dynamic valuation
│   │   └── TradeRecord.swift              # Immutable executed trade model
│   └── Trading/
│       ├── PaperTradingEngine.swift       # Pure, deterministic trade & validation rules
│       └── PaperTradingError.swift        # Domain-specific validation & state errors
├── Data/
│   ├── Market/
│   │   ├── MarketDataService.swift        # Market data abstraction protocol
│   │   └── BinanceMarketDataService.swift # REST K-Line & WebSocket stream client
│   └── Persistence/
│       ├── PortfolioRepository.swift      # Persistence abstraction protocol
│       ├── SwiftDataModels.swift          # @Model entities (PortfolioEntity, TradeRecordEntity)
│       └── SwiftDataPortfolioRepository.swift # SwiftData implementation
├── Presentation/
│   ├── DashboardViewModel.swift           # @MainActor state coordinator & stream watchdog
│   └── Views/
│       ├── ContentView.swift              # Main dashboard & scenePhase lifecycle observer
│       ├── PriceChartView.swift           # Swift Charts candlestick & live price line view
│       ├── TradeEntryView.swift           # Buy/Sell order ticket with inline validation & Max fill
│       ├── TradeHistoryView.swift         # Chronological ledger view
│       └── DisplayFormatting.swift        # Currency, BTC (8-decimal), and date formatters
└── PaperTraderTests/
    ├── PaperTraderTests.swift             # Trading engine, rounding & validation unit tests
    ├── SwiftDataPortfolioRepositoryTests.swift # In-memory SwiftData persistence tests
    └── DashboardViewModelTests.swift      # WebSocket, stale-price & offline recovery tests
```

### Key Design Decisions
- **`Decimal` vs. `Double`:** All financial balances, order sizes, execution prices, and wallet arithmetic use `Decimal` with explicit scale rounding (2 decimal places for USD, 8 decimal places for BTC) to avoid binary floating-point rounding drift. `Double` is restricted strictly to Swift Charts rendering.
- **Protocol-Driven Boundaries:** `MarketDataService` and `PortfolioRepository` decouple `DashboardViewModel` from Binance networking and SwiftData storage, enabling fast, deterministic unit tests without network calls.
- **Actor Isolation Safety:** Pure domain types are marked `nonisolated` and `Sendable` so business logic remains independent of UI `@MainActor` isolation.

---

## Production Resilience & Edge Cases Handled

| Scenario | How It Is Handled |
|---|---|
| **Network Drop / Stale Price** | A stream watchdog monitors tick freshness (`< 6s`). If the WebSocket disconnects or stalls, the UI badges the feed as `Reconnecting…` and locks order execution so users cannot trade against a stale price. |
| **Offline Launch Recovery** | If the app launches without internet access, the UI remains usable with persisted balances. Once connectivity returns and the WebSocket reaches `Live`, historical K-Line candles are automatically fetched. |
| **App Background / Foreground** | Observes SwiftUI's `scenePhase`. Entering the background cleanly pauses the socket; returning to `.active` immediately triggers a fresh WebSocket connection instead of waiting on a suspended socket timeout. |
| **Dust Orders & Precision Errors** | Enforces minimum order sizes (`$1.00 USD` for buys, `0.00001 BTC` for sells) and decimal precision caps with real-time inline validation feedback below the input field, plus a `Max` button for exact balance fills. |
| **Persistence Atomicity** | `DashboardViewModel` commits updated balances and trade records to SwiftData *before* updating published UI state so failed writes never show false trade confirmations. |

---

## Requirements & Setup

- **Xcode:** 27.0 or later
- **Deployment Target:** iOS 17.0+
- **Dependencies:** None (100% Apple native frameworks: `SwiftUI`, `Charts`, `SwiftData`, `Foundation`, `Combine`, `XCTest`)

### Build & Run
1. Clone the repository and open `PaperTrader.xcodeproj` in Xcode.
2. Select an iOS 17.0+ Simulator (e.g., **iPhone 16**) or physical device.
3. Press **⌘R** (`Product > Run`) to build and launch the app.

### Run Unit Tests
Press **⌘U** (`Product > Test`) in Xcode to execute the test suite covering:
- Buy/sell math, rounding precision, dust rejection, and overdraft protection (`PaperTraderTests`)
- SwiftData save, reload, sorting, and reset behavior (`SwiftDataPortfolioRepositoryTests`)
- Stale-price trade locks, live execution, and automatic candle recovery (`DashboardViewModelTests`)

---

## Disclaimer

- **Market Data Convention:** Binance's public spot feed streams `BTCUSDT`. Per assessment specifications, quotes are displayed as **USD** in the UI without performing a USDT-to-USD FX conversion.
- **Simulated Execution:** No API keys are used, no trading fees are charged, and no real orders are ever transmitted to Binance.
