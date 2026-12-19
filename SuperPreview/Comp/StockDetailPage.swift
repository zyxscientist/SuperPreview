//
//  StockDetailPage.swift
//  SuperPreview
//
//  组件名称：股票详情页
//  简介：组合导航栏、报价、图表、盘口、交易模块和底部操作等详情内容。
//  用于：从自选、市场或交易入口进入的股票详情 Demo。
//

import SwiftUI

/// Keeps the relatively expensive mock-page assembly out of SwiftUI's body
/// recomputation path. The cache is scoped to one detail-page lifetime so a
/// changed instrument value still gets a fresh configuration key.
final class StockDetailPageConfigurationCache: ObservableObject {
    private struct CacheKey: Hashable {
        let instrument: StockDetailInstrument
        let includesBelowChartComponents: Bool
        let usMarketPhase: USMarketTradingPhase?
    }

    private var storage: [CacheKey: StockDetailPageConfiguration] = [:]

    func configuration(
        for instrument: StockDetailInstrument,
        includesBelowChartComponents: Bool = true,
        preservesOrderSession: Bool = false,
        at date: Date = Date()
    ) -> StockDetailPageConfiguration {
        let key = CacheKey(
            instrument: instrument,
            includesBelowChartComponents: includesBelowChartComponents,
            usMarketPhase: preservesOrderSession ? nil : StockDetailPageConfigurationFactory.currentUSMarketPhase(
                for: instrument,
                at: date
            )
        )

        let baseConfiguration: StockDetailPageConfiguration
        if let cachedConfiguration = storage[key] {
            baseConfiguration = cachedConfiguration
        } else {
            let configuration = StockDetailPageConfigurationFactory.make(
                for: instrument,
                includesBelowChartComponents: includesBelowChartComponents,
                preservesOrderSession: preservesOrderSession,
                now: date
            )
            storage[key] = configuration
            baseConfiguration = configuration
        }

        return StockDetailPageConfigurationFactory.refreshingTimestamp(
            in: baseConfiguration,
            at: date
        )
    }

    /// Builds and stores a configuration before the corresponding card is
    /// inserted into the visible scroll window. This warms data only; it
    /// does not create another StockDetailPage view.
    func prewarm(
        for instrument: StockDetailInstrument,
        includesBelowChartComponents: Bool = true
    ) {
        _ = configuration(
            for: instrument,
            includesBelowChartComponents: includesBelowChartComponents
        )
    }
}

/// The shared detail-page shell. The active instrument supplies the page
/// configuration, while the shell owns only navigation, paging, scroll reveal,
/// debug switching, and the fixed bottom action bar.
struct StockDetailPage: View {
    let onBack: (() -> Void)?
    let onRefresh: () -> Void
    let onOrderConfirmed: (StockOrderConfirmationSide) -> Void
    let onOrderAction: (StockOrderTodayOrderItem, StockOrderTodayOrderAction) -> Void
    let onLoadMore: () -> Void
    let onTrade: () -> Void
    let onWatchlist: () -> Void
    let onReminder: () -> Void
    let scrollInstruments: [StockDetailInstrument]?
    let presentationMode: StockDetailPagePresentationMode
    let showsBottomActionBar: Bool
    let advancedTradingBottomContentInset: CGFloat?
    let scrollRequestID: Int
    let configurationOverride: StockDetailPageConfiguration?
    let quoteDetailsExpansion: Binding<Bool>?
    let onScrollCardInteraction: (() -> Void)?

    @State private var activeInstrument: StockDetailInstrument
    @State private var selectedTab: StockDetailPageTab
    @State private var isQuoteDetailsExpanded = false
    @State private var relatedInfoInteraction = StockDetailRelatedInfoInteractionState()
    @State private var quoteScrollOffset: CGFloat = 0
    @State private var isShowingDebugSheet = false
    @State private var scrollSession: StockDetailScrollSession?
    @State private var pendingScrollExitInstrumentID: String?
    @State private var navigationBackSwipeRefreshID = 0
    @State private var isShowingStockOrder = false
    @State private var stockOrderInitialSelection: StockOrderSymbol?
    @State private var detailTimestampDate = Date()
    @StateObject private var configurationCache: StockDetailPageConfigurationCache

    @EnvironmentObject private var demoLanguageStore: DemoLanguageStore
    @EnvironmentObject private var demoAppearanceStore: DemoAppearanceStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    init(
        instrument: StockDetailInstrument,
        initialTab: StockDetailPageTab = .quote,
        scrollInstruments: [StockDetailInstrument]? = nil,
        presentationMode: StockDetailPagePresentationMode = .standard,
        showsBottomActionBar: Bool = true,
        advancedTradingBottomContentInset: CGFloat? = nil,
        scrollRequestID: Int = 0,
        configuration: StockDetailPageConfiguration? = nil,
        quoteDetailsExpansion: Binding<Bool>? = nil,
        onScrollCardInteraction: (() -> Void)? = nil,
        onBack: (() -> Void)? = nil,
        onRefresh: @escaping () -> Void = {},
        onOrderConfirmed: @escaping (StockOrderConfirmationSide) -> Void = { _ in },
        onOrderAction: @escaping (
            StockOrderTodayOrderItem,
            StockOrderTodayOrderAction
        ) -> Void = { _, _ in },
        onLoadMore: @escaping () -> Void = {},
        onTrade: @escaping () -> Void = {},
        onWatchlist: @escaping () -> Void = {},
        onReminder: @escaping () -> Void = {}
    ) {
        let initialTabs = configuration?.tabs ?? StockDetailPageVariant(instrument: instrument).tabs

        self.onBack = onBack
        self.onRefresh = onRefresh
        self.onOrderConfirmed = onOrderConfirmed
        self.onOrderAction = onOrderAction
        self.onLoadMore = onLoadMore
        self.onTrade = onTrade
        self.onWatchlist = onWatchlist
        self.onReminder = onReminder
        self.scrollInstruments = scrollInstruments
        self.presentationMode = presentationMode
        self.showsBottomActionBar = showsBottomActionBar
        self.advancedTradingBottomContentInset = advancedTradingBottomContentInset
        self.scrollRequestID = scrollRequestID
        self.configurationOverride = configuration
        self.quoteDetailsExpansion = quoteDetailsExpansion
        self.onScrollCardInteraction = onScrollCardInteraction
        _activeInstrument = State(initialValue: instrument)
        _selectedTab = State(
            initialValue: initialTabs.contains(initialTab) ? initialTab : .quote
        )
        if presentationMode.isDuoOrder, let configuration {
            let reminders = configuration.relatedItems.compactMap { item -> String? in
                if case .financialReport = item.content { return item.id }
                return nil
            }
            _relatedInfoInteraction = State(initialValue: .init(calendarAddedItemIDs: Set(reminders)))
        }
        _configurationCache = StateObject(wrappedValue: StockDetailPageConfigurationCache())
    }

    var body: some View {
        GeometryReader { geometry in
            let pageConfiguration = configuration

            ZStack(alignment: .bottom) {
                VStack(spacing: 0) {
                    if case let .duoOrder(hidesHeader) = presentationMode {
                        if !hidesHeader {
                            DuoStockQuoteHeader(
                                symbol: pageConfiguration.symbol,
                                quote: navbarQuote(for: pageConfiguration)
                            )
                        }
                    } else {
                        StockDetailNavbar(
                            symbol: activeInstrument.symbol,
                            name: activeInstrument.fallbackName,
                            quote: navbarQuote(for: pageConfiguration),
                            quoteRevealProgress: navbarRevealProgress,
                            onBack: handleBack,
                            onShare: handleDebugAction,
                            trailingAction: presentationMode == .standard ? .debug : .none,
                            presentation: presentationMode == .scrollCard ? .scroll : .standard,
                            shareAccessibilityLabel: activeLanguage.text(.debug)
                        )
                    }

                    if presentationMode != .scrollCard {
                        StockDetailPageHeaderTabs(
                            tabs: pageConfiguration.tabs,
                            selection: $selectedTab,
                            onInteraction: onScrollCardInteraction,
                            isReducedLiquidGlassUsageEnabled: demoAppearanceStore.isReducedLiquidGlassUsageEnabled
                        )
                    }

                    if presentationMode == .scrollCard {
                        scrollQuotePage(
                            configuration: pageConfiguration,
                            viewportWidth: geometry.size.width
                        )
                    } else {
                        TabView(selection: $selectedTab) {
                            ForEach(pageConfiguration.tabs) { tab in
                                page(
                                    for: tab,
                                    configuration: pageConfiguration,
                                    viewportWidth: geometry.size.width
                                )
                                    .tag(tab)
                            }
                        }
                        .id(activeInstrument.id)
                        .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                        .navigationBackSwipeContentLayoutProbe()
                    }
                }

                if presentationMode != .scrollCard && showsBottomActionBar {
                    fixedBottomActionBar
                }
            }
            // Keep the navbar, tab container, and quote content in one
            // identity boundary. Otherwise a cover dismissal can reveal a
            // newly-updated navbar while the cached TabView is still drawing
            // the instrument that was active when the cover opened.
            .id(activeInstrument.id)
            .ignoresSafeArea(.container, edges: presentationMode.isDuoOrder ? [] : .bottom)
        }
        .background(Color("color-base1"))
        .background(
            NavigationLink(
                destination: StockOrderDemoView(initialSelection: stockOrderInitialSelection),
                isActive: $isShowingStockOrder
            ) {
                EmptyView()
            }
            .hidden()
            .accessibilityIdentifier("stockDetail.stockOrder.navigation")
        )
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .overlay(alignment: .topLeading) {
            if PreviewRuntime.isUITesting, presentationMode != .scrollCard {
                Text(activeInstrument.id)
                    .frame(width: 1, height: 1)
                    .accessibilityIdentifier("stockDetail.committedInstrument")
                    .allowsHitTesting(false)
            }
        }
        .sheet(isPresented: debugSheetIsPresented) {
            StockDetailDebugSheet(
                selection: $activeInstrument,
                language: debugLanguageBinding,
                isReducedLiquidGlassUsageEnabled: reducedLiquidGlassUsageBinding
            )
            .environment(\.demoLanguage, activeLanguage)
        }
        .fullScreenCover(
            item: scrollSessionBinding,
            onDismiss: {
                pendingScrollExitInstrumentID = nil
                requestNavigationBackSwipeRefresh()
            }
        ) { session in
            StockDetailScrollView(
                instruments: session.instruments,
                selection: $activeInstrument,
                onExit: exitScroll(to:)
            )
            .environmentObject(demoLanguageStore)
            .environment(\.demoLanguage, activeLanguage)
        }
        .onChange(of: activeInstrument) { _, newInstrument in
            detailTimestampDate = Date()
            resetPageState()
            requestNavigationBackSwipeRefresh()
            completePendingScrollExitIfNeeded(for: newInstrument)
        }
        .onChange(of: scrollRequestID) { _, _ in
            presentScroll()
        }
        .task(id: activeInstrument.market) {
            guard activeInstrument.market == .us,
                  !(presentationMode.isDuoOrder && configurationOverride != nil) else { return }

            while !Task.isCancelled {
                await MainActor.run {
                    detailTimestampDate = Date()
                }

                do {
                    try await Task.sleep(nanoseconds: 1_000_000_000)
                } catch {
                    return
                }
            }
        }
        .onChange(of: scenePhase) { _, nextPhase in
            guard nextPhase == .active, activeInstrument.market == .us else { return }
            detailTimestampDate = Date()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockDetail.page")
        .navigationBackSwipe(
            .edge,
            prioritizesEdgeOverHorizontalContent: true,
            refreshID: navigationBackSwipeRefreshID,
            participatesInNavigationBackSwipe: presentationMode == .standard
        )
        .environment(\.demoLanguage, activeLanguage)
        .environment(\.isDuoOrderQuote, presentationMode.isDuoOrder)
    }

    private var configuration: StockDetailPageConfiguration {
        if presentationMode.isDuoOrder, let configurationOverride {
            return configurationOverride
        }

        let includesBelowChartComponents = presentationMode != .scrollCard

        if activeInstrument.market == .us {
            // Scroll cards receive a prewarmed snapshot. U.S. details instead
            // use their local phase-aware cache so the status can move from
            // after-hours to closed while the card remains on screen.
            return configurationCache.configuration(
                for: activeInstrument,
                includesBelowChartComponents: includesBelowChartComponents,
                preservesOrderSession: presentationMode.isDuoOrder,
                at: detailTimestampDate
            )
        }

        return configurationOverride ?? configurationCache.configuration(
            for: activeInstrument,
            includesBelowChartComponents: includesBelowChartComponents,
            at: detailTimestampDate
        )
    }

    private func page(
        for tab: StockDetailPageTab,
        configuration: StockDetailPageConfiguration,
        viewportWidth: CGFloat
    ) -> some View {
        Group {
            if tab == .quote {
                quotePage(configuration: configuration, viewportWidth: viewportWidth)
            } else if presentationMode.isDuoOrder {
                DuoStockQuoteTab(
                    tab: tab,
                    configuration: configuration,
                    relatedInfoInteraction: $relatedInfoInteraction,
                    bottomInset: quoteContentBottomInset
                )
            } else {
                StockDetailPageEmptyView(tab: tab)
            }
        }
    }

    private var quoteContentBottomInset: CGFloat {
        switch presentationMode {
        case .duoOrder:
            advancedTradingBottomContentInset ?? 16
        case .advancedTrading:
            advancedTradingBottomContentInset
                ?? StockOrderAdvancedTradingLayout.metrics(for: .v0).contentBottomInset
        case .standard, .scrollCard:
            StockDetailPageLayout.bottomClearance
        }
    }

    private func quotePage(
        configuration: StockDetailPageConfiguration,
        viewportWidth: CGFloat
    ) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                StockDetailQuoteData(
                    data: configuration.quoteData,
                    isExpanded: quoteDetailsExpansionBinding
                )

                if configuration.variant == .crypto {
                    StockDetailHistoryPerformance()
                }

                if !configuration.relatedItems.isEmpty {
                    StockDetailRelatedInfo(
                        items: configuration.relatedItems,
                        interactionState: $relatedInfoInteraction
                    )
                }

                StockDetailChart()

                if presentationMode.isDuoOrder, configuration.variant == .usStock {
                    DuoStockQuoteOffer()
                }

                if configuration.variant.showsTransactionModule {
                    if let positionState = configuration.positionState,
                       let transactionOrders = configuration.transactionOrders,
                       let historyOrders = configuration.historyOrders {
                        StockDetailTransactionModule(
                            symbol: configuration.symbol,
                            positionState: positionState,
                            orders: transactionOrders,
                            historyOrders: historyOrders,
                            onRefresh: onRefresh,
                            onOrderConfirmed: onOrderConfirmed,
                            onOrderAction: onOrderAction,
                            onLoadMore: onLoadMore
                        )
                    }
                }

                if let orderBookData = configuration.orderBookData {
                    StockDetailOrderBook(data: orderBookData)
                }

                if let brokerOrderBookData = configuration.brokerOrderBookData {
                    StockDetailBrokerOrderBook(data: brokerOrderBookData)
                }

                if configuration.variant.showsCapitalDistribution,
                   let capitalDistributionData = configuration.capitalDistributionData {
                    StockDetailCapitalDistribution(data: capitalDistributionData)
                }

                if configuration.variant.showsMoneyFlow,
                   let moneyFlowData = configuration.moneyFlowData {
                    moneyFlowCard(data: moneyFlowData)
                }

                disclaimer
            }
            .frame(width: viewportWidth, alignment: .topLeading)
            .padding(.bottom, quoteContentBottomInset)
        }
        .scrollBounceBehavior(.basedOnSize)
        .modifier(DuoOrderScrollObserver())
        .onScrollGeometryChange(for: CGFloat.self, of: { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top
        }) { _, offset in
            if !presentationMode.isDuoOrder {
                quoteScrollOffset = -offset
            }
        }
        .background(Color("color-base1"))
        .accessibilityIdentifier("stockDetail.page.quotePage")
    }

    private func scrollQuotePage(
        configuration: StockDetailPageConfiguration,
        viewportWidth: CGFloat
    ) -> some View {
        return VStack(spacing: 0) {
            StockDetailQuoteData(
                data: configuration.quoteData,
                isExpanded: quoteDetailsExpansionBinding,
                onBadgesTap: onScrollCardInteraction
            )

            if configuration.variant == .crypto {
                StockDetailHistoryPerformance()
            }

            if !configuration.relatedItems.isEmpty {
                StockDetailRelatedInfo(
                    items: configuration.relatedItems,
                    interactionState: $relatedInfoInteraction,
                    onInteraction: onScrollCardInteraction
                )
            }

            StockDetailChart()
                .frame(width: viewportWidth, alignment: .topLeading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: viewportWidth, alignment: .topLeading)
        // Scroll omits everything below the chart. Keep the remaining page
        // height flexible and pin the content to the same top edge instead of
        // letting the outer bottom-aligned stack turn the difference into a
        // blank area above the navbar.
        .frame(maxHeight: .infinity, alignment: .topLeading)
        .clipped()
        .background(Color("color-base1"))
        .accessibilityIdentifier("stockDetail.page.quotePage")
    }

    private var quoteDetailsExpansionBinding: Binding<Bool> {
        quoteDetailsExpansion ?? $isQuoteDetailsExpanded
    }

    private func navbarQuote(for pageConfiguration: StockDetailPageConfiguration) -> StockDetailNavbarQuote {
        // An order can show a regular quote with a separate extended-hours row.
        let isRegularOrder = presentationMode.isDuoOrder && pageConfiguration.symbol.quote.session == .regular
        return StockDetailNavbarQuote(
            session: isRegularOrder ? .trading : pageConfiguration.quoteData.timestamp.session,
            price: pageConfiguration.quoteData.price,
            change: pageConfiguration.quoteData.change,
            changePercent: pageConfiguration.quoteData.changePercent,
            trend: pageConfiguration.quoteData.trend.navbarTrend
        )
    }

    private var navbarRevealProgress: CGFloat {
        guard selectedTab == .quote else { return 1 }

        let revealStart: CGFloat = 100
        let revealDistance: CGFloat = 24
        let progress = (-quoteScrollOffset - revealStart) / revealDistance
        return min(max(progress, 0), 1)
    }

    private func handleBack() {
        if let onBack {
            onBack()
        } else {
            dismiss()
        }
    }

    private func handleDebugAction() {
        guard presentationMode == .standard else { return }
        isShowingDebugSheet = true
    }

    private func requestNavigationBackSwipeRefresh() {
        navigationBackSwipeRefreshID &+= 1
    }

    private func handleTrade() {
        guard presentationMode == .standard || presentationMode == .advancedTrading,
              activeInstrument.kind != .fund,
              activeInstrument.market.stockOrderMarket != nil else {
            return
        }

        if presentationMode == .standard {
            // Capture the symbol at the moment of the tap. This keeps a later
            // detail-page refresh or market-session update from changing the
            // order page that is already being presented.
            stockOrderInitialSelection = configuration.symbol
            isShowingStockOrder = true
        }
        onTrade()
    }

    private func presentScroll() {
        guard presentationMode != .scrollCard else { return }

        let snapshot = normalizedScrollInstruments
        guard !snapshot.isEmpty else { return }

        scrollSession = StockDetailScrollSession(
            instruments: snapshot
        )
    }

    private func exitScroll(to instrument: StockDetailInstrument) {
        guard presentationMode != .scrollCard, scrollSession != nil else { return }

        pendingScrollExitInstrumentID = instrument.id

        if activeInstrument.id != instrument.id {
            commitActiveInstrumentWithoutAnimation(instrument)
        } else {
            // The current card has already committed the selection, but its
            // presenting page may still be waiting for SwiftUI to render the
            // corresponding content tree. Use the same next-run-loop exit
            // path as a newly selected card instead of dismissing inline.
            completePendingScrollExitIfNeeded(for: instrument)
        }
    }

    private func completePendingScrollExitIfNeeded(for instrument: StockDetailInstrument) {
        guard presentationMode != .scrollCard,
              pendingScrollExitInstrumentID == instrument.id else {
            return
        }

        // Task.yield() can resume before SwiftUI commits the presenting page's
        // new layout. Queue dismissal on the next main-run-loop turn so the
        // fullScreenCover's exit animation can only reveal the new instrument.
        DispatchQueue.main.async {
            guard pendingScrollExitInstrumentID == instrument.id,
                  scrollSession != nil,
                  activeInstrument.id == instrument.id else {
                return
            }

            pendingScrollExitInstrumentID = nil
            scrollSession = nil
        }
    }

    private func commitActiveInstrumentWithoutAnimation(_ instrument: StockDetailInstrument) {
        var transaction = Transaction()
        transaction.animation = nil
        transaction.disablesAnimations = true

        withTransaction(transaction) {
            activeInstrument = instrument
        }
    }

    private var normalizedScrollInstruments: [StockDetailInstrument] {
        guard activeInstrument.kind != .fund, activeInstrument.market != .fund else {
            return []
        }

        guard let scrollInstruments, !scrollInstruments.isEmpty else {
            return [activeInstrument]
        }

        var seen = Set<String>()
        let filtered = scrollInstruments.filter { instrument in
            guard instrument.kind != .fund, instrument.market != .fund else { return false }
            return seen.insert(instrument.id).inserted
        }

        guard filtered.contains(where: { $0.id == activeInstrument.id }) else {
            return [activeInstrument]
        }

        return filtered
    }

    private func resetPageState() {
        selectedTab = .quote
        isQuoteDetailsExpanded = false
        relatedInfoInteraction = .init()
        quoteScrollOffset = 0
    }

    private func moneyFlowCard(data: StockDetailMoneyFlowTrendData) -> some View {
        StockDetailMoneyFlowTrend(data: data)
            .padding(.vertical, StockDetailPageLayout.moneyFlowCardPadding)
            .frame(maxWidth: .infinity)
            .background(Color("color-base1"))
            .clipShape(
                RoundedRectangle(
                    cornerRadius: StockDetailPageLayout.cardCornerRadius,
                    style: .continuous
                )
            )
            .accessibilityIdentifier("stockDetail.page.moneyFlowCard")
    }

    private var disclaimer: some View {
        Text(disclaimerText)
            .modifier(
                CustomFontModifier(
                    size: StockDetailPageLayout.disclaimerFontSize,
                    font: .regular,
                    lineHeight: StockDetailPageLayout.disclaimerLineHeight
                )
            )
            .foregroundColor(Color("color-text3"))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(StockDetailPageLayout.disclaimerPadding)
            .frame(
                maxWidth: .infinity,
                minHeight: StockDetailPageLayout.disclaimerMinimumHeight,
                alignment: .center
            )
            .background(Color("color-base1"))
            .clipShape(
                RoundedRectangle(
                    cornerRadius: StockDetailPageLayout.cardCornerRadius,
                    style: .continuous
                )
            )
            .accessibilityIdentifier("stockDetail.page.disclaimer")
    }

    private var disclaimerText: String {
        activeLanguage.text(.stockDetailDisclaimer)
    }

    private var activeLanguage: DemoLanguage {
        demoLanguageStore.language
    }

    private var debugSheetIsPresented: Binding<Bool> {
        presentationMode == .standard ? $isShowingDebugSheet : .constant(false)
    }

    private var scrollSessionBinding: Binding<StockDetailScrollSession?> {
        presentationMode != .scrollCard ? $scrollSession : .constant(nil)
    }

    private var debugLanguageBinding: Binding<DemoLanguage> {
        Binding(
            get: { demoLanguageStore.language },
            set: { demoLanguageStore.language = $0 }
        )
    }

    private var reducedLiquidGlassUsageBinding: Binding<Bool> {
        Binding(
            get: { demoAppearanceStore.isReducedLiquidGlassUsageEnabled },
            set: { demoAppearanceStore.setReducedLiquidGlassUsageEnabled($0) }
        )
    }

    private var fixedBottomActionBar: some View {
        VStack(spacing: 0) {
            StockDetailBottomActionBar(
                onTrade: handleTrade,
                onWatchlist: onWatchlist,
                onReminder: onReminder,
                onScroll: presentScroll
            )
            .frame(height: StockDetailPageLayout.bottomBarHeight)

            Color.clear
                .frame(height: StockDetailPageLayout.homeIndicatorAreaHeight)
        }
        .frame(height: StockDetailPageLayout.bottomBarContainerHeight)
        .background(Color.clear)
        .accessibilityIdentifier("stockDetail.page.fixedBottomActionBar")
    }
}

private struct StockDetailPageHeaderTabs: View {
    let tabs: [StockDetailPageTab]
    @Binding var selection: StockDetailPageTab
    let onInteraction: (() -> Void)?
    let isReducedLiquidGlassUsageEnabled: Bool

    @Environment(\.demoLanguage) private var language
    @Environment(\.isDuoOrderQuote) private var isDuoOrderQuote
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var selectionAnimation: Animation? {
        reduceMotion ? nil : .smooth(duration: 0.32, extraBounce: 0)
    }

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal, showsIndicators: false) {
                tabButtons
                    .padding(.leading, StockDetailPageHeaderTabsLayout.leadingInset)
                    .padding(.trailing, 48)
                    .padding(.vertical, StockDetailPageHeaderTabsLayout.rowVerticalInset)
                    .animation(selectionAnimation, value: selection)
            }
            .onChange(of: selection) { _, tab in
                guard isDuoOrderQuote else { return }
                withAnimation(selectionAnimation) { reader.scrollTo(tab.id) }
            }
        }
        .frame(height: StockDetailPageHeaderTabsLayout.height)
        .background(Color("color-base1"))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockDetail.page.headerTabs")
    }

    private var tabButtons: some View {
        HStack(spacing: isDuoOrderQuote ? 0 : StockDetailPageHeaderTabsLayout.tabSpacing) {
            ForEach(tabs) { tab in
                let isSelected = selection == tab

                Button {
                    if let onInteraction {
                        onInteraction()
                        return
                    }

                    guard selection != tab else { return }
                    selection = tab
                } label: {
                    Text(tab.title(for: language))
                        .modifier(
                            CustomFontModifier(
                                size: StockDetailPageHeaderTabsLayout.fontSize,
                                font: isSelected ? .bold : .regular,
                                lineHeight: StockDetailPageHeaderTabsLayout.lineHeight
                            )
                        )
                        .foregroundColor(
                            isSelected
                                ? (isReducedLiquidGlassUsageEnabled ? Color("color-textr") : Color("color-text1"))
                                : Color("color-text-60")
                        )
                        .padding(.horizontal, StockDetailPageHeaderTabsLayout.itemHorizontalPadding)
                        .frame(height: StockDetailPageHeaderTabsLayout.itemHeight)
                        .transaction { transaction in
                            transaction.animation = nil
                        }
                        .anchorPreference(
                            key: StockDetailPageTabFramePreferenceKey.self,
                            value: .bounds
                        ) { anchor in
                            [tab: anchor]
                        }
                        // Keep the Figma-sized visual pill while retaining a
                        // comfortable 44pt vertical hit target for each tab.
                        .frame(height: StockDetailPageHeaderTabsLayout.tapTargetHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityLabel(tab.title(for: language))
                .accessibilityIdentifier("stockDetail.page.headerTab.\(tab.rawValue)")
            }
        }
        .backgroundPreferenceValue(StockDetailPageTabFramePreferenceKey.self) { anchors in
            GeometryReader { proxy in
                if let selectedAnchor = anchors[selection] {
                    let selectedFrame = proxy[selectedAnchor]

                    selectionBackground
                        .frame(width: selectedFrame.width, height: selectedFrame.height)
                        .position(x: selectedFrame.midX, y: selectedFrame.midY)
                }
            }
        }
    }

    @ViewBuilder
    private var selectionBackground: some View {
        if isReducedLiquidGlassUsageEnabled {
            Capsule()
                .fill(Color("color-baser"))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        } else if #available(iOS 26.0, *) {
            Color.clear
                .glassEffect(.regular, in: Capsule())
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        } else {
            Capsule()
                .fill(Color("color-baser"))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

private struct StockDetailPageEmptyView: View {
    let tab: StockDetailPageTab

    @Environment(\.demoLanguage) private var language

    var body: some View {
        Color("color-base1")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityLabel(tab.title(for: language))
            .accessibilityIdentifier("stockDetail.page.empty.\(tab.rawValue)")
    }
}

private struct StockDetailDebugSheet: View {
    @Binding var selection: StockDetailInstrument
    @Binding var language: DemoLanguage
    @Binding var isReducedLiquidGlassUsageEnabled: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.demoLanguage) private var interfaceLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(interfaceLanguage.text(.debug))
                    .modifier(CustomFontModifier(size: 20, font: .bold, lineHeight: 28))
                    .foregroundColor(Color("color-text1"))

                Spacer()

                Button(interfaceLanguage.text(.done)) {
                    dismiss()
                }
                .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 24))
                .foregroundColor(Color("color-blue1"))
                .accessibilityIdentifier("stockDetail.debug.done")
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 12)

            DemoLanguagePicker(language: $language)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                .accessibilityIdentifier("stockDetail.debug.language")

            DemoToastControls()
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

            DemoTouchToggle()
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

            DemoMarketColorPicker()
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

            DemoLiquidGlassUsageToggle(
                isReducedLiquidGlassUsageEnabled: $isReducedLiquidGlassUsageEnabled
            )
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            .accessibilityIdentifier("stockDetail.debug.reduceLiquidGlass")

            ScrollView(showsIndicators: false) {
                VStack(spacing: 8) {
                    ForEach(StockDetailDebugSamples.all) { instrument in
                        debugRow(instrument)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .background(Color("color-base1").ignoresSafeArea())
        .presentationDragIndicator(.visible)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockDetail.debug.sheet")
    }

    private func debugRow(_ instrument: StockDetailInstrument) -> some View {
        let isSelected = selection.id == instrument.id

        return Button {
            selection = instrument
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(displayName(for: instrument))
                        .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 22))
                        .foregroundColor(Color("color-text1"))
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text("\(instrument.symbol) · \(variantTitle(for: instrument))")
                        .modifier(CustomFontModifier(size: 13, font: .regular, lineHeight: 18))
                        .foregroundColor(Color("color-text-60"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(Color("color-blue1"))
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 64)
            .background(
                isSelected
                    ? Color("color-blue1").opacity(0.08)
                    : Color("color-grayscale1"),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel("\(displayName(for: instrument)), \(instrument.symbol)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("stockDetail.debug.instrument.\(instrument.id)")
    }

    private func variantTitle(for instrument: StockDetailInstrument) -> String {
        let variant = StockDetailPageVariant(instrument: instrument)
        return interfaceLanguage.text(variant.debugTitleKey)
    }

    private func displayName(for instrument: StockDetailInstrument) -> String {
        instrument.localizationID.map {
            interfaceLanguage.securityName(id: $0, fallback: instrument.fallbackName)
        } ?? instrument.fallbackName
    }
}

private enum StockDetailPageLayout {
    static let bottomBarHeight = StockTradingBottomLayout.actionBarHeight
    static let homeIndicatorAreaHeight = StockTradingBottomLayout.homeIndicatorAreaHeight
    static let bottomBarContainerHeight: CGFloat = bottomBarHeight + homeIndicatorAreaHeight
    static let bottomClearance: CGFloat = bottomBarContainerHeight + 16
    static let moneyFlowCardPadding: CGFloat = 16
    static let cardCornerRadius: CGFloat = 16
    static let disclaimerFontSize: CGFloat = 11
    static let disclaimerLineHeight: CGFloat = 12
    static let disclaimerPadding: CGFloat = 16
    static let disclaimerMinimumHeight: CGFloat = 140
}

private enum StockDetailPageHeaderTabsLayout {
    static let height: CGFloat = 48
    static let leadingInset: CGFloat = 16
    static let rowVerticalInset: CGFloat = 2
    static let tabSpacing: CGFloat = 2
    static let itemHorizontalPadding: CGFloat = 14
    static let itemHeight: CGFloat = 28
    static let tapTargetHeight: CGFloat = 44
    static let fontSize: CGFloat = 14
    static let lineHeight: CGFloat = 20
}

private struct StockDetailPageTabFramePreferenceKey: PreferenceKey {
    static var defaultValue: [StockDetailPageTab: Anchor<CGRect>] = [:]

    static func reduce(
        value: inout [StockDetailPageTab: Anchor<CGRect>],
        nextValue: () -> [StockDetailPageTab: Anchor<CGRect>]
    ) {
        value.merge(nextValue(), uniquingKeysWith: { _, newValue in newValue })
    }
}

private extension StockDetailQuoteTrend {
    var navbarTrend: StockDetailNavbarQuote.Trend {
        switch self {
        case .up:
            .up
        case .down:
            .down
        case .flat:
            .flat
        }
    }
}

struct StockDetailPage_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            StockDetailPage(instrument: StockDetailDebugSamples.all[0])
                .environment(\.demoLanguage, .simplifiedChinese)
                .environmentObject(DemoLanguageStore(initialLanguage: .simplifiedChinese))
                .previewDisplayName("港股正股 · 可交互")

            StockDetailPage(instrument: StockDetailDebugSamples.all[1])
                .environment(\.demoLanguage, .english)
                .environmentObject(DemoLanguageStore(initialLanguage: .english))
                .preferredColorScheme(.dark)
                .previewDisplayName("HK ETF · English · Dark")

            StockDetailPage(instrument: StockDetailDebugSamples.all[2])
                .environment(\.demoLanguage, .simplifiedChinese)
                .environmentObject(DemoLanguageStore(initialLanguage: .simplifiedChinese))
                .previewDisplayName("美股正股 · Debug 可切换")

            StockDetailPage(instrument: StockDetailDebugSamples.all[3])
                .environment(\.demoLanguage, .english)
                .environmentObject(DemoLanguageStore(initialLanguage: .english))
                .previewDisplayName("US ETF · English")

            StockDetailPage(instrument: StockDetailDebugSamples.all[4])
                .environment(\.demoLanguage, .simplifiedChinese)
                .environmentObject(DemoLanguageStore(initialLanguage: .simplifiedChinese))
                .previewDisplayName("沪深正股")

            StockDetailPage(instrument: StockDetailDebugSamples.all[5])
                .environment(\.demoLanguage, .english)
                .environmentObject(DemoLanguageStore(initialLanguage: .english))
                .previewDisplayName("A-Share ETF · English")

            StockDetailPage(instrument: StockDetailDebugSamples.all[6])
                .environment(\.demoLanguage, .simplifiedChinese)
                .environmentObject(DemoLanguageStore(initialLanguage: .simplifiedChinese))
                .previewDisplayName("加密货币")
        }
        .environmentObject(DemoAppearanceStore())
        .previewLayout(.fixed(width: 402, height: 874))
    }
}
