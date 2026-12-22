//
//  StockOrderSymbolSelector.swift
//  SuperPreview
//
//  组件名称：订单标的选择器
//  简介：展示当前标的并打开搜索或切换标的的选择入口。
//  用于：股票下单 Demo 的页面顶部和表单区域。
//

import SwiftUI

struct StockOrderSymbolSelector: View {
    @Binding var selection: StockOrderSymbol?
    @Binding var isChartExpanded: Bool
    @Binding var recentSymbols: [StockOrderSymbol]

    let searchableSymbols: [StockOrderSymbol]
    let searchAvailability: StockOrderSearchAvailability
    let onRetrySearch: () -> Void

    @Environment(\.demoLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @State private var isSearchPresented = false
    @State private var query = ""

    init(
        selection: Binding<StockOrderSymbol?>,
        isChartExpanded: Binding<Bool>,
        recentSymbols: Binding<[StockOrderSymbol]>,
        searchableSymbols: [StockOrderSymbol],
        searchAvailability: StockOrderSearchAvailability = .available,
        onRetrySearch: @escaping () -> Void = {}
    ) {
        _selection = selection
        _isChartExpanded = isChartExpanded
        _recentSymbols = recentSymbols
        self.searchableSymbols = searchableSymbols
        self.searchAvailability = searchAvailability
        self.onRetrySearch = onRetrySearch
    }

    var body: some View {
        StockOrderSymbolInput(
            symbol: selection,
            isChartExpanded: $isChartExpanded,
            onSearchRequested: {
                isSearchPresented = true
            },
            onClearSelection: clearSelection
        )
        .sheet(isPresented: $isSearchPresented, onDismiss: {
            query = ""
        }) {
            StockOrderSymbolSearchSheet(
                query: $query,
                recentSymbols: recentSymbols,
                results: filteredSearchResults,
                availability: searchAvailability,
                onSelect: selectSymbol,
                onClearHistory: {
                    recentSymbols.removeAll()
                },
                onRetry: onRetrySearch
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.hidden)
            .presentationCornerRadius(10)
        }
        .accessibilityIdentifier("stockOrder.symbolSelector")
    }

    private var filteredSearchResults: [StockOrderSymbol] {
        let normalizedQuery = query.stockOrderSearchNormalized
        guard !normalizedQuery.isEmpty else { return [] }

        return searchableSymbols.filter { symbol in
            symbol.searchableText(for: language).contains {
                $0.stockOrderSearchNormalized.contains(normalizedQuery)
            }
        }
    }

    private func selectSymbol(_ symbol: StockOrderSymbol) {
        selection = symbol
        recentSymbols.removeAll { $0.id == symbol.id }
        recentSymbols.insert(symbol, at: 0)
        if recentSymbols.count > 7 {
            recentSymbols.removeLast()
        }

        withAnimation(
            StockOrderMotion.expansion(reduceMotion: accessibilityReduceMotion)
        ) {
            isChartExpanded = false
        }
        isSearchPresented = false
    }

    private func clearSelection() {
        guard selection != nil else { return }

        HapticManager.instance.impactHaptic(type: .medium)

        withAnimation(
            StockOrderMotion.expansion(reduceMotion: accessibilityReduceMotion)
        ) {
            selection = nil
            isChartExpanded = false
        }
    }
}

struct StockOrderSymbolInput: View {
    let symbol: StockOrderSymbol?
    @Binding var isChartExpanded: Bool
    let showsQuoteSummary: Bool
    let allowsSymbolChange: Bool
    let onSearchRequested: () -> Void
    let onClearSelection: () -> Void

    @Environment(\.demoLanguage) private var language
    @Environment(\.isDuoStockOrderForm) private var isDuoForm
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    init(
        symbol: StockOrderSymbol?,
        isChartExpanded: Binding<Bool>,
        showsQuoteSummary: Bool = true,
        allowsSymbolChange: Bool = true,
        onSearchRequested: @escaping () -> Void,
        onClearSelection: @escaping () -> Void = {}
    ) {
        self.symbol = symbol
        _isChartExpanded = isChartExpanded
        self.showsQuoteSummary = showsQuoteSummary
        self.allowsSymbolChange = allowsSymbolChange
        self.onSearchRequested = onSearchRequested
        self.onClearSelection = onClearSelection
    }

    var body: some View {
        Group {
            if let symbol, showsQuoteSummary {
                selectedContent(symbol)
            } else if symbol != nil, allowsSymbolChange {
                nameField.highPriorityGesture(clearGesture)
            } else {
                nameField
            }
        }
        .frame(maxWidth: .infinity)
        .background(Color("color-base1"))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockOrder.symbolInput")
    }

    private var nameField: some View {
        HStack(spacing: 0) {
            Text(language.text(.name))
                .modifier(CustomFontModifier(size: 16, font: .regular, lineHeight: 24))
                .foregroundColor(Color("color-text1"))
                .frame(width: 112, height: 44, alignment: .leading)

            if allowsSymbolChange {
                searchButton
            } else {
                Text(symbol?.id ?? "--")
                    .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 24))
                    .foregroundStyle(Color("color-text1"))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("stockOrder.symbolInput.selectedSymbol")
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
    }

    private var searchButton: some View {
        Button(action: onSearchRequested) {
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color("color-grayscale2"))

                Text(symbol?.id ?? language.text(.stockInputPlaceholder))
                    .modifier(CustomFontModifier(
                        size: 16,
                        font: symbol == nil ? .regular : .medium,
                        lineHeight: isDuoForm || symbol != nil ? 24 : 28
                    ))
                    .foregroundColor(symbol == nil ? placeholderColor : Color("color-text1"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.leading, 12)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44)
        .accessibilityLabel(symbol?.id ?? language.text(.stockInputPlaceholder))
        .accessibilityIdentifier(
            symbol == nil ? "stockOrder.symbolInput.emptyField" : "stockOrder.symbolInput.selectedSymbol"
        )
    }

    private var placeholderColor: Color {
        Color(isDuoForm ? "color-text3" : "color-text-60")
    }

    private var clearGesture: some Gesture {
        TapGesture(count: 2).onEnded { onClearSelection() }
    }

    private func selectedContent(_ symbol: StockOrderSymbol) -> some View {
        VStack(spacing: 0) {
            if allowsSymbolChange {
                selectedSummary(symbol).highPriorityGesture(clearGesture)
            } else {
                selectedSummary(symbol)
            }

            if isChartExpanded {
                StockOrderChartPanel()
                    .padding(.top, 6)
                    .transition(
                        .opacity.combined(
                            with: .scale(scale: 0.98, anchor: .top)
                        )
                    )
            }
        }
        .animation(
            StockOrderMotion.expansion(reduceMotion: accessibilityReduceMotion),
            value: isChartExpanded
        )
    }

    private func selectedSummary(_ symbol: StockOrderSymbol) -> some View {
        let baseHeight: CGFloat = symbol.marketNotice == nil ? 76 : 115
        let content = VStack(spacing: 0) {
            StockOrderQuoteSummary(symbol: symbol, showsSearchIcon: allowsSymbolChange)
                .frame(height: 66)
            if let marketNotice = symbol.marketNotice {
                StockOrderMarketNoticeView(notice: marketNotice)
                    .frame(height: 29)
            } else {
                Color.clear.frame(height: 10)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: baseHeight, alignment: .top)

        return ZStack(alignment: .bottom) {
            if allowsSymbolChange {
                Button(action: onSearchRequested) { content }
                    .buttonStyle(PlainButtonStyle())
                    .contentShape(Rectangle())
                    .accessibilityLabel(
                        language.actionAccessibilityLabel(
                            name: symbol.localizedName(for: language),
                            action: language.text(.search)
                        )
                    )
                    .accessibilityIdentifier("stockOrder.symbolInput.selectedSymbol")
            } else {
                content
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("stockOrder.symbolInput.selectedSymbol")
            }

            chartToggle
                .zIndex(1)
        }
        .frame(maxWidth: .infinity)
        .frame(height: baseHeight, alignment: .top)
    }

    private var chartToggle: some View {
        Button {
            HapticManager.instance.impactHaptic(type: .medium)

            withAnimation(
                StockOrderMotion.expansion(reduceMotion: accessibilityReduceMotion)
            ) {
                isChartExpanded.toggle()
            }
        } label: {
            HStack(spacing: 0) {
                Text(language.text(isChartExpanded ? .collapseChart : .expandChart))
                    .modifier(CustomFontModifier(size: 12, font: .regular, lineHeight: 16))
                    .foregroundColor(Color("color-text-60"))
                    .fixedSize(horizontal: true, vertical: false)

                Image(isChartExpanded ? "stock_order_chevron_up" : "stock_order_chevron_down")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 16, height: 16)
            }
            .padding(.leading, 12)
            .padding(.trailing, 8)
            .frame(minWidth: 80, minHeight: 20)
            .background(Color("color-grayscale2"))
            .clipShape(Capsule())
        }
        .buttonStyle(PlainButtonStyle())
        .contentShape(Rectangle())
        .accessibilityLabel(language.text(isChartExpanded ? .collapseChart : .expandChart))
        .accessibilityIdentifier("stockOrder.symbolInput.expandChart")
    }
}

private struct StockOrderQuoteSummary: View {
    let symbol: StockOrderSymbol
    let showsSearchIcon: Bool
    @Environment(\.isDuoStockOrderForm) private var isDuoForm

    var body: some View {
        GeometryReader { proxy in
            let priceWidth: CGFloat = isDuoForm ? 94 : 90
            let nameWidth = max(isDuoForm ? 0 : 110, proxy.size.width - 52 - priceWidth - 110)
            let usesExtendedHoursLayout = symbol.market == .us && symbol.quote.session != .regular

            ZStack(alignment: .topLeading) {
                if usesExtendedHoursLayout {
                    StockOrderExtendedHoursGrid(
                        symbol: symbol,
                        showsSearchIcon: showsSearchIcon,
                        nameWidth: nameWidth,
                        priceColumnWidth: priceWidth
                    )
                } else {
                    StockOrderSelectedSymbolCell(symbol: symbol, showsSearchIcon: showsSearchIcon)
                        .frame(
                            width: nameWidth,
                            height: StockOrderQuoteAlignment.rowHeight,
                            alignment: .leading
                        )
                        .clipped()
                        .position(x: nameWidth / 2, y: StockOrderQuoteAlignment.rowHeight / 2)
                }

                StockOrderMiniKLine(
                    points: symbol.quote.miniKPoints,
                    trend: symbol.quote.trend
                )
                .frame(width: 52, height: 28)
                .position(x: nameWidth + 26, y: StockOrderQuoteAlignment.rowHeight / 2)
                .accessibilityHidden(true)

                if !usesExtendedHoursLayout {
                    StockOrderPriceView(quote: symbol.quote)
                        .frame(width: priceWidth, height: StockOrderQuoteAlignment.rowHeight)
                        .position(
                            x: proxy.size.width - 110 - priceWidth / 2,
                            y: StockOrderQuoteAlignment.rowHeight / 2
                        )

                    StockOrderChangeTile(quote: symbol.quote)
                        .frame(width: 90, height: StockOrderQuoteAlignment.rowHeight)
                        .position(
                            x: proxy.size.width - 45,
                            y: StockOrderQuoteAlignment.rowHeight / 2
                        )
                }
            }
            .frame(
                width: proxy.size.width,
                height: StockOrderQuoteAlignment.rowHeight,
                alignment: .topLeading
            )
        }
    }
}

private enum StockOrderQuoteAlignment {
    static let rowHeight: CGFloat = 66
    static let mainRowHeight: CGFloat = 24
    static let secondaryRowHeight: CGFloat = 16
    static let rowSpacing: CGFloat = 2
    static let topInset: CGFloat = 12
}

private struct StockOrderExtendedHoursGrid: View {
    @Environment(\.marketColorReversed) private var marketColorReversed
    let symbol: StockOrderSymbol
    let showsSearchIcon: Bool
    let nameWidth: CGFloat
    let priceColumnWidth: CGFloat

    @Environment(\.demoLanguage) private var language

    private let miniKColumnWidth: CGFloat = 52
    private let priceChangeGap: CGFloat = 20
    private let changeColumnWidth: CGFloat = 90

    private var gridWidth: CGFloat {
        nameWidth + miniKColumnWidth + priceColumnWidth + priceChangeGap + changeColumnWidth
    }

    var body: some View {
        Grid(horizontalSpacing: 0, verticalSpacing: StockOrderQuoteAlignment.rowSpacing) {
            GridRow {
                mainSymbol
                clearColumn(height: StockOrderQuoteAlignment.mainRowHeight)
                mainPrice
                clearColumn(
                    width: priceChangeGap,
                    height: StockOrderQuoteAlignment.mainRowHeight
                )
                mainChange
            }

            GridRow {
                secondaryName
                clearColumn(height: StockOrderQuoteAlignment.secondaryRowHeight)
                secondaryPrice
                clearColumn(
                    width: priceChangeGap,
                    height: StockOrderQuoteAlignment.secondaryRowHeight
                )
                secondaryChange
            }
        }
        .frame(
            width: gridWidth,
            height: StockOrderQuoteAlignment.mainRowHeight
                + StockOrderQuoteAlignment.rowSpacing
                + StockOrderQuoteAlignment.secondaryRowHeight,
            alignment: .topLeading
        )
        .padding(.top, StockOrderQuoteAlignment.topInset)
        .frame(
            width: gridWidth,
            height: StockOrderQuoteAlignment.rowHeight,
            alignment: .topLeading
        )
    }

    private var mainSymbol: some View {
        HStack(alignment: .center, spacing: 4) {
            Image(symbol.badgeAssetName)
                .resizable()
                .scaledToFit()
                .frame(width: 12, height: 10)

            Text(symbol.id)
                .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 24))
                .foregroundColor(Color("color-text1"))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)

            if showsSearchIcon {
                Image("stock_order_search")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
            }
        }
        .frame(
            width: nameWidth,
            height: StockOrderQuoteAlignment.mainRowHeight,
            alignment: .leading
        )
        .clipped()
    }

    private var secondaryName: some View {
        Text(symbol.localizedName(for: language))
            .modifier(CustomFontModifier(size: 13, font: .regular, lineHeight: 16))
            .foregroundColor(Color("color-text-60"))
            .lineLimit(1)
            .padding(.leading, 16)
            .frame(
                width: nameWidth,
                height: StockOrderQuoteAlignment.secondaryRowHeight,
                alignment: .leading
            )
            .clipped()
    }

    private var mainPrice: some View {
        Text(symbol.quote.price)
            .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 24))
            .monospacedDigit()
            .foregroundColor(Color("color-text1"))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(
                width: priceColumnWidth,
                height: StockOrderQuoteAlignment.mainRowHeight,
                alignment: .trailing
            )
    }

    private var secondaryPrice: some View {
        Text(symbol.quote.secondaryPrice ?? symbol.quote.price)
            .modifier(CustomFontModifier(size: 13, font: .medium, lineHeight: 16))
            .monospacedDigit()
            .foregroundColor(Color("color-text-60"))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(
                width: priceColumnWidth,
                height: StockOrderQuoteAlignment.secondaryRowHeight,
                alignment: .trailing
            )
    }

    private var mainChange: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(symbol.quote.trend.tileColor(reversed: marketColorReversed).opacity(0.15))
                .frame(width: 82, height: 26)
                .offset(y: -1)

            HStack(spacing: 2) {
                StockOrderChangeDirectionIcon(trend: symbol.quote.trend, contrast: .tinted)
                    .frame(width: 12, height: 12)

                Text(symbol.quote.changePercent.stockOrderUnsignedChange)
                    .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 24))
                    .monospacedDigit()
                    .foregroundColor(symbol.quote.trend.tileColor(reversed: marketColorReversed))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(width: 82, height: StockOrderQuoteAlignment.mainRowHeight, alignment: .center)
        }
        .frame(
            width: changeColumnWidth,
            height: StockOrderQuoteAlignment.mainRowHeight,
            alignment: .leading
        )
    }

    private var secondaryChange: some View {
        HStack(spacing: 4) {
            Text(symbol.quote.session.secondaryChange?.stockOrderUnsignedChange ?? "")
                .modifier(CustomFontModifier(size: 13, font: .medium, lineHeight: 16))
                .monospacedDigit()
                .foregroundColor(Color("color-text-60"))
                .lineLimit(1)
                .minimumScaleFactor(0.01)
                .allowsTightening(true)

            Spacer(minLength: 4)

            if let localizationKey = symbol.quote.session.localizationKey {
                Text(language.text(localizationKey))
                    .modifier(CustomFontModifier(size: 8, font: .regular, lineHeight: 8))
                    .foregroundColor(Color("color-text1"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.01)
                    .allowsTightening(true)
                    .padding(.horizontal, 4)
                    .frame(height: 12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 2)
                            .stroke(Color("color-separator2"), lineWidth: 0.5)
                    )
            }
        }
        .frame(
            width: changeColumnWidth - 8,
            height: StockOrderQuoteAlignment.secondaryRowHeight,
            alignment: .leading
        )
        .frame(
            width: changeColumnWidth,
            height: StockOrderQuoteAlignment.secondaryRowHeight,
            alignment: .leading
        )
    }

    private func clearColumn(width: CGFloat? = nil, height: CGFloat) -> some View {
        Rectangle()
            .fill(.clear)
            .frame(width: width ?? miniKColumnWidth, height: height)
    }
}

private struct StockOrderSelectedSymbolCell: View {
    let symbol: StockOrderSymbol
    let showsSearchIcon: Bool

    @Environment(\.demoLanguage) private var language

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            identifierRow
            nameRow
        }
        .frame(maxHeight: .infinity, alignment: .center)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var identifierRow: some View {
        HStack(alignment: .center, spacing: 4) {
            Image(symbol.badgeAssetName)
                .resizable()
                .scaledToFit()
                .frame(width: 12, height: 10)

            Text(symbol.id)
                .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 24))
                .foregroundColor(Color("color-text1"))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)

            if showsSearchIcon {
                Image("stock_order_search")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
            }
        }
    }

    private var nameRow: some View {
        Text(symbol.localizedName(for: language))
            .modifier(CustomFontModifier(size: 13, font: .medium, lineHeight: 16))
            .foregroundColor(Color("color-text-60"))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.leading, 16)
    }
}

private struct StockOrderPriceView: View {
    let quote: StockOrderQuote

    var body: some View {
        VStack(alignment: .trailing, spacing: 7) {
            Text(quote.price)
                .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 24))
                .monospacedDigit()
                .foregroundColor(Color("color-text1"))
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            if let secondaryPrice = quote.secondaryPrice {
                Text(secondaryPrice)
                    .modifier(CustomFontModifier(size: 13, font: .medium, lineHeight: 16))
                    .monospacedDigit()
                    .foregroundColor(Color("color-text-60"))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
    }
}

private struct StockOrderChangeTile: View {
    @Environment(\.marketColorReversed) private var marketColorReversed
    let quote: StockOrderQuote

    @Environment(\.demoLanguage) private var language

    var body: some View {
        switch quote.session {
        case .regular:
            regularTile
        case .preMarket, .afterHours:
            extendedHoursTile
        }
    }

    private var regularTile: some View {
        HStack(spacing: 2) {
            StockOrderChangeDirectionIcon(trend: quote.trend, contrast: .white)
                .frame(width: 12, height: 12)

            Text(quote.changePercent.stockOrderUnsignedChange)
                .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 20))
                .monospacedDigit()
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(width: 82, height: 28)
        .background(quote.trend.tileColor(reversed: marketColorReversed))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .padding(.trailing, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
    }

    private var extendedHoursTile: some View {
        VStack(alignment: .trailing, spacing: 1) {
            HStack(spacing: 2) {
                StockOrderChangeDirectionIcon(trend: quote.trend, contrast: .tinted)
                    .frame(width: 12, height: 12)

                Text(quote.changePercent.stockOrderUnsignedChange)
                    .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 20))
                    .monospacedDigit()
                    .foregroundColor(quote.trend.tileColor(reversed: marketColorReversed))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(width: 82, height: 26)
            .background(quote.trend.tileColor(reversed: marketColorReversed).opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            HStack(spacing: 4) {
                if let secondaryChange = quote.session.secondaryChange {
                    Text(secondaryChange.stockOrderUnsignedChange)
                        .modifier(CustomFontModifier(size: 13, font: .medium, lineHeight: 16))
                        .monospacedDigit()
                        .foregroundColor(Color("color-text-60"))
                        .lineLimit(1)
                        .minimumScaleFactor(0.01)
                        .allowsTightening(true)
                }

                Spacer(minLength: 4)

                if let localizationKey = quote.session.localizationKey {
                    Text(language.text(localizationKey))
                        .modifier(CustomFontModifier(size: 8, font: .regular, lineHeight: 8))
                        .foregroundColor(Color("color-text1"))
                        .lineLimit(1)
                        .minimumScaleFactor(0.01)
                        .allowsTightening(true)
                        .padding(.horizontal, 4)
                        .frame(height: 12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .stroke(Color("color-separator2"), lineWidth: 0.5)
                        )
                }
            }
            .frame(width: 82, alignment: .leading)
        }
        .padding(.trailing, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
    }
}

private enum StockOrderChangeIconContrast {
    case white
    case tinted
}

private struct StockOrderChangeDirectionIcon: View {
    @Environment(\.marketColorReversed) private var marketColorReversed
    let trend: StockOrderQuoteTrend
    let contrast: StockOrderChangeIconContrast

    var body: some View {
        switch (trend, contrast) {
        case (.up, .white):
            Image("watchlistItem_up_white")
                .resizable()
                .scaledToFit()
        case (.down, .white):
            Image("watchlistItem_down_white")
                .resizable()
                .scaledToFit()
        case (.up, .tinted):
            Image("watchlistItem_up_red")
                .renderingMode(.template)
                .resizable()
                .foregroundColor(trend.tileColor(reversed: marketColorReversed))
                .scaledToFit()
        case (.down, .tinted):
            Image("watchlistItem_down_green")
                .renderingMode(.template)
                .resizable()
                .foregroundColor(trend.tileColor(reversed: marketColorReversed))
                .scaledToFit()
        case (.flat, .white):
            Circle()
                .fill(.white)
                .frame(width: 5, height: 5)
        case (.flat, .tinted):
            Circle()
                .fill(Color("color-text3"))
                .frame(width: 5, height: 5)
        }
    }
}

private struct StockOrderMiniKLine: View {
    @Environment(\.marketColorReversed) private var marketColorReversed
    let points: [CGFloat]
    let trend: StockOrderQuoteTrend

    var body: some View {
        ZStack {
            StockOrderReferenceLine()
                .stroke(
                    Color("color-separator2"),
                    style: StrokeStyle(lineWidth: 0.5, dash: [1.5, 2])
                )
                .frame(height: 1)

            MiniLineGraph(dataPoints: points)
                .stroke(
                    trend.lineColor(reversed: marketColorReversed),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round)
                )
        }
    }
}

private struct StockOrderReferenceLine: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 0, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}

private struct StockOrderMarketNoticeView: View {
    let notice: StockOrderMarketNotice

    @Environment(\.demoLanguage) private var language

    var body: some View {
        HStack(spacing: 4) {
            if notice.showsCASIcon {
                Image("stock_order_associate_info_cas")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 14, height: 14)
            }

            Text(language.text(notice.titleKey))
                .modifier(CustomFontModifier(size: 12, font: .regular, lineHeight: 16))
                .foregroundColor(Color("color-text1"))

            Text(language.text(.priceRange))
                .modifier(CustomFontModifier(size: 12, font: .regular, lineHeight: 16))
                .foregroundColor(Color("color-text-60"))

            Text(notice.priceRange)
                .modifier(CustomFontModifier(size: 12, font: .regular, lineHeight: 16))
                .foregroundColor(Color("color-text1"))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.horizontal, 15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 29)
        .background(Color("color-base1"))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color("color-separator1"))
                .frame(height: 0.5)
                .padding(.horizontal, 16)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("stockOrder.symbolInput.marketNotice")
    }
}

private struct StockOrderChartPanel: View {
    var body: some View {
        StockChartPanel()
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("stockOrder.symbolInput.chartSnapshot")
    }
}

enum StockOrderSymbolPreviewData {
    static let upPoints = ChartMockData.miniChart_50_point.normalized
    static let downPoints = ChartMockData.miniChart_30_point.normalized

    static let nvda = StockOrderSymbol(
        id: "NVDA",
        fallbackName: "英伟达",
        localizationID: "wl-us-nvidia",
        market: .us,
        quote: StockOrderQuote(
            price: "233.610",
            changePercent: "6.66%",
            trend: .up,
            miniKPoints: upPoints,
            session: .regular
        ),
        searchAliases: ["nvidia", "英伟达", "nvidia corporation"]
    )

    static let aapl = StockOrderSymbol(
        id: "AAPL",
        fallbackName: "苹果",
        localizationID: "wl-us-apple",
        market: .us,
        quote: StockOrderQuote(
            price: "227.160",
            changePercent: "1.28%",
            trend: .up,
            miniKPoints: upPoints,
            session: .regular
        ),
        searchAliases: ["apple", "苹果", "apple inc"]
    )

    static let hkTencent = StockOrderSymbol(
        id: "00700",
        fallbackName: "腾讯控股",
        localizationID: "wl-hk-tencent",
        market: .hk,
        quote: StockOrderQuote(
            price: "382.400",
            changePercent: "1.18%",
            trend: .up,
            miniKPoints: upPoints,
            session: .regular
        ),
        marketNotice: .closingAuction(priceRange: "600.000-650.000"),
        searchAliases: ["tencent", "腾讯", "tengxun"]
    )

    static let hkTencentCoolingOff = StockOrderSymbol(
        id: "00700",
        fallbackName: "腾讯控股",
        localizationID: "wl-hk-tencent",
        market: .hk,
        quote: hkTencent.quote,
        marketNotice: .volatilityCoolingOff(priceRange: "600.000-650.000"),
        searchAliases: hkTencent.searchAliases
    )

    static let usPreMarket = StockOrderSymbol(
        id: "NVDA",
        fallbackName: "英伟达",
        localizationID: "wl-us-nvidia",
        market: .us,
        quote: StockOrderQuote(
            price: "233.610",
            secondaryPrice: "233.610",
            changePercent: "6.66%",
            trend: .up,
            miniKPoints: upPoints,
            session: .preMarket(change: "+1.20%")
        ),
        searchAliases: nvda.searchAliases
    )

    static let recentSymbols = [hkTencent, nvda, aapl]

    static let searchableSymbols = [
        aapl,
        nvda,
        hkTencent,
        StockOrderSymbol(
            id: "09988",
            fallbackName: "阿里巴巴-W",
            localizationID: "wl-hk-alibaba",
            market: .hk,
            quote: StockOrderQuote(
                price: "118.600",
                changePercent: "2.36%",
                trend: .up,
                miniKPoints: upPoints,
                session: .regular
            ),
            searchAliases: ["alibaba", "阿里巴巴", "ali"]
        )
    ]
}

private struct StockOrderSymbolPreviewHarness: View {
    @State private var selection: StockOrderSymbol?
    @State private var isChartExpanded = false
    @State private var recentSymbols = StockOrderSymbolPreviewData.recentSymbols

    var body: some View {
        VStack(spacing: 16) {
            StockOrderSymbolSelector(
                selection: $selection,
                isChartExpanded: $isChartExpanded,
                recentSymbols: $recentSymbols,
                searchableSymbols: StockOrderSymbolPreviewData.searchableSymbols
            )

            Text(selection?.id ?? "未选择标的")
                .modifier(CustomFontModifier(size: 14, font: .medium, lineHeight: 20))
                .foregroundColor(Color("color-text-60"))
        }
        .background(Color("color-base1"))
    }
}

struct StockOrderSymbolSelector_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            StockOrderSymbolInput(
                symbol: nil,
                isChartExpanded: .constant(false),
                onSearchRequested: {}
            )
            .environment(\.demoLanguage, .simplifiedChinese)
            .previewLayout(.fixed(width: 402, height: 44))
            .previewDisplayName("Empty")

            StockOrderSymbolInput(
                symbol: StockOrderSymbolPreviewData.nvda,
                isChartExpanded: .constant(false),
                onSearchRequested: {}
            )
            .environment(\.demoLanguage, .simplifiedChinese)
            .previewLayout(.fixed(width: 402, height: 76))
            .previewDisplayName("US · Regular")

            StockOrderSymbolInput(
                symbol: StockOrderSymbolPreviewData.usPreMarket,
                isChartExpanded: .constant(false),
                onSearchRequested: {}
            )
            .environment(\.demoLanguage, .english)
            .previewLayout(.fixed(width: 402, height: 76))
            .previewDisplayName("US · Pre-market")

            StockOrderSymbolInput(
                symbol: StockOrderSymbolPreviewData.hkTencent,
                isChartExpanded: .constant(false),
                onSearchRequested: {}
            )
            .environment(\.demoLanguage, .simplifiedChinese)
            .previewLayout(.fixed(width: 402, height: 115))
            .previewDisplayName("HK · CAS")

            StockOrderSymbolInput(
                symbol: StockOrderSymbolPreviewData.hkTencentCoolingOff,
                isChartExpanded: .constant(false),
                onSearchRequested: {}
            )
            .environment(\.demoLanguage, .traditionalChinese)
            .previewLayout(.fixed(width: 402, height: 115))
            .previewDisplayName("HK · VCM")

            StockOrderSymbolInput(
                symbol: StockOrderSymbolPreviewData.nvda,
                isChartExpanded: .constant(true),
                onSearchRequested: {}
            )
            .environment(\.demoLanguage, .simplifiedChinese)
            .previewLayout(.fixed(width: 402, height: 491))
            .previewDisplayName("Expanded · Light")

            StockOrderSymbolInput(
                symbol: StockOrderSymbolPreviewData.nvda,
                isChartExpanded: .constant(true),
                onSearchRequested: {}
            )
            .environment(\.demoLanguage, .simplifiedChinese)
            .preferredColorScheme(.dark)
            .previewLayout(.fixed(width: 402, height: 491))
            .previewDisplayName("Expanded · Dark")

            StockOrderSymbolPreviewHarness()
                .environment(\.demoLanguage, .simplifiedChinese)
                .previewLayout(.fixed(width: 402, height: 180))
                .previewDisplayName("Interactive")
        }
    }
}
