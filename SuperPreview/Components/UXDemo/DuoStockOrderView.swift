//  Duo stock order demo. Quotes and orders use local fixtures only.
import SwiftUI

enum DuoOrderEntry: Hashable {
    case trade(StockOrderSymbol?)
    case orders

    func hash(into hasher: inout Hasher) {
        switch self {
        case let .trade(symbol): hasher.combine(symbol?.id)
        case .orders: hasher.combine("orders")
        }
    }
}

extension StockOrderSymbol {
    static let duoTesla = StockOrderSymbol(
        id: "TSLA", fallbackName: "特斯拉", localizationID: "wl-us-tesla", market: .us,
        quote: .init(
            price: "1776.740", changePercent: "+0.25%", trend: .up,
            miniKPoints: ChartMockData.miniChart_50_point.normalized, session: .regular
        ),
        searchAliases: ["Tesla", "特斯拉"]
    )

    init(holding: StockHoldingItem) {
        let stock = Self.orderSymbol(holding.symbol)
        if holding.dailyChangePercent == nil, let stock {
            self = stock
            return
        }
        let dailyChange = holding.dailyChangePercent ?? "--"
        let trend: StockOrderQuoteTrend
        switch Double(dailyChange.replacingOccurrences(of: "%", with: "")) ?? 0 {
        case let value where value > 0: trend = .up
        case let value where value < 0: trend = .down
        default: trend = .flat
        }
        self.init(
            id: holding.symbol, fallbackName: holding.name, localizationID: stock?.localizationID ?? holding.id,
            market: stock?.market ?? Self.market(for: holding.symbol),
            quote: .init(
                price: holding.currentPrice, changePercent: dailyChange,
                trend: trend,
                miniKPoints: stock?.quote.miniKPoints ?? ChartMockData.miniChart_50_point.normalized,
                session: .regular
            ),
            searchAliases: stock?.searchAliases ?? []
        )
    }

    private static func market(for code: String) -> StockOrderMarket {
        if !code.allSatisfy(\.isNumber) { return .us }
        return code.count == 5 ? .hk : .china
    }

    static func orderSymbol(_ code: String) -> StockOrderSymbol? {
        if code == duoTesla.id { return .duoTesla }
        return StockOrderDemoViewModel.searchableSymbols.first { $0.id == code }
    }
}

private struct DuoOrderAmendment: Identifiable {
    let item: StockOrderTodayOrderItem
    let model: StockOrderDemoViewModel
    var id: String { item.id }
    var side: StockOrderConfirmationSide { item.side == .buy ? .buy : .sell }

    @MainActor
    init?(item: StockOrderTodayOrderItem, ledger: DuoStockLedger) {
        guard let symbol = ledger.symbol(for: item), let terms = ledger.terms(for: item) else { return nil }
        self.item = item
        model = StockOrderDemoViewModel(initialSelection: symbol)
        model.orderType = terms.type
        model.effectPeriod = terms.period
        model.quantity = item.quantity.replacingOccurrences(of: ",", with: "")
        if !model.isMarketOrder {
            model.priceTarget = .specifiedPrice
            model.price = item.price.replacingOccurrences(of: ",", with: "")
        }
    }
}

struct DuoStockOrderView: View {
    @ObservedObject var ledger: DuoStockLedger
    @StateObject private var model: StockOrderDemoViewModel
    private let amendment: DuoOrderAmendment?
    private let showsOrders: Bool
    @State private var presentedAmendment: DuoOrderAmendment?
    @State private var modal: DuoOrderModal?
    @State private var coupon: DuoTradingCoupon?
    @State private var drilldown: DuoStockDrilldown?
    @State private var quoteOnly: StockOrderSymbol?
    @State private var inspectedQuote: StockOrderSymbol?
    @State private var initialized = false
    @State private var cancelling: StockOrderTodayOrderItem?
    @State private var scrollPosition = ScrollPosition(edge: .top)
    @AppStorage(StockOrderAdvancedTradingPreferences.enabledKey) private var highFrequency = false
    @State private var section: StockOrderAdvancedTradingSection = .trade
    @Environment(\.dismiss) private var dismiss
    @Environment(\.demoLanguage) private var language
    @Environment(\.toastPresenter) private var toast
    @EnvironmentObject private var languageStore: DemoLanguageStore

    init(entry: DuoOrderEntry, ledger: DuoStockLedger) {
        self.ledger = ledger
        amendment = nil
        _ = StockOrderAdvancedTradingPreferences.prepareForUITesting
        switch entry {
        case let .trade(symbol):
            _model = StateObject(wrappedValue: StockOrderDemoViewModel(initialSelection: symbol))
            showsOrders = false
        case .orders:
            _model = StateObject(wrappedValue: StockOrderDemoViewModel())
            showsOrders = true
        }
    }

    private init(amendment: DuoOrderAmendment, ledger: DuoStockLedger) {
        self.ledger = ledger
        self.amendment = amendment
        showsOrders = false
        _model = StateObject(wrappedValue: amendment.model)
    }

    private var quote: StockOrderSymbol { quoteOnly ?? inspectedQuote ?? model.selection ?? .duoTesla }
    private var showsSwitcher: Bool {
        highFrequency && !showsOrders && amendment == nil && drilldown == nil && quoteOnly == nil
    }

    var body: some View {
        DuoOrderViewport { layout, width in
            DuoOrderColumns(layout: layout, width: width, isPresentingSheet: modal != nil) {
                DuoStockQuotePane(symbol: quote)
            } ticket: { ticketWidth in
                content(layout: layout, width: ticketWidth)
                    .modifier(DuoQuickSwitch(
                        enabled: showsSwitcher, layout: layout, selection: $section
                    ))
            } rail: {
                DuoOrderRail(controls: controls)
            } sheet: { ticketWidth in
                DuoOrderSheetHost(destination: modal, ticketWidth: ticketWidth, close: closeSheet) { destination, compact in
                    sheet(destination, layout: layout, compact: compact)
                }
            }
            .onAppear {
                guard !initialized else { return }
                initialized = true
                if let index = model.recentSymbols.firstIndex(where: { $0.id == "00700" }) {
                    model.recentSymbols.insert(model.recentSymbols.remove(at: index), at: 0)
                }
                if layout.isLandscape, model.selection == nil, !showsOrders {
                    model.selection = .duoTesla
                }
            }
            .onChange(of: layout) { _, current in
                if current.isLandscape && section == .market { section = .trade }
                if current.isLandscape, let quoteOnly {
                    inspectedQuote = quoteOnly
                    self.quoteOnly = nil
                }
            }
        }
        .onChange(of: model.selection) { _, _ in
            model.synchronizeSelection()
            coupon = nil
            quoteOnly = nil
            inspectedQuote = nil
            if section == .positions { section = .trade }
            scrollPosition.scrollTo(edge: .top)
        }
        .onChange(of: highFrequency) { _, _ in
            section = .trade
            quoteOnly = nil
            inspectedQuote = nil
        }
        .onChange(of: section) { _, current in
            if current == .trade { inspectedQuote = nil }
        }
        .navigationBackSwipe(
            modal == nil && drilldown == nil && quoteOnly == nil ? .edge : .disabled,
            participatesInNavigationBackSwipe: amendment == nil
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(amendment == nil ? "duo.order" : "duo.order.amend")
        .accessibilityHidden(presentedAmendment != nil)
        // Keep the original order list, its scroll position and any unsent
        // ticket mounted while the amendment owns its own full-screen draft.
        .fullScreenCover(item: $presentedAmendment) { edit in
            DuoStockOrderView(amendment: edit, ledger: ledger)
        }
        .alert(language.text(.cancelOrder), isPresented: cancellationPresented, presenting: cancelling) { item in
            Button(language.text(.cancel), role: .cancel) { }
            Button(language.text(.confirm), role: .destructive) {
                ledger.cancel(item)
                toast?.show(language.text(.toastOrderCancelled))
            }
        } message: { item in
            Text("\(item.productName) (\(item.symbol)) · \(item.quantity) × \(item.price)")
        }
    }

    private var cancellationPresented: Binding<Bool> {
        Binding(get: { cancelling != nil }, set: { if !$0 { cancelling = nil } })
    }

    private var controls: DuoOrderControls {
        DuoOrderControls(
            closing: amendment != nil,
            back: goBack,
            settings: { modal = .settings },
            refresh: {
                if model.priceTarget != .specifiedPrice {
                    model.updateDuoPriceTarget(model.priceTarget)
                }
                scrollPosition.scrollTo(edge: .top)
                HapticManager.instance.impactHaptic(type: .light)
            },
            showsTools: drilldown == nil && quoteOnly == nil && (amendment != nil || !showsOrders)
                && (!showsSwitcher || section == .trade),
            utilitySection: showsSwitcher && (section == .market || section == .positions) ? section : nil,
            search: { modal = .search(.quote) },
            shareText: "\(quote.localizedName(for: language)) (\(quote.id))  \(quote.quote.price)  \(quote.quote.changePercent)",
            messages: {
                if let item = ledger.orders(language: language).first {
                    toast?.show("\(item.productName) · \(language.text(item.side.titleKey)) · \(language.text(item.status.titleKey))")
                } else {
                    toast?.show(language.text(.noTodayOrders))
                }
            }
        )
    }

    @ViewBuilder
    private func content(layout: DuoOrderLayout, width: CGFloat) -> some View {
        if let drilldown {
            VStack(spacing: 0) {
                DuoOrderHeader(title: drilldownTitle(drilldown), controls: controls)
                DuoStockDrilldownView(destination: drilldown, ledger: ledger)
            }
        } else if let quoteOnly, !layout.isLandscape {
            VStack(spacing: 0) {
                DuoOrderHeader(title: quoteOnly.id + "  " + quoteOnly.localizedName(for: language), controls: controls)
                DuoStockQuotePane(symbol: quoteOnly, hidesHeader: true)
            }
        } else if amendment == nil && (showsOrders || (highFrequency && section == .orders)) {
            DuoStockOrdersPane(
                ledger: ledger, controls: controls,
                onAction: { orderAction($0, $1, layout: layout) },
                onHistory: { drilldown = .history }
            )
        } else if showsSwitcher && section == .market && !layout.isLandscape {
            DuoStockQuotePane(symbol: quote, bottomContentInset: 96, controls: controls)
        } else if showsSwitcher && section == .positions {
            DuoStockPositionsPane(
                controls: controls,
                onTrade: { section = .trade },
                onOrders: { section = .orders },
                onHolding: selectHolding,
                onHoldingQuote: { showQuote(StockOrderSymbol(holding: $0), layout: layout) },
                onHoldingDetails: { drilldown = .holding($0) }
            )
        } else {
            orderTicket(layout: layout, width: width)
        }
    }

    private func orderTicket(layout: DuoOrderLayout, width: CGFloat) -> some View {
        let profile = model.profile
        return VStack(spacing: 0) {
            DuoOrderHeader(
                title: "\(language.text(profile.accountTitleKey))(\(profile.accountNumber))",
                subtitle: model.buyingPower.map { "\(language.text(.maximumBuyingPower)): \($0.displayValue)" },
                controls: controls
            )
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 8) {
                    DuoStockOrderForm(
                        model: model, hasSeparateQuote: layout.isLandscape || showsSwitcher,
                        amendmentSide: amendment?.side, coupon: coupon?.amount, modal: $modal
                    )
                    if showsSwitcher {
                        tradeActions(placement: .inline)
                    }
                    if amendment == nil {
                        DuoStockActivity(
                            model: model, ledger: ledger, width: width,
                            onAction: { orderAction($0, $1, layout: layout) },
                            onHolding: selectHolding,
                            onHoldingQuote: { showQuote(StockOrderSymbol(holding: $0), layout: layout) },
                            onHoldingDetails: { drilldown = .holding($0) },
                            onHistory: { drilldown = .history }
                        )
                    }
                }
                .padding(.top, 8)
                .padding(.bottom, 100)
                .frame(width: width, alignment: .topLeading)
            }
            .modifier(DuoOrderScrollObserver())
            .scrollPosition($scrollPosition)
            .scrollDismissesKeyboard(.immediately)
            .accessibilityIdentifier("duo.order.scroll")
            .overlay(alignment: .bottom) {
                if !showsSwitcher {
                    tradeActions(placement: .bottom)
                        .padding(.bottom, 24)
                }
            }
        }
    }

    private func tradeActions(placement: StockOrderTradeActionBarPlacement) -> some View {
        StockOrderTradeActionBar(
            placement: placement, singleSide: amendment?.side,
            onBuy: { confirm(.buy) }, onSell: { confirm(.sell) }
        )
    }

    private func drilldownTitle(_ destination: DuoStockDrilldown) -> String {
        switch destination {
        case .history: language.text(.historyOrders)
        case .details: language.text(.details)
        case .holding: language.text(.positionDetails)
        }
    }

    private func closeSheet() {
        modal = nil
    }

    @ViewBuilder
    private func sheet(_ destination: DuoOrderModal, layout: DuoOrderLayout, compact: Bool) -> some View {
        switch destination {
        case .search(let target):
            DuoStockOrderSearch(model: model, onSelect: { symbol in
                switch target {
                case .quote:
                    showQuote(symbol, layout: layout)
                case .ticket:
                    inspectedQuote = nil
                    model.isChartExpanded = false
                    model.selection = symbol
                }
            }, onClose: closeSheet)
        case .settings:
            let settings = StockOrderDebugPanel(
                language: $languageStore.language,
                isHighFrequencyTradingEnabled: $highFrequency,
                highFrequencyTradingVersion: .constant(.v1),
                showsVersionPicker: false, topInset: 0, onClose: closeSheet
            )
            .padding(.bottom, 24)
            VStack(spacing: 0) {
                StockOrderSheetHandle()
                ViewThatFits(in: .vertical) {
                    settings.fixedSize(horizontal: false, vertical: true)
                    ScrollView { settings }
                }
            }
            .background(Color("color-base1"))
        case .orderType:
            DuoStockOrderTypeSheet(model: model, close: closeSheet)
        case .effectPeriod:
            StockOrderEffectPeriodCards(selection: $model.effectPeriod, dismiss: closeSheet)
        case .coupon:
            DuoStockCouponSheet(coupon: $coupon, compact: compact, close: closeSheet)
        case let .confirmation(side):
            DuoStockConfirmationSheet(
                model: model, side: side, coupon: coupon?.amount,
                onCancel: closeSheet, onConfirm: { submit(side) }
            )
        }
    }

    private func confirm(_ side: StockOrderConfirmationSide) {
        guard model.selection != nil else {
            modal = .search(.ticket)
            return
        }
        if !model.isMarketOrder && Self.value(model.price) <= 0 {
            toast?.show(language.text(.enterPrice))
        } else if Self.value(model.quantity) <= 0 {
            toast?.show(language.text(.enterQuantity))
        } else if let item = amendment?.item, Self.value(model.quantity) < Self.value(item.filledQuantity) {
            let message = switch language {
            case .simplifiedChinese: "数量不能少于已成交数量"
            case .traditionalChinese: "數量不能少於已成交數量"
            case .english: "Quantity cannot be less than the filled quantity"
            }
            toast?.show(message + " " + item.filledQuantity)
        } else {
            modal = .confirmation(side)
        }
    }

    private static func value(_ text: String) -> Decimal {
        let value = text.replacingOccurrences(of: ",", with: "")
        return Decimal(string: value, locale: Locale(identifier: "en_US_POSIX")) ?? 0
    }

    private func submit(_ side: StockOrderConfirmationSide) {
        modal = nil
        guard ledger.submit(model: model, side: side, replacing: amendment?.item) else {
            toast?.show(language.text(.enterQuantity))
            return
        }
        if amendment != nil {
            dismiss()
        } else {
            coupon = nil
            model.selectedOrdersTab = .todayOrders
        }
        toast?.show(language.text(.toastOrderSubmitted))
    }

    private func selectHolding(_ holding: StockHoldingItem) {
        section = .trade
        quoteOnly = nil
        inspectedQuote = nil
        model.selection = StockOrderSymbol(holding: holding)
        scrollPosition.scrollTo(edge: .top)
    }

    private func showQuote(_ symbol: StockOrderSymbol, layout: DuoOrderLayout) {
        // Inspecting another instrument must not overwrite a partially filled ticket.
        if layout.isLandscape || showsSwitcher {
            inspectedQuote = symbol
            if !layout.isLandscape { section = .market }
        } else {
            quoteOnly = symbol
        }
    }

    private func orderAction(
        _ item: StockOrderTodayOrderItem, _ action: StockOrderTodayOrderAction, layout: DuoOrderLayout
    ) {
        switch action {
        case .quote:
            if let symbol = ledger.symbol(for: item) { showQuote(symbol, layout: layout) }
        case .amend:
            presentedAmendment = DuoOrderAmendment(item: item, ledger: ledger)
        case .cancel:
            cancelling = item
        case .details:
            drilldown = .details(item)
        }
    }

    private func goBack() {
        if drilldown != nil {
            drilldown = nil
        } else if quoteOnly != nil {
            quoteOnly = nil
        } else {
            dismiss()
        }
    }
}
