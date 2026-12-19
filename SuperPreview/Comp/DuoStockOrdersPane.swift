//
//  DuoStockOrdersPane.swift
//  SuperPreview
//
//  Duo 今日订单页。筛选范围仅限当前演示会话，导航由交易窗口管理。
//

import SwiftUI

struct DuoStockOrdersPane: View {
    @ObservedObject var ledger: DuoStockLedger
    let controls: DuoOrderControls
    let onAction: (StockOrderTodayOrderItem, StockOrderTodayOrderAction) -> Void
    let onHistory: () -> Void

    @Environment(\.duoOrderLayout) private var layout
    @Environment(\.demoLanguage) private var language
    @State private var category: Category = .stocks
    @State private var query = ""
    @FocusState private var searchFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            header
            categoryPicker
                .overlay(alignment: .bottom) { separator }
            account
                .overlay(alignment: .bottom) { separator }
            searchField
                .overlay(alignment: .bottom) { separator }

            GeometryReader { geometry in
                TodayOrdersPageView(
                    orders: matchingOrders,
                    onOrderAction: { item, action in
                        searchFocused = false
                        onAction(item, action)
                    },
                    showsNavbar: false,
                    navigationBackSwipePolicy: nil,
                    bottomContentInset: 96,
                    duoWidth: geometry.size.width,
                    isSearching: !query.stockOrderSearchNormalized.isEmpty
                )
                .id(category)
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .background(Color("color-base1"))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockOrder.duo.orders")
    }

    private var header: some View {
        HStack(spacing: 12) {
            if !layout.usesRail {
                DuoOrderBackButton(controls: controls)
            }
            Text(language.text(.tradeQuickMenuTodayOrders))
                .modifier(CustomFontModifier(size: 18, font: .bold, lineHeight: 28))
                .foregroundStyle(Color("color-text1"))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("duo.order.title")
            if #available(iOS 26.0, *) {
                historyButton.glassEffect(.regular.interactive(), in: .capsule)
            } else {
                historyButton.background(.ultraThinMaterial, in: Capsule())
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, layout.usesRail ? 16 : 136)
        .padding(.top, 24)
        .padding(.bottom, 12)
    }

    private var historyButton: some View {
        Button {
            searchFocused = false
            onHistory()
        } label: {
            Text(language.text(.historyOrders))
                .modifier(CustomFontModifier(size: 16, font: .regular, lineHeight: 24))
                .foregroundStyle(Color("color-blue1"))
                .lineLimit(1)
                .padding(.horizontal, 6)
                .frame(minWidth: 76, minHeight: 48, maxHeight: 48)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("stockOrder.duo.orders.history")
    }

    private var categoryPicker: some View {
        HStack(spacing: 0) {
            ForEach(Category.allCases, id: \.self) { option in
                let selected = category == option
                Button {
                    searchFocused = false
                    if !selected {
                        query = ""
                        category = option
                    }
                } label: {
                    Text(language.text(option.title))
                        .modifier(CustomFontModifier(size: 14, font: selected ? .bold : .regular, lineHeight: 20))
                        .foregroundStyle(Color(selected ? "color-text1" : "color-text2"))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 26, maxHeight: 26)
                        .background {
                            if selected {
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(Color("color-grayscale5"))
                                    .shadow(color: .black.opacity(0.03), radius: 2.5, y: 4)
                            }
                        }
                        .contentShape(Rectangle().inset(by: -2))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("stockOrder.duo.orders.category.\(option.rawValue)")
            }
        }
        .padding(2)
        .background(Color("color-grayscale2"), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var account: some View {
        let isStock = category == .stocks
        let title = language.text(isStock ? .securitiesMarginAccount : .virtualAssetCashAccount)
        let number = isStock ? "100000909" : StockOrderDemoProfile.crypto.accountNumber
        return Text(title + (language == .english ? ": " : "：") + number)
            .modifier(CustomFontModifier(size: 12, font: .regular, lineHeight: 16))
            .foregroundStyle(Color("color-text1"))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, minHeight: 32, maxHeight: 32, alignment: .leading)
            .padding(.horizontal, 16)
            .accessibilityIdentifier("stockOrder.duo.orders.account")
    }

    private var searchField: some View {
        HStack(spacing: 4) {
            Image("DuoOrderSearch16")
                .foregroundStyle(Color("color-text3"))
                .frame(width: 16, height: 16)
                .accessibilityHidden(true)
            TextField(placeholder, text: $query, prompt: Text(placeholder).foregroundColor(Color("color-text3")))
                .modifier(CustomFontModifier(size: 14, font: .regular, lineHeight: 20))
                .textFieldStyle(.plain)
                .foregroundStyle(Color("color-text1"))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($searchFocused)
                .submitLabel(.search)
                .onSubmit { searchFocused = false }
                .accessibilityIdentifier("stockOrder.duo.orders.search")
            if !query.isEmpty {
                Button {
                    query = ""
                    searchFocused = true
                } label: {
                    Image("stock_order_clear")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 16, height: 16)
                        .contentShape(Rectangle().inset(by: -12))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(language.text(.clear))
                .accessibilityIdentifier("stockOrder.duo.orders.clear")
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 28)
        .background(Color("color-grayscale2"), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
        .padding(.horizontal, 16)
        .frame(height: 44)
        .contentShape(Rectangle())
        .onTapGesture { searchFocused = true }
    }

    private var separator: some View {
        Color("color-separator1").frame(height: 0.5).accessibilityHidden(true)
    }

    private var placeholder: String {
        switch language {
        case .simplifiedChinese: "名称/代码"
        case .traditionalChinese: "名稱/代碼"
        case .english: "Name/Symbol"
        }
    }

    private var matchingOrders: [StockOrderTodayOrderItem] {
        let term = query.stockOrderSearchNormalized
        return ledger.orders(language: language).filter { order in
            guard let symbol = ledger.symbol(for: order), Category(symbol: symbol) == category else {
                return false
            }
            return term.isEmpty || symbol.searchableText(for: language).contains {
                $0.stockOrderSearchNormalized.contains(term)
            }
        }
    }

    private enum Category: String, CaseIterable {
        case stocks, crypto, rwa

        var title: DemoCopyKey {
            switch self {
            case .stocks: .stocks
            case .crypto: .cryptocurrency
            case .rwa: .rwa
            }
        }

        init(symbol: StockOrderSymbol) {
            if symbol.localizationID?.hasPrefix("rwa-") == true {
                self = .rwa
            } else {
                self = symbol.market == .crypto ? .crypto : .stocks
            }
        }
    }
}
