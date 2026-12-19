//
//  TradeAggregationDuoView.swift
//  SuperPreview
//
//  组件名称：交易聚合 Duo 页面
//  简介：按 iPhone Duo 折叠竖屏与展开横屏两种姿态组织交易聚合内容。
//  用于：Duo 外屏的单栏布局与内屏的卡片流加持仓双栏布局。
//

import SwiftUI

extension EnvironmentValues {
    /// The order screen supplies its own title and floating tab bar.
    @Entry var isDuoOrderPositionsPane = false
}

enum TradeAggregationDuoLayout {
    /// Gap between the content column and the system pane-controls strip.
    static let paneControlsWidth = DuoPosture.paneControlsWidth
    /// Unfolded landscape: the card column's share of the content width.
    ///
    /// The design splits 867 pt of content into a 340 pt card column and a
    /// 527 pt holdings column.
    static let unfoldedPrimaryRatio: CGFloat = 340.0 / 867.0
    static let minimumAssetColumnWidth: CGFloat = 288
    static let minimumHoldingsColumnWidth: CGFloat = 360
    static let dividerHitWidth: CGFloat = 32
    static let cardSpacing: CGFloat = 16
    static let cardSelectionStrokeWidth: CGFloat = 2
    static let sectionSpacing: CGFloat = 12
    static let horizontalPadding: CGFloat = 16
    /// The quick menu is pinned to the bottom of the card column.
    ///
    /// The design gives it 82 pt: 12 pt of vertical padding around a 58 pt
    /// icon-and-title stack.
    static let quickMenuHeight: CGFloat = 82
    /// Vertical padding inside the pinned quick menu.
    static let quickMenuVerticalPadding: CGFloat = 12

    /// Height of the top bar the design reserves for the column title.
    static let titleBarHeight: CGFloat = 84
    /// Title inset from the top of the bar.
    static let titleBarTopInset: CGFloat = 24
    /// Title row height inside the bar.
    static let titleBarRowHeight: CGFloat = 48
    /// Title inset from the leading edge of the column.
    static let titleBarLeadingInset: CGFloat = 20
}

struct TradeAggregationDuoView: View {
    let posture: DuoPosture
    let onTrade: () -> Void
    let onTodayOrders: () -> Void
    let onStockOrder: (StockHoldingItem) -> Void
    let onStockQuote: (StockHoldingItem) -> Void
    let onStockDetails: (StockHoldingItem) -> Void
    @StateObject private var viewModel = TradeAggregationDemoViewModel()
    @State private var selectedCategory: AssetCategory = .stocks
    @State private var isNumberHidden = false
    @State private var primaryColumnRatio = TradeAggregationDuoLayout.unfoldedPrimaryRatio
    @GestureState private var dividerTranslation: CGFloat = 0
    @AppStorage(TradeAggregationExpansionStorageKey.duoSelectedCard)
    private var persistedSelectedCard = AssetCategory.stocks.rawValue
    @AppStorage(TradeAggregationExpansionStorageKey.duoCardOrder)
    private var persistedCardOrder = ""
    @EnvironmentObject private var demoAppearanceStore: DemoAppearanceStore
    @Environment(\.demoLanguage) private var language
    @Environment(\.isDuoOrderPositionsPane) private var isOrderPositionsPane

    init(
        posture: DuoPosture,
        onTrade: @escaping () -> Void = {},
        onTodayOrders: @escaping () -> Void = {},
        onStockOrder: @escaping (StockHoldingItem) -> Void = { _ in },
        onStockQuote: @escaping (StockHoldingItem) -> Void = { _ in },
        onStockDetails: @escaping (StockHoldingItem) -> Void = { _ in }
    ) {
        self.posture = posture
        self.onTrade = onTrade
        self.onTodayOrders = onTodayOrders
        self.onStockOrder = onStockOrder
        self.onStockQuote = onStockQuote
        self.onStockDetails = onStockDetails
    }

    var body: some View {
        Group {
            switch posture {
            case .foldedPortrait:
                foldedContent
            case .unfoldedLandscape:
                unfoldedContent
            }
        }
        .onAppear {
            // The stock order pane starts on stocks, independently of the
            // card last selected on the main trading screen.
            if !isOrderPositionsPane, let restored = AssetCategory(rawValue: persistedSelectedCard) {
                selectedCategory = restored
            }
        }
    }

    // MARK: - Folded portrait

    private var foldedContent: some View {
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: 0) {
                if !isOrderPositionsPane {
                    titleBar { pageTitle }
                }

                foldedColumn(width: proxy.size.width)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
        }
        .background(Color("color-base1").ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(isOrderPositionsPane ? "stockOrder.duo.positions.content" : "trade.duo.folded")
    }

    private func foldedColumn(width: CGFloat) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                totalAsset
                    .padding(.top, isOrderPositionsPane ? TradeAggregationDuoLayout.sectionSpacing : 0)

                Color.clear.frame(height: TradeAggregationDuoLayout.sectionSpacing)

                TradeAggregationMMFCard()

                Color.clear.frame(height: TradeAggregationDuoLayout.sectionSpacing)

                AssetCategoryTabBar(
                    selection: $selectedCategory,
                    isReducedLiquidGlassUsageEnabled: demoAppearanceStore.isReducedLiquidGlassUsageEnabled
                )

                subAssetCard(for: selectedCategory)
                    .padding(.horizontal, TradeAggregationDuoLayout.horizontalPadding)
                    .padding(.top, isOrderPositionsPane ? 0 : TradeAggregationDuoLayout.sectionSpacing)

                quickMenu(for: selectedCategory)
                    .frame(height: isOrderPositionsPane ? nil : TradeAggregationDuoLayout.quickMenuHeight)
                    .padding(.top, 22)

                holdingsTitle
                    .padding(.top, 22)

                holdingList(for: selectedCategory, width: width)
                    .padding(.top, 22)

                Color.clear.frame(height: isOrderPositionsPane ? 96 : 20)
            }
        }
        .accessibilityElement(children: .contain)
        .modifier(DuoOrderScrollObserver())
        .accessibilityIdentifier("trade.scroll")
    }

    // MARK: - Unfolded landscape

    private var unfoldedContent: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let defaultWidth = width * TradeAggregationDuoLayout.unfoldedPrimaryRatio
            let lowerLimit = min(defaultWidth, TradeAggregationDuoLayout.minimumAssetColumnWidth)
            let upperLimit = max(defaultWidth, width - TradeAggregationDuoLayout.minimumHoldingsColumnWidth)
            let restingWidth = min(max(width * primaryColumnRatio, lowerLimit), upperLimit)
            let primaryWidth = min(max(restingWidth + dividerTranslation, lowerLimit), upperLimit)
            let secondaryWidth = width - primaryWidth
            let resize: (CGFloat) -> Void = { proposedWidth in
                guard width > 0 else { return }
                primaryColumnRatio = min(max(proposedWidth, lowerLimit), upperLimit) / width
            }

            HStack(spacing: 0) {
                unfoldedPrimaryColumn
                    .frame(width: primaryWidth)

                unfoldedSecondaryColumn(width: secondaryWidth)
                    .frame(width: secondaryWidth)
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
            .overlay(alignment: .leading) {
                columnDivider(primaryWidth: primaryWidth, totalWidth: width, resize: resize)
                    .gesture(
                        DragGesture(minimumDistance: 2, coordinateSpace: .global)
                            .updating($dividerTranslation) { drag, translation, _ in
                                translation = drag.translation.width
                            }
                            .onEnded { drag in
                                resize(restingWidth + drag.translation.width)
                            }
                    )
                    .offset(x: primaryWidth - TradeAggregationDuoLayout.dividerHitWidth / 2)
            }
        }
        .background(Color("color-base1").ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("trade.duo.unfolded")
    }

    private func columnDivider(
        primaryWidth: CGFloat,
        totalWidth: CGFloat,
        resize: @escaping (CGFloat) -> Void
    ) -> some View {
        ZStack {
            Rectangle()
                .fill(Color("color-separator1"))
                .frame(width: 0.5)
            Capsule()
                .fill(Color("color-separator2"))
                .frame(width: 4, height: 32)
        }
        .frame(width: TradeAggregationDuoLayout.dividerHitWidth)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(language.text(.assetColumnWidth))
        .accessibilityValue(Double(primaryWidth / max(totalWidth, 1)).formatted(.percent.precision(.fractionLength(0))))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: resize(primaryWidth + 24)
            case .decrement: resize(primaryWidth - 24)
            @unknown default: break
            }
        }
        .accessibilityIdentifier("trade.duo.columnDivider")
    }

    private var unfoldedPrimaryColumn: some View {
        VStack(alignment: .leading, spacing: 0) {
            titleBar { pageTitle }

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    totalAsset

                    Color.clear.frame(height: TradeAggregationDuoLayout.sectionSpacing)

                    TradeAggregationMMFCard()

                    Color.clear.frame(height: TradeAggregationDuoLayout.sectionSpacing)

                    cardStack
                        .padding(.horizontal, TradeAggregationDuoLayout.horizontalPadding)
                        .padding(.top, TradeAggregationDuoLayout.sectionSpacing)

                    Color.clear.frame(height: 20)
                }
            }

            // The quick menu is pinned to the bottom and follows the selected card.
            quickMenu(for: selectedCategory)
                .frame(height: TradeAggregationDuoLayout.quickMenuHeight)
                .background(Color("color-base1"))
                .accessibilityIdentifier("trade.quickMenu.pinned")
        }
    }

    @ViewBuilder
    private var cardStack: some View {
        if #available(iOS 27, *) {
            VStack(spacing: TradeAggregationDuoLayout.cardSpacing) {
                assetCards.reorderable()
            }
            .reorderContainer(for: AssetCategory.self, move: reorderCards)
        } else {
            VStack(spacing: TradeAggregationDuoLayout.cardSpacing) {
                assetCards
            }
        }
    }

    private var assetCards: some DynamicViewContent {
        ForEach(cardOrder) { category in
            selectableCard(for: category)
        }
    }

    private var cardOrder: [AssetCategory] {
        let savedOrder = persistedCardOrder.split(separator: ",").compactMap {
            AssetCategory(rawValue: String($0))
        }
        var seen = Set<AssetCategory>()
        return (savedOrder + AssetCategory.allCases).filter { seen.insert($0).inserted }
    }

    @available(iOS 27, *)
    private func reorderCards(_ difference: ReorderDifference<AssetCategory.ID, ReorderableSingleCollectionIdentifier>) {
        let currentOrder = cardOrder
        let moving = difference.sources
        var reordered = currentOrder.filter { !moving.contains($0) }

        switch difference.destination.position {
        case .before(let category):
            guard let destination = reordered.firstIndex(of: category) else { return }
            reordered.insert(contentsOf: moving, at: destination)
        case .end:
            reordered.append(contentsOf: moving)
        }

        guard reordered != currentOrder else { return }
        persistedCardOrder = reordered.map(\.rawValue).joined(separator: ",")
    }

    private func selectableCard(for category: AssetCategory) -> some View {
        let isSelected = selectedCategory == category
        let shape = RoundedRectangle(cornerRadius: SubAssetCardStyle.cornerRadius, style: .continuous)
        let strokeWidth = TradeAggregationDuoLayout.cardSelectionStrokeWidth

        return Button {
            select(category)
        } label: {
            subAssetCard(for: category)
                .overlay {
                    if isSelected {
                        ZStack {
                            shape.strokeBorder(Color("color-base1"), lineWidth: strokeWidth)

                            RoundedRectangle(
                                cornerRadius: SubAssetCardStyle.cornerRadius + strokeWidth,
                                style: .continuous
                            )
                            .strokeBorder(Color("color-baser"), lineWidth: strokeWidth)
                            .padding(-strokeWidth)
                        }
                        .allowsHitTesting(false)
                    }
                }
                .contentShape([.interaction, .dragPreview], shape)
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("trade.duo.card.\(category.rawValue)")
    }

    private func unfoldedSecondaryColumn(width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            titleBar { holdingsBarTitle }

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    holdingList(for: selectedCategory, width: width)

                    Color.clear.frame(height: 20)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("trade.duo.holdings")
    }

    // MARK: - Shared pieces

    /// The fixed top bar the design places above each column's content.
    ///
    /// Its 84 pt height comes from the status-bar inset the inner display keeps
    /// in portrait and landscape. The title row sits 24 pt from the top and
    /// 20 pt from the leading edge.
    private func titleBar<Content: View>(
        @ViewBuilder title: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear.frame(height: TradeAggregationDuoLayout.titleBarTopInset)

            title()
                .frame(
                    maxWidth: .infinity,
                    minHeight: TradeAggregationDuoLayout.titleBarRowHeight,
                    maxHeight: TradeAggregationDuoLayout.titleBarRowHeight,
                    alignment: .leading
                )
                .padding(.leading, TradeAggregationDuoLayout.titleBarLeadingInset)
        }
        .frame(height: TradeAggregationDuoLayout.titleBarHeight)
    }

    /// The page title: Plus Jakarta Sans Bold 30 pt on a 40 pt line.
    private var pageTitle: some View {
        Text(language.text(.trade))
            .font(.custom("PlusJakartaSans-Bold", size: 30, relativeTo: .largeTitle))
            .foregroundColor(Color("color-text1"))
            .frame(height: 40, alignment: .leading)
            .accessibilityIdentifier("trade.duo.title")
    }

    /// The holdings column's top-bar title: Plus Jakarta Sans Bold 18 pt on a
    /// 28 pt line.
    private var holdingsBarTitle: some View {
        Text(language.text(.positionDetails))
            .font(.custom("PlusJakartaSans-Bold", size: 18, relativeTo: .headline))
            .foregroundColor(Color("color-text1"))
            .frame(height: 28, alignment: .leading)
            .accessibilityIdentifier("trade.positionDetails")
    }

    private var totalAsset: some View {
        TotalAsset(
            currency: "USD",
            totalAmount: viewModel.snapshot.totalAmount,
            totalProfitLoss: viewModel.snapshot.totalProfitLoss,
            isDataAvailable: true,
            isNumberHidden: $isNumberHidden
        )
    }

    private var holdingsTitle: some View {
        Text(language.text(.positionDetails))
            .font(.custom("PlusJakartaSans-SemiBold", size: 18, relativeTo: .headline))
            .foregroundColor(Color("color-text1"))
            .frame(maxWidth: .infinity, minHeight: 28, maxHeight: 28, alignment: .leading)
            .padding(.leading, TradeAggregationDuoLayout.horizontalPadding)
            .accessibilityIdentifier("trade.positionDetails")
    }

    @ViewBuilder
    private func subAssetCard(for category: AssetCategory) -> some View {
        switch category {
        case .stocks:
            StockSubAssetCard(model: viewModel.snapshot.stockCard, isNumberHidden: isNumberHidden)
        case .funds:
            FundSubAssetCard(model: viewModel.snapshot.fundCard, isNumberHidden: isNumberHidden)
        case .virtualAssets:
            VirtualAssetsSubAssetCard(
                model: viewModel.snapshot.virtualAssetCard,
                isNumberHidden: isNumberHidden
            )
        }
    }

    /// The quick menu for the selected card, sized to the design's pinned bar.
    @ViewBuilder
    private func quickMenu(for category: AssetCategory) -> some View {
        let itemHeight = TradeAggregationDuoLayout.quickMenuHeight
            - TradeAggregationDuoLayout.quickMenuVerticalPadding * 2

        switch category {
        case .stocks:
            StockAssetQuickMenu(
                itemHeight: itemHeight,
                onTrade: onTrade,
                onTodayOrders: onTodayOrders
            )
        case .funds:
            FundAssetQuickMenu(itemHeight: itemHeight)
        case .virtualAssets:
            VirtualAssetsQuickMenu(
                itemHeight: itemHeight,
                onTodayOrders: onTodayOrders
            )
        }
    }

    @ViewBuilder
    private func holdingList(for category: AssetCategory, width: CGFloat) -> some View {
        switch category {
        case .stocks:
            let sections = viewModel.snapshot.stockSections
            // The positions design opens the second row's quick actions.
            // Use the current demo holding so all three actions target its symbol.
            let openHolding = isOrderPositionsPane ? sections.first?.holdings.dropFirst().first : nil
            StockHoldingListGroup(
                viewportWidth: width,
                sections: sections,
                isNumberHidden: isNumberHidden,
                initiallyExpandedHoldingID: openHolding?.id,
                onQuote: onStockQuote,
                onOrder: onStockOrder,
                onDetails: onStockDetails
            )
            // In the wider portrait pane, extra space belongs to the name
            // column. Narrow panes retain the table's initial scroll position.
            .defaultScrollAnchor(isOrderPositionsPane ? .topTrailing : nil, for: .alignment)
        case .funds:
            FundHoldingListGroup(
                viewportWidth: width,
                sections: viewModel.snapshot.fundSections,
                isNumberHidden: isNumberHidden
            )
        case .virtualAssets:
            VirtualAssetHoldingListGroup(
                viewportWidth: width,
                sections: viewModel.snapshot.virtualAssetSections,
                isNumberHidden: isNumberHidden
            )
        }
    }

    private func select(_ category: AssetCategory) {
        guard selectedCategory != category else { return }
        selectedCategory = category
        // The selected card is remembered across launches.
        persistedSelectedCard = category.rawValue
        HapticManager.instance.impactHaptic(type: .light)
    }
}
