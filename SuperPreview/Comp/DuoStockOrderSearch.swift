//
//  DuoStockOrderSearch.swift
//  SuperPreview
//
//  Duo 股票交易的标的搜索。外层负责面板位置，搜索记录随下单页保留。
//

import SwiftUI

struct DuoStockOrderSearch: View {
    @ObservedObject var model: StockOrderDemoViewModel
    let onSelect: (StockOrderSymbol) -> Void
    let onClose: () -> Void

    @Environment(\.demoLanguage) private var language
    @Environment(\.duoPosture) private var posture
    @State private var query = ""

    var body: some View {
        StockOrderSymbolSearchSheet(
            query: $query,
            recentSymbols: model.recentSymbols,
            results: Self.matches(query),
            availability: .available,
            onSelect: select,
            onClearHistory: { model.recentSymbols.removeAll() },
            onRetry: {},
            duo: .init(onClose: onClose, rowName: rowName)
        )
        .tint(Color("color-blue1"))
        .submitLabel(.search)
        .scrollDismissesKeyboard(.interactively)
        .accessibilityAction(.escape, onClose)
    }

    private func select(_ symbol: StockOrderSymbol) {
        model.recentSymbols = [symbol] + model.recentSymbols.filter { $0.id != symbol.id }.prefix(6)
        onSelect(symbol)
        onClose()
    }

    // The Duo search mock uses the full ETF name and SpaceX's branded casing.
    private func rowName(_ symbol: StockOrderSymbol) -> (text: String, size: CGFloat) {
        let text = Self.displayNames[symbol.id] ?? symbol.localizedName(for: language)
        let size: CGFloat = symbol.id == "HYBL" ? (posture == .foldedPortrait ? 12 : 14) : 18
        return (text, size)
    }

    private static let displayNames = [
        "HYBL": "SPDR BLACKSTONE HIGH INCOME ETF",
        "SPCX": "SpaceX"
    ]

    // Build once, keeping transliteration out of the per-keystroke path.
    private static let index = (StockOrderDemoViewModel.searchableSymbols + [.duoTesla]).map { symbol in
        var terms = symbol.searchableText(for: .simplifiedChinese)
        terms.append(symbol.localizedName(for: .traditionalChinese))
        terms.append(symbol.localizedName(for: .english))
        if let displayName = displayNames[symbol.id] {
            terms.append(displayName)
        }
        if let pinyin = symbol.localizedName(for: .simplifiedChinese).applyingTransform(.toLatin, reverse: false) {
            terms.append(pinyin)
            terms.append(String(pinyin.split(whereSeparator: \.isWhitespace).compactMap(\.first)))
        }
        return (symbol: symbol, terms: terms.map(\.stockOrderSearchNormalized))
    }

    private static func matches(_ query: String) -> [StockOrderSymbol] {
        let normalized = query.stockOrderSearchNormalized
        guard !normalized.isEmpty else { return [] }
        return index.compactMap { entry in
            entry.terms.contains { $0.contains(normalized) } ? entry.symbol : nil
        }
    }
}
