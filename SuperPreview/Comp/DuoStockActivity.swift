//
//  DuoStockActivity.swift
//  SuperPreview
//
//  Duo 下单页的模拟订单、持仓以及面板内的历史和详情。
//

import SwiftUI

/// Owned by the demo screen so a new quote, a posture change or a trip to
/// order details never replaces the orders with fresh sample data.
@MainActor
final class DuoStockLedger: ObservableObject {
    private struct Order {
        let id: String
        let symbol: StockOrderSymbol
        let side: StockOrderTodayOrderSide
        var status: StockOrderTodayOrderStatus
        let price: String
        let quantity: String
        let filledQuantity: String
        let type: StockOrderOrderType
        let period: StockOrderEffectPeriod
        let isToday: Bool

        func item(language: DemoLanguage) -> StockOrderTodayOrderItem {
            StockOrderTodayOrderItem(
                id: id,
                side: side,
                status: status,
                productName: symbol.localizedName(for: language),
                symbol: symbol.id,
                price: type.isMarketPrice ? language.text(.marketPrice) : price,
                quantity: quantity,
                filledQuantity: filledQuantity,
                actions: status.isOpen ? [.quote, .amend, .cancel, .details] : [.quote, .details]
            )
        }
    }

    @Published private var entries: [Order]

    init() {
        // Keep the demo's expired and cancelled examples as earlier history.
        // A cancellation made in this session remains in today's list as well.
        entries = StockOrderDemoViewModel.makeDemoTodayOrders(language: .simplifiedChinese)
            .compactMap { item in
                guard let symbol = StockOrderDemoViewModel.searchableSymbols.first(where: {
                    $0.id == item.symbol
                }) else { return nil }
                return Order(
                    id: item.id,
                    symbol: symbol,
                    side: item.side,
                    status: item.status,
                    price: item.price,
                    quantity: item.quantity,
                    filledQuantity: item.filledQuantity,
                    type: .limit,
                    period: .day,
                    isToday: item.status != .expired && item.status != .cancelled
                )
            }
    }

    func orders(language: DemoLanguage) -> [StockOrderTodayOrderItem] {
        entries.filter(\.isToday).map { $0.item(language: language) }
    }

    fileprivate func history(language: DemoLanguage) -> [StockOrderTodayOrderItem] {
        entries.filter { !$0.status.isOpen }.map { $0.item(language: language) }
    }

    @discardableResult
    func submit(
        model: StockOrderDemoViewModel,
        side: StockOrderConfirmationSide,
        replacing: StockOrderTodayOrderItem?
    ) -> Bool {
        guard let symbol = model.selection,
              let quantity = number(model.quantity), quantity > 0,
              model.isMarketOrder || (number(model.price) ?? 0) > 0 else { return false }

        let direction: StockOrderTodayOrderSide = side == .buy ? .buy : .sell
        let index = replacing.flatMap { item in entries.firstIndex { $0.id == item.id } }
        var filled: Decimal = 0
        if replacing != nil {
            // Check the current record, not the snapshot the user tapped.
            guard let index, entries[index].status.isOpen,
                  entries[index].symbol.id == symbol.id, entries[index].side == direction,
                  let previousFill = number(entries[index].filledQuantity),
                  quantity >= previousFill else { return false }
            filled = previousFill
        }
        let status: StockOrderTodayOrderStatus = filled == 0
            ? .submitted : (filled == quantity ? .filled : .partiallyFilled)
        let order = Order(
            id: replacing?.id ?? UUID().uuidString,
            symbol: symbol,
            side: direction,
            status: status,
            price: model.price,
            quantity: quantity.formatted(.number.locale(Locale(identifier: "en_US_POSIX"))),
            filledQuantity: index.map { entries[$0].filledQuantity } ?? "0",
            type: model.orderType,
            period: model.effectPeriod,
            isToday: true
        )
        if let index {
            entries[index] = order
        } else {
            entries.insert(order, at: 0)
        }
        return true
    }

    func cancel(_ item: StockOrderTodayOrderItem) {
        guard let index = entries.firstIndex(where: { $0.id == item.id }),
              entries[index].status.isOpen else { return }
        entries[index].status = .cancelled
    }

    func symbol(for item: StockOrderTodayOrderItem) -> StockOrderSymbol? {
        entries.first { $0.id == item.id }?.symbol
    }

    func terms(for item: StockOrderTodayOrderItem) -> (type: StockOrderOrderType, period: StockOrderEffectPeriod)? {
        guard let order = entries.first(where: { $0.id == item.id }) else { return nil }
        return (order.type, order.period)
    }

    private func number(_ value: String) -> Decimal? {
        Decimal(string: value.replacingOccurrences(of: ",", with: ""), locale: Locale(identifier: "en_US_POSIX"))
    }
}

private extension StockOrderTodayOrderStatus {
    var isOpen: Bool {
        switch self {
        case .pending, .submitted, .partiallyFilled: true
        case .filled, .failed, .expired, .cancelled: false
        }
    }
}

struct DuoStockActivity: View {
    @ObservedObject var model: StockOrderDemoViewModel
    @ObservedObject var ledger: DuoStockLedger
    let width: CGFloat
    let onAction: (StockOrderTodayOrderItem, StockOrderTodayOrderAction) -> Void
    let onHolding: (StockHoldingItem) -> Void
    let onHoldingQuote: (StockHoldingItem) -> Void
    let onHoldingDetails: (StockHoldingItem) -> Void
    let onHistory: () -> Void

    @Environment(\.demoLanguage) private var language

    var body: some View {
        StockOrderOrdersAndPositions(
            selectedTab: $model.selectedOrdersTab,
            viewportWidth: width,
            usesDuoLayout: true,
            todayOrders: ledger.orders(language: language),
            holdingSections: Self.holdings,
            onHistoryOrders: onHistory,
            onOrderAction: onAction,
            onQuote: onHoldingQuote,
            onOrder: onHolding,
            onDetails: onHoldingDetails
        )
    }

    // Reuse the five HK/US examples without repeating the 00700 quote.
    private static let holdings = [StockHoldingMarketSection].preview
        .filter { $0.market != .chinaA }
        .map { section in
            StockHoldingMarketSection(
                market: section.market,
                holdings: section.holdings.filter { $0.id != "hk-zhipu" }
            )
        }
}

enum DuoStockDrilldown {
    case history
    case details(StockOrderTodayOrderItem)
    case holding(StockHoldingItem)
}

/// The parent supplies the current pane's title and back control. Expanding
/// a historical order only reveals rows inside this scroll view.
struct DuoStockDrilldownView: View {
    let destination: DuoStockDrilldown
    @ObservedObject var ledger: DuoStockLedger
    @Environment(\.demoLanguage) private var language
    @Environment(\.marketColorReversed) private var marketColorReversed

    var body: some View {
        switch destination {
        case .history:
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(ledger.history(language: language)) { order in
                        DisclosureGroup {
                            details(order)
                        } label: {
                            historyLabel(order)
                        }
                        .tint(Color("color-text2"))
                        .accessibilityIdentifier("stockOrder.duo.history.\(order.id)")
                        Divider()
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .accessibilityIdentifier("stockOrder.duo.history")
        case let .details(item):
            ScrollView {
                let current = ledger.orders(language: language).first { $0.id == item.id } ?? item
                details(current)
                    .padding(.horizontal, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .accessibilityIdentifier("stockOrder.duo.details")
        case let .holding(item):
            ScrollView {
                holdingDetails(item)
                    .padding(.horizontal, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .accessibilityIdentifier("stockOrder.duo.holdingDetails")
        }
    }

    private func historyLabel(_ order: StockOrderTodayOrderItem) -> some View {
        HStack(spacing: 8) {
            Text(language.text(order.side.titleKey))
                .foregroundStyle(order.side.color)
            VStack(alignment: .leading, spacing: 2) {
                Text(order.productName)
                Text(order.symbol)
                    .modifier(CustomFontModifier(size: 14, font: .regular, lineHeight: 20))
                    .foregroundStyle(Color("color-text2"))
            }
            Spacer(minLength: 0)
            HStack(spacing: 2) {
                Image(order.status.iconAssetName)
                    .frame(width: 12, height: 12)
                    .accessibilityHidden(true)
                Text(language.text(order.status.titleKey))
                    .modifier(CustomFontModifier(size: 14, font: .regular, lineHeight: 20))
            }
        }
        .modifier(CustomFontModifier(size: 16, font: .regular, lineHeight: 24))
        .foregroundStyle(Color("color-text1"))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(minHeight: 62)
        .contentShape(Rectangle())
    }

    private func details(_ order: StockOrderTodayOrderItem) -> some View {
        VStack(spacing: 0) {
            field(.symbolHeader, "\(order.productName) (\(order.symbol))")
            field(.direction, language.text(order.side.titleKey), color: order.side.color)
            field(.orderStatusHeader, language.text(order.status.titleKey))
            if let terms = ledger.terms(for: order) {
                field(.orderType, language.text(terms.type.titleKey))
                field(.effectPeriod, language.text(terms.period.titleKey))
            }
            field(.orderPriceHeader, order.price)
            field(.quantityFilledHeader, "\(order.quantity) / \(order.filledQuantity)")
        }
    }

    private func holdingDetails(_ item: StockHoldingItem) -> some View {
        let name = language.securityName(id: item.id, fallback: item.name)
        return VStack(spacing: 0) {
            field(.symbolHeader, "\(name) (\(item.symbol))")
            field(.securitiesMarketValue, item.marketValue)
            field(.quantity, item.quantity)
            field(.lastCostHeader, "\(item.currentPrice) / \(item.costPrice)")
            field(.todayProfitLoss, item.todayProfitLoss, color: item.todayTone.color(reversed: marketColorReversed))
            field(
                .positionProfitLoss,
                "\(item.holdingProfitLoss) (\(item.holdingProfitLossRate))",
                color: item.holdingTone.color(reversed: marketColorReversed)
            )
            field(.portfolioWeightHeader, item.holdingRatio)
        }
    }

    private func field(_ key: DemoCopyKey, _ value: String, color: Color = Color("color-text1")) -> some View {
        LabeledContent {
            Text(value)
                .foregroundStyle(color)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        } label: {
            Text(language.text(key))
                .foregroundStyle(Color("color-text2"))
        }
        .modifier(CustomFontModifier(size: 16, font: .regular, lineHeight: 24))
        .frame(minHeight: 44)
    }
}
