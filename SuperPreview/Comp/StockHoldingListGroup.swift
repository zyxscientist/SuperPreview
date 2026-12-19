//
//  StockHoldingListGroup.swift
//  SuperPreview
//
//  组件名称：股票持仓分组列表
//  简介：按市场分组展示股票持仓及其市值、成本和盈亏信息。
//  用于：交易聚合 Demo 的股票资产明细区域。
//

import SwiftUI

enum StockHoldingMarket: String, CaseIterable, Identifiable {
    case hongKong
    case chinaA
    case unitedStates

    var id: Self { self }

    func title(language: DemoLanguage) -> String {
        switch self {
        case .hongKong:
            return language.text(.hkStockGroup)
        case .chinaA:
            return language.text(.chinaStockGroup)
        case .unitedStates:
            return language.text(.usStockGroup)
        }
    }

    var flagImageName: String {
        switch self {
        case .hongKong:
            return "subasset_flag_hkd"
        case .chinaA:
            return "subasset_flag_cny"
        case .unitedStates:
            return "subasset_flag_usd"
        }
    }
}

enum StockHoldingValueTone {
    case gain
    case loss
    case neutral

    func color(reversed: Bool) -> Color {
        switch self {
        case .gain:
            return MarketColor.resolve("color-utility2-red", reversed: reversed)
        case .loss:
            return MarketColor.resolve("color-green", reversed: reversed)
        case .neutral:
            return Color("color-text1")
        }
    }
}

struct StockHoldingItem: Identifiable {
    let id: String
    let name: String
    let symbol: String
    let marketValue: String
    let quantity: String
    let currentPrice: String
    let costPrice: String
    let todayProfitLoss: String
    let holdingProfitLoss: String
    let holdingProfitLossRate: String
    let holdingRatio: String
    let todayTone: StockHoldingValueTone
    let holdingTone: StockHoldingValueTone
    var dailyChangePercent: String? = nil
}

struct StockHoldingMarketSection: Identifiable {
    let market: StockHoldingMarket
    let holdings: [StockHoldingItem]

    var id: StockHoldingMarket { market }
}

extension Array where Element == StockHoldingMarketSection {
    static var preview: [StockHoldingMarketSection] {
        [
        StockHoldingMarketSection(
            market: .hongKong,
            holdings: [
                StockHoldingItem(
                    id: "hk-tencent",
                    name: "腾讯控股",
                    symbol: "00700",
                    marketValue: "420,010.12",
                    quantity: "2,000",
                    currentPrice: "473.120",
                    costPrice: "367.121",
                    todayProfitLoss: "2,473.120",
                    holdingProfitLoss: "2,473.120",
                    holdingProfitLossRate: "+8.12%",
                    holdingRatio: "100.00%",
                    todayTone: .gain,
                    holdingTone: .gain
                ),
                StockHoldingItem(
                    id: "hk-hstech",
                    name: "南方恒生科技",
                    symbol: "03033",
                    marketValue: "420,010.12",
                    quantity: "2,000",
                    currentPrice: "473.120",
                    costPrice: "367.121",
                    todayProfitLoss: "2,473.120",
                    holdingProfitLoss: "2,473.120",
                    holdingProfitLossRate: "+8.12%",
                    holdingRatio: "100.00%",
                    todayTone: .gain,
                    holdingTone: .gain
                ),
                StockHoldingItem(
                    id: "hk-zhipu",
                    name: "智谱",
                    symbol: "00700",
                    marketValue: "500.00",
                    quantity: "2,000",
                    currentPrice: "398.200",
                    costPrice: "385.600",
                    todayProfitLoss: "96,400.00",
                    holdingProfitLoss: "96,400.00",
                    holdingProfitLossRate: "+3.27%",
                    holdingRatio: "100.00%",
                    todayTone: .loss,
                    holdingTone: .loss
                )
            ]
        ),
        StockHoldingMarketSection(
            market: .chinaA,
            holdings: [
                StockHoldingItem(
                    id: "cn-tcl",
                    name: "TCL 科技",
                    symbol: "000100",
                    marketValue: "420,010.12",
                    quantity: "2,000",
                    currentPrice: "473.120",
                    costPrice: "367.121",
                    todayProfitLoss: "2,473.120",
                    holdingProfitLoss: "2,473.120",
                    holdingProfitLossRate: "+8.12%",
                    holdingRatio: "100.00%",
                    todayTone: .gain,
                    holdingTone: .gain
                ),
                StockHoldingItem(
                    id: "cn-powerchina",
                    name: "中国电建",
                    symbol: "601669",
                    marketValue: "50,300.50",
                    quantity: "3,500",
                    currentPrice: "85.600",
                    costPrice: "72.450",
                    todayProfitLoss: "1,285.600",
                    holdingProfitLoss: "1,285.600",
                    holdingProfitLossRate: "-5.23%",
                    holdingRatio: "100.00%",
                    todayTone: .loss,
                    holdingTone: .loss
                ),
                StockHoldingItem(
                    id: "cn-moutai",
                    name: "贵州茅台",
                    symbol: "600519",
                    marketValue: "89,650.00",
                    quantity: "1,200",
                    currentPrice: "158.540",
                    costPrice: "152.320",
                    todayProfitLoss: "762.080",
                    holdingProfitLoss: "808.000",
                    holdingProfitLossRate: "+3.76%",
                    holdingRatio: "100.00%",
                    todayTone: .loss,
                    holdingTone: .loss
                )
            ]
        ),
        StockHoldingMarketSection(
            market: .unitedStates,
            holdings: [
                StockHoldingItem(
                    id: "us-apple",
                    name: "苹果",
                    symbol: "AAPL",
                    marketValue: "52,800",
                    quantity: "1,600",
                    currentPrice: "220.50",
                    costPrice: "185.32",
                    todayProfitLoss: "5,624",
                    holdingProfitLoss: "56,288",
                    holdingProfitLossRate: "+18.97%",
                    holdingRatio: "45.20%",
                    todayTone: .gain,
                    holdingTone: .gain
                ),
                StockHoldingItem(
                    id: "us-nvidia",
                    name: "英伟达",
                    symbol: "NVDA",
                    marketValue: "268,500",
                    quantity: "2,000",
                    currentPrice: "134.25",
                    costPrice: "112.68",
                    todayProfitLoss: "3,760",
                    holdingProfitLoss: "43,140",
                    holdingProfitLossRate: "+19.13%",
                    holdingRatio: "34.40%",
                    todayTone: .loss,
                    holdingTone: .loss
                ),
                StockHoldingItem(
                    id: "us-tesla",
                    name: "特斯拉",
                    symbol: "TSLA",
                    marketValue: "159,120",
                    quantity: "480",
                    currentPrice: "331.50",
                    costPrice: "289.75",
                    todayProfitLoss: "-4,320",
                    holdingProfitLoss: "20,040",
                    holdingProfitLossRate: "+14.40%",
                    holdingRatio: "20.40%",
                    todayTone: .loss,
                    holdingTone: .loss
                )
            ]
        )
        ]
    }
}

struct StockHoldingListGroup: View {
    let viewportWidth: CGFloat
    let sections: [StockHoldingMarketSection]
    let isNumberHidden: Bool
    let showsMarketHeaders: Bool
    let sortsHoldingsByMarketValueDescending: Bool
    let onQuote: (StockHoldingItem) -> Void
    let onOrder: (StockHoldingItem) -> Void
    let onDetails: (StockHoldingItem) -> Void

    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @State private var collapsedMarkets: Set<StockHoldingMarket>
    @State private var expandedHoldingID: StockHoldingItem.ID?

    init(
        viewportWidth: CGFloat,
        sections: [StockHoldingMarketSection] = .preview,
        isNumberHidden: Bool = false,
        showsMarketHeaders: Bool = true,
        sortsHoldingsByMarketValueDescending: Bool = false,
        initiallyCollapsedMarkets: Set<StockHoldingMarket> = [],
        initiallyExpandedHoldingID: StockHoldingItem.ID? = nil,
        onQuote: @escaping (StockHoldingItem) -> Void = { _ in },
        onOrder: @escaping (StockHoldingItem) -> Void = { _ in },
        onDetails: @escaping (StockHoldingItem) -> Void = { _ in }
    ) {
        self.viewportWidth = viewportWidth
        self.sections = sections
        self.isNumberHidden = isNumberHidden
        self.showsMarketHeaders = showsMarketHeaders
        self.sortsHoldingsByMarketValueDescending = sortsHoldingsByMarketValueDescending
        self.onQuote = onQuote
        self.onOrder = onOrder
        self.onDetails = onDetails
        _collapsedMarkets = State(
            initialValue: TradeAggregationExpansionState.restoredCollapsed(
                for: TradeAggregationExpansionStorageKey.stockHoldingGroups,
                fallback: initiallyCollapsedMarkets
            )
        )
        _expandedHoldingID = State(initialValue: initiallyExpandedHoldingID)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            ScrollView(.horizontal, showsIndicators: false) {
                scrollableContent
            }
            .frame(width: viewportWidth, height: contentHeight)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)

            // Keep the fixed name/action column above the horizontally
            // scrollable metrics layer. The explicit z-index is important on
            // iOS 26, where the embedded ScrollView can otherwise remain the
            // hit-test owner even when the action bar is visibly expanded.
            fixedContent
                .zIndex(1)
        }
        .frame(
            width: viewportWidth,
            height: contentHeight,
            alignment: .topLeading
        )
        .background(Color("color-base1"))
        .clipped()
        .environment(\.tradeAggregationViewportWidth, viewportWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("trade.holdingsViewport")
    }

    private var scrollableContent: some View {
        VStack(alignment: .leading, spacing: StockHoldingLayout.sectionSpacing) {
            ForEach(displayedSections) { section in
                VStack(
                    alignment: .leading,
                    spacing: showsMarketHeaders ? StockHoldingLayout.sectionSpacing : 0
                ) {
                    Color.clear
                        .frame(
                            width: StockHoldingLayout.contentWidth,
                            height: showsMarketHeaders
                                ? StockHoldingLayout.marketHeaderHeight
                                : 0
                        )

                    if isMarketExpanded(section.market) {
                        StockHoldingScrollableMarketTable(
                            holdings: section.holdings,
                            isNumberHidden: isNumberHidden,
                            expandedHoldingID: expandedHoldingID,
                            onHoldingTap: toggleHolding
                        )
                    }

                    Color.clear
                        .frame(
                            width: StockHoldingLayout.contentWidth,
                            height: StockHoldingLayout.separatorAreaHeight
                        )
                }
            }
        }
        .frame(width: StockHoldingLayout.contentWidth, alignment: .topLeading)
    }

    private var fixedContent: some View {
        VStack(alignment: .leading, spacing: StockHoldingLayout.sectionSpacing) {
            ForEach(displayedSections) { section in
                StockHoldingFixedMarketSection(
                    section: section,
                    isMarketExpanded: isMarketExpanded(section.market),
                    showsMarketHeader: showsMarketHeaders,
                    isNumberHidden: isNumberHidden,
                    expandedHoldingID: expandedHoldingID,
                    toggleMarket: { toggleMarket(section.market) },
                    onQuote: onQuote,
                    onOrder: onOrder,
                    onDetails: onDetails
                )
            }
        }
        .frame(width: viewportWidth, alignment: .topLeading)
    }

    private var contentHeight: CGFloat {
        var height = CGFloat(max(displayedSections.count - 1, 0))
            * StockHoldingLayout.sectionSpacing

        for section in displayedSections {
            height += showsMarketHeaders
                ? StockHoldingLayout.collapsedSectionHeight
                : StockHoldingLayout.separatorAreaHeight

            if isMarketExpanded(section.market) {
                if showsMarketHeaders {
                    height += StockHoldingLayout.sectionSpacing
                }
                height += tableHeight(for: section)
            }
        }

        return height
    }

    private func tableHeight(for section: StockHoldingMarketSection) -> CGFloat {
        StockHoldingLayout.headerHeight
            + section.holdings.reduce(CGFloat.zero) {
                $0 + rowHeight(for: $1)
            }
    }

    private func rowHeight(for holding: StockHoldingItem) -> CGFloat {
        expandedHoldingID == holding.id
            ? StockHoldingLayout.expandedRowHeight
            : StockHoldingLayout.rowHeight
    }

    private func isMarketExpanded(_ market: StockHoldingMarket) -> Bool {
        !showsMarketHeaders || !collapsedMarkets.contains(market)
    }

    private var displayedSections: [StockHoldingMarketSection] {
        guard !sections.isEmpty else { return [] }

        let sections = sortsHoldingsByMarketValueDescending
            ? sections.map { section in
                StockHoldingMarketSection(
                    market: section.market,
                    holdings: sortedHoldings(section.holdings)
                )
            }
            : sections

        guard !showsMarketHeaders else { return sections }

        return [
            StockHoldingMarketSection(
                market: sections[0].market,
                holdings: sortedHoldings(sections.flatMap(\.holdings))
            )
        ]
    }

    private func sortedHoldings(
        _ holdings: [StockHoldingItem]
    ) -> [StockHoldingItem] {
        holdings.enumerated()
            .sorted { lhs, rhs in
                let leftValue = marketValue(of: lhs.element)
                let rightValue = marketValue(of: rhs.element)

                if leftValue == rightValue {
                    return lhs.offset < rhs.offset
                }

                return leftValue > rightValue
            }
            .map(\.element)
    }

    private func marketValue(of holding: StockHoldingItem) -> Decimal {
        Decimal(
            string: holding.marketValue.replacingOccurrences(of: ",", with: ""),
            locale: Locale(identifier: "en_US_POSIX")
        ) ?? 0
    }

    private func toggleMarket(_ market: StockHoldingMarket) {
        if collapsedMarkets.contains(market) {
            collapsedMarkets.remove(market)
        } else {
            collapsedMarkets.insert(market)

            if let section = sections.first(where: { $0.market == market }),
               section.holdings.contains(where: { $0.id == expandedHoldingID }) {
                expandedHoldingID = nil
            }
        }

        TradeAggregationExpansionState.saveCollapsed(
            collapsedMarkets,
            for: TradeAggregationExpansionStorageKey.stockHoldingGroups
        )
    }

    private func toggleHolding(_ holding: StockHoldingItem) {
        withAnimation(
            SubAssetCardMotion.expansion(
                reduceMotion: accessibilityReduceMotion
            )
        ) {
            expandedHoldingID = expandedHoldingID == holding.id ? nil : holding.id
        }
    }
}

private enum StockHoldingLayout {
    static let contentWidth: CGFloat = 622
    static let sectionSpacing: CGFloat = 10
    static let marketHeaderHeight: CGFloat = 20
    static let separatorAreaHeight: CGFloat = 1
    static let collapsedSectionHeight: CGFloat = marketHeaderHeight
        + sectionSpacing
        + separatorAreaHeight
    static let nameWidth: CGFloat = 126
    static let metricsLeadingInset: CGFloat = 134
    static let metricWidth: CGFloat = 88
    static let metricSpacing: CGFloat = 8
    static let trailingInset: CGFloat = 16
    static let headerHeight: CGFloat = 32
    static let rowHeight: CGFloat = 62
    static let actionHeight: CGFloat = 64
    static let actionAreaHeight: CGFloat = actionHeight + 16
    static let expandedRowHeight: CGFloat = rowHeight + actionAreaHeight
}

private struct StockHoldingMarketHeader: View {
    @Environment(\.tradeAggregationViewportWidth) private var viewportWidth
    @Environment(\.demoLanguage) private var language

    let market: StockHoldingMarket
    let isExpanded: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(market.flagImageName)
                    .resizable()
                    .frame(width: 16, height: 16)
                    .accessibilityHidden(true)

                Text(market.title(language: language))
                    .font(.custom("PlusJakartaSans-Medium", size: 16, relativeTo: .body))
                    .foregroundColor(Color("color-text1"))
                    .frame(height: 20)

                Spacer(minLength: 0)

                Image("holding_market_chevron")
                    .resizable()
                    .frame(width: 16, height: 16)
                    .rotationEffect(.degrees(isExpanded ? 0 : 180))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .frame(
                width: viewportWidth,
                height: StockHoldingLayout.marketHeaderHeight
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel(market.title(language: language))
        .accessibilityValue(language.text(isExpanded ? .expanded : .collapsed))
        .accessibilityHint(language.text(isExpanded ? .collapsePositions : .expandPositions))
        .accessibilityIdentifier("trade.market.\(market.rawValue)")
    }
}

private struct StockHoldingScrollableMarketTable: View {
    let holdings: [StockHoldingItem]
    let isNumberHidden: Bool
    let expandedHoldingID: StockHoldingItem.ID?
    let onHoldingTap: (StockHoldingItem) -> Void
    @Environment(\.demoLanguage) private var language

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StockHoldingScrollableHeader()

            ForEach(holdings) { holding in
                VStack(alignment: .leading, spacing: 0) {
                    Button {
                        onHoldingTap(holding)
                    } label: {
                        StockHoldingMetricsRow(
                            holding: holding,
                            isNumberHidden: isNumberHidden
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PlainButtonStyle())
                    .accessibilityLabel(
                        language.actionAccessibilityLabel(
                            name: language.securityName(id: holding.id, fallback: holding.name),
                            action: holding.symbol
                        )
                    )
                    .accessibilityValue(language.text(isNumberHidden ? .valuesHidden : .positionDataShown))
                    .accessibilityHint(
                        language.text(expandedHoldingID == holding.id ? .collapseQuickActions : .expandQuickActions)
                    )
                    .accessibilityIdentifier("trade.holding.\(holding.id)")

                    Color.clear
                        .frame(
                            width: StockHoldingLayout.contentWidth,
                            height: expandedHoldingID == holding.id
                                ? StockHoldingLayout.actionAreaHeight
                                : 0
                        )
                        .allowsHitTesting(false)
                }
            }
        }
        .frame(width: StockHoldingLayout.contentWidth, alignment: .topLeading)
        .background(Color("color-base1"))
    }
}

private struct StockHoldingFixedMarketSection: View {
    let section: StockHoldingMarketSection
    let isMarketExpanded: Bool
    let showsMarketHeader: Bool
    let isNumberHidden: Bool
    let expandedHoldingID: StockHoldingItem.ID?
    let toggleMarket: () -> Void
    let onQuote: (StockHoldingItem) -> Void
    let onOrder: (StockHoldingItem) -> Void
    let onDetails: (StockHoldingItem) -> Void

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: showsMarketHeader ? StockHoldingLayout.sectionSpacing : 0
        ) {
            if showsMarketHeader {
                StockHoldingMarketHeader(
                    market: section.market,
                    isExpanded: isMarketExpanded,
                    action: toggleMarket
                )
            }

            if isMarketExpanded {
                StockHoldingFixedMarketTable(
                    holdings: section.holdings,
                    isNumberHidden: isNumberHidden,
                    expandedHoldingID: expandedHoldingID,
                    onQuote: onQuote,
                    onOrder: onOrder,
                    onDetails: onDetails
                )
            }

            StockHoldingSeparator()
                .allowsHitTesting(false)
        }
    }
}

private struct StockHoldingFixedMarketTable: View {
    @Environment(\.tradeAggregationViewportWidth) private var viewportWidth

    let holdings: [StockHoldingItem]
    let isNumberHidden: Bool
    let expandedHoldingID: StockHoldingItem.ID?
    let onQuote: (StockHoldingItem) -> Void
    let onOrder: (StockHoldingItem) -> Void
    let onDetails: (StockHoldingItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StockHoldingNameHeader()
                .allowsHitTesting(false)

            ForEach(holdings) { holding in
                VStack(alignment: .leading, spacing: 0) {
                    StockHoldingNameCell(
                        holding: holding,
                        isNumberHidden: isNumberHidden
                    )
                    .allowsHitTesting(false)

                    StockHoldingActionBar(
                        holding: holding,
                        onQuote: onQuote,
                        onOrder: onOrder,
                        onDetails: onDetails
                    )
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                    .frame(
                        width: viewportWidth,
                        height: StockHoldingLayout.actionAreaHeight,
                        alignment: .topLeading
                    )
                    .subAssetExpansion(
                        isExpanded: expandedHoldingID == holding.id,
                        blurRadius: expandedHoldingID == holding.id ? 0 : 5
                    )
                    // The action bar lives above an embedded horizontal
                    // ScrollView. Keep its expanded hit region explicit so
                    // SwiftUI does not route taps to the scroll layer on
                    // iOS 26 even though the buttons are visibly on top.
                    .contentShape(Rectangle())
                    .allowsHitTesting(expandedHoldingID == holding.id)
                    .zIndex(expandedHoldingID == holding.id ? 2 : 0)
                }
                .frame(width: viewportWidth, alignment: .topLeading)
            }
        }
        .frame(width: viewportWidth, alignment: .topLeading)
    }
}

private struct StockHoldingScrollableHeader: View {
    @Environment(\.demoLanguage) private var language
    private let columns: [(key: DemoCopyKey, imageName: String)] = [
        (.marketValueQuantityHeader, "holding_sort_descending"),
        (.lastCostHeader, "holding_sort_default"),
        (.dayProfitLossHeader, "holding_sort_default"),
        (.positionProfitLossHeader, "holding_sort_default"),
        (.portfolioWeightHeader, "holding_sort_default")
    ]

    var body: some View {
        HStack(spacing: StockHoldingLayout.metricSpacing) {
            ForEach(Array(columns.enumerated()), id: \.offset) { _, column in
                HStack(spacing: 2) {
                    Text(language.text(column.key))
                        .font(.custom("PlusJakartaSans-Regular", size: 12, relativeTo: .caption))
                        .foregroundColor(Color("color-text-60"))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .allowsTightening(true)
                        .accessibilityLabel(language.accessibilityText(column.key))
                        .accessibilityIdentifier("trade.header.\(String(describing: column.key))")

                    Image(column.imageName)
                        .resizable()
                        .frame(width: 8, height: 16)
                        .accessibilityHidden(true)
                }
                .frame(width: StockHoldingLayout.metricWidth, height: 16, alignment: .trailing)
            }
        }
        .padding(.leading, StockHoldingLayout.metricsLeadingInset)
        .padding(.trailing, StockHoldingLayout.trailingInset)
        .padding(.top, 8)
        .frame(
            width: StockHoldingLayout.contentWidth,
            height: StockHoldingLayout.headerHeight,
            alignment: .top
        )
        .background(Color("color-base1"))
    }
}

private struct StockHoldingNameHeader: View {
    @Environment(\.demoLanguage) private var language

    var body: some View {
        Text(language.text(.name))
            .font(.custom("PlusJakartaSans-Regular", size: 12, relativeTo: .caption))
            .foregroundColor(Color("color-text-60"))
            .frame(width: 110, height: 16, alignment: .leading)
            .padding(.leading, 16)
            .padding(.top, 8)
            .frame(
                width: StockHoldingLayout.nameWidth,
                height: StockHoldingLayout.headerHeight,
                alignment: .topLeading
            )
            .background(Color("color-base1"))
    }
}

private struct StockHoldingNameCell: View {
    let holding: StockHoldingItem
    let isNumberHidden: Bool
    @Environment(\.demoLanguage) private var language

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(display(language.securityName(id: holding.id, fallback: holding.name)))
                .font(.custom("PlusJakartaSans-Regular", size: 16, relativeTo: .body))
                .foregroundColor(Color("color-text1"))
                .frame(width: 110, height: 24, alignment: .leading)

            Text(display(holding.symbol))
                .font(.custom("PlusJakartaSans-Regular", size: 14, relativeTo: .subheadline))
                .monospacedDigit()
                .foregroundColor(Color(isNumberHidden ? "color-text1" : "color-text-60"))
                .frame(width: 110, height: 20, alignment: .leading)
        }
        .padding(.leading, 16)
        .frame(
            width: StockHoldingLayout.nameWidth,
            height: StockHoldingLayout.rowHeight,
            alignment: .leading
        )
        .background(Color("color-base1"))
    }

    private func display(_ value: String) -> String {
        isNumberHidden ? "***" : value
    }
}

private struct StockHoldingMetricsRow: View {
    @Environment(\.marketColorReversed) private var marketColorReversed
    let holding: StockHoldingItem
    let isNumberHidden: Bool

    var body: some View {
        HStack(spacing: StockHoldingLayout.metricSpacing) {
            valuePair(
                primary: holding.marketValue,
                secondary: holding.quantity,
                primaryColor: Color("color-text1"),
                secondaryColor: Color("color-text-60")
            )

            valuePair(
                primary: holding.currentPrice,
                secondary: holding.costPrice,
                primaryColor: Color("color-text1"),
                secondaryColor: Color("color-text-60")
            )

            valuePair(
                primary: holding.todayProfitLoss,
                secondary: nil,
                primaryColor: holding.todayTone.color(reversed: marketColorReversed),
                secondaryColor: holding.todayTone.color(reversed: marketColorReversed)
            )

            valuePair(
                primary: holding.holdingProfitLoss,
                secondary: holding.holdingProfitLossRate,
                primaryColor: holding.holdingTone.color(reversed: marketColorReversed),
                secondaryColor: holding.holdingTone.color(reversed: marketColorReversed)
            )

            valuePair(
                primary: holding.holdingRatio,
                secondary: nil,
                primaryColor: Color("color-text1"),
                secondaryColor: Color("color-text1")
            )
        }
        .padding(.leading, StockHoldingLayout.metricsLeadingInset)
        .padding(.trailing, StockHoldingLayout.trailingInset)
        .padding(.top, 8)
        .frame(
            width: StockHoldingLayout.contentWidth,
            height: StockHoldingLayout.rowHeight,
            alignment: .top
        )
        .background(Color("color-base1"))
    }

    private func valuePair(
        primary: String,
        secondary: String?,
        primaryColor: Color,
        secondaryColor: Color
    ) -> some View {
        StockHoldingValuePairCell(
            primary: isNumberHidden ? "***" : primary,
            secondary: secondary.map { isNumberHidden ? "***" : $0 },
            primaryColor: isNumberHidden ? Color("color-text1") : primaryColor,
            secondaryColor: isNumberHidden ? Color("color-text1") : secondaryColor
        )
    }
}

private struct StockHoldingValuePairCell: View {
    let primary: String
    let secondary: String?
    let primaryColor: Color
    let secondaryColor: Color

    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(primary)
                .font(.custom("PlusJakartaSans-Regular", size: 16, relativeTo: .body))
                .monospacedDigit()
                .foregroundColor(primaryColor)
                .frame(width: StockHoldingLayout.metricWidth, height: 24, alignment: .trailing)
                .lineLimit(1)

            if let secondary {
                Text(secondary)
                    .font(.custom("PlusJakartaSans-Regular", size: 14, relativeTo: .subheadline))
                    .monospacedDigit()
                    .foregroundColor(secondaryColor)
                    .frame(width: StockHoldingLayout.metricWidth, height: 20, alignment: .trailing)
                    .lineLimit(1)
            }
        }
        .frame(width: StockHoldingLayout.metricWidth, height: 46, alignment: .topTrailing)
    }
}

private struct StockHoldingActionBar: View {
    @Environment(\.tradeAggregationViewportWidth) private var viewportWidth
    @Environment(\.demoLanguage) private var language

    let holding: StockHoldingItem
    let onQuote: (StockHoldingItem) -> Void
    let onOrder: (StockHoldingItem) -> Void
    let onDetails: (StockHoldingItem) -> Void

    var body: some View {
        HStack(spacing: 2) {
            actionButton(language.text(.quote), id: "quote", position: .leading) {
                onQuote(holding)
            }

            actionButton(language.text(.order), id: "order", position: .middle) {
                onOrder(holding)
            }

            actionButton(language.text(.details), id: "details", position: .trailing) {
                onDetails(holding)
            }
        }
        .frame(width: max(viewportWidth - 32, 0), height: StockHoldingLayout.actionHeight)
    }

    private func actionButton(
        _ title: String,
        id: String,
        position: StockHoldingActionPosition,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.custom("PlusJakartaSans-Medium", size: 16, relativeTo: .body))
                .foregroundColor(Color("color-text1"))
                .frame(maxWidth: .infinity, minHeight: StockHoldingLayout.actionHeight, maxHeight: StockHoldingLayout.actionHeight)
                .background(Color("color-grayscale2"))
                .clipShape(
                    UnevenRoundedRectangle(
                        cornerRadii: position.cornerRadii,
                        style: .continuous
                    )
                )
        }
        .buttonStyle(WatchlistRedesignActionPressStyle())
        .accessibilityLabel(
            language.actionAccessibilityLabel(
                name: language.securityName(id: holding.id, fallback: holding.name),
                action: title
            )
        )
        .accessibilityIdentifier("trade.holding.\(holding.id).\(id)")
    }
}

private enum StockHoldingActionPosition {
    case leading
    case middle
    case trailing

    var cornerRadii: RectangleCornerRadii {
        switch self {
        case .leading:
            return RectangleCornerRadii(
                topLeading: 12,
                bottomLeading: 12,
                bottomTrailing: 4,
                topTrailing: 4
            )
        case .middle:
            return RectangleCornerRadii(
                topLeading: 4,
                bottomLeading: 4,
                bottomTrailing: 4,
                topTrailing: 4
            )
        case .trailing:
            return RectangleCornerRadii(
                topLeading: 4,
                bottomLeading: 4,
                bottomTrailing: 12,
                topTrailing: 12
            )
        }
    }
}

private struct StockHoldingSeparator: View {
    @Environment(\.tradeAggregationViewportWidth) private var viewportWidth

    var body: some View {
        Rectangle()
            .fill(Color("color-separator1"))
            .frame(width: max(viewportWidth - 32, 0), height: 0.5)
            .frame(
                width: viewportWidth,
                height: StockHoldingLayout.separatorAreaHeight
            )
    }
}

struct StockHoldingListGroup_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            StockHoldingListGroupPreviewContainer {
                StockHoldingListGroup(viewportWidth: 402)
            }
                .previewDisplayName("Default")

            StockHoldingListGroupPreviewContainer {
                StockHoldingListGroup(viewportWidth: 402, isNumberHidden: true)
            }
                .previewDisplayName("Numbers Hidden")

            StockHoldingListGroupPreviewContainer {
                StockHoldingListGroup(
                    viewportWidth: 402,
                    initiallyCollapsedMarkets: Set(StockHoldingMarket.allCases)
                )
            }
            .previewDisplayName("Markets Collapsed")

            StockHoldingListGroupPreviewContainer {
                StockHoldingListGroup(
                    viewportWidth: 402,
                    initiallyCollapsedMarkets: [.chinaA]
                )
            }
            .previewDisplayName("Mixed Market States")
        }
        .previewLayout(.fixed(width: 402, height: 880))
    }
}

private struct StockHoldingListGroupPreviewContainer<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            content
            Spacer(minLength: 0)
        }
        .frame(
            width: 402,
            height: 880,
            alignment: .top
        )
        .background(Color("color-base1"))
    }
}
