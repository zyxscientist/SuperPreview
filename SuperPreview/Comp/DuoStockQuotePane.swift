//
//  DuoStockQuotePane.swift
//  SuperPreview
//
//  股票下单的行情栏。外层负责折痕、安全区、下单操作和竖屏导航。
//

import SwiftUI

extension EnvironmentValues {
    /// Applies the order pane's quote styling without changing standalone pages.
    @Entry var isDuoOrderQuote = false
    @Entry fileprivate var duoQuoteControls: DuoOrderControls? = nil
}

struct DuoStockQuotePane: View {
    let symbol: StockOrderSymbol
    var hidesHeader = false
    var bottomContentInset: CGFloat = 16
    var controls: DuoOrderControls? = nil

    var body: some View {
        let instrument = symbol.advancedTradingInstrument

        StockDetailPage(
            instrument: instrument,
            presentationMode: .duoOrder(hidesHeader: hidesHeader),
            showsBottomActionBar: false,
            advancedTradingBottomContentInset: bottomContentInset,
            configuration: symbol == .duoTesla ? Self.teslaPreview : nil
        )
        // StockDetailPage owns its active instrument. Replace it and its
        // scroll, chart and disclosure state together on a symbol change.
        .id(instrument)
        .environment(\.duoQuoteControls, controls)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockOrder.duo.quote")
    }

    // Only the initial TSLA fixture uses the static figures from the Duo
    // design. Search results and holdings retain their own quote snapshots.
    private static let teslaPreview: StockDetailPageConfiguration = {
        let instrument = StockOrderSymbol.duoTesla.advancedTradingInstrument
        let base = StockDetailPageConfigurationFactory.make(for: instrument, preservesOrderSession: true)
        let quote = StockDetailQuoteDataModel(
            market: .us,
            timestamp: .init(
                session: .preMarketTrading, date: "04/03", time: "14:44:01",
                localizedTimeZone: .init(simplifiedChinese: "(美东)", traditionalChinese: "(美東)", english: "(ET)")
            ),
            price: instrument.quote.price,
            change: "+1.079",
            changePercent: instrument.quote.changePercent,
            trend: instrument.quote.trend,
            summaryItems: [
                .init(localizedLabel: .init(simplifiedChinese: "最高", english: "High"), value: "16.000", tone: .positive),
                .init(localizedLabel: .init(simplifiedChinese: "最低", english: "Low"), value: "399.000", tone: .negative),
                .init(
                    localizedLabel: .init(simplifiedChinese: "成交额", traditionalChinese: "成交額", english: "Turnover"),
                    value: "105.12亿",
                    localizedValue: .init(simplifiedChinese: "105.12亿", traditionalChinese: "105.12億", english: "10.512B")
                )
            ],
            details: base.quoteData.details
        )
        return base.replacingQuoteData(
            quote,
            relatedItems: base.relatedItems + [StockDetailRelatedInfoPreviewData.extendedHours]
        )
    }()
}

/// Keep both title rows visible. Only inner portrait puts the rail actions
/// inline, leaving 136 pt on the trailing edge for system status indicators.
struct DuoStockQuoteHeader: View {
    let symbol: StockOrderSymbol
    let quote: StockDetailNavbarQuote
    @Environment(\.demoLanguage) private var language
    @Environment(\.duoOrderLayout) private var layout
    @Environment(\.duoQuoteControls) private var controls

    private var inlineControls: DuoOrderControls? {
        layout.usesRail ? nil : controls
    }

    var body: some View {
        HStack(spacing: 12) {
            if let inlineControls {
                DuoOrderBackButton(controls: inlineControls)
            }
            title
            if let inlineControls {
                DuoOrderUtilityButtons(controls: inlineControls, isQuote: true)
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, inlineControls == nil ? 16 : 136)
        .frame(height: 48)
        .padding(.top, 24)
        .padding(.bottom, 12)
        .background(Color("color-base1"))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockOrder.duo.quote.header")
    }

    private var title: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(symbol.id).layoutPriority(1)
                Text(symbol.localizedName(for: language))
            }
            .modifier(CustomFontModifier(size: 18, font: .bold, lineHeight: 28))
            .foregroundStyle(Color("color-text1"))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(height: 28)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("stockDetail.navbar.title")

            StockDetailNavbarQuoteLine(quote: quote)
                .frame(height: 16)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("stockOrder.duo.quote.summary")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// This card is a local preview. Tapping anywhere on it only explains the demo.
struct DuoStockQuoteOffer: View {
    @Environment(\.demoLanguage) private var language
    @State private var showsPreview = false

    var body: some View {
        let title = language.duoQuoteText("开户有礼", "開戶有禮", "Welcome offer")
        let subtitle = language.duoQuoteText(
            "现在开户，领取美股实时行情",
            "現在開戶，領取美股即時行情",
            "Open an account for real-time US quotes"
        )
        Button {
            showsPreview = true
        } label: {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(title)
                        .modifier(CustomFontModifier(size: 12, font: .bold, lineHeight: 18))
                        .foregroundStyle(Color("color-text1"))
                    Text(subtitle)
                        .modifier(CustomFontModifier(size: 10, font: .regular, lineHeight: 16))
                        .foregroundStyle(Color("color-text2"))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.75)

                Text(language.duoQuoteText("去开户", "去開戶", "Open account"))
                    .modifier(CustomFontModifier(size: 12, font: .bold, lineHeight: 16))
                    .foregroundStyle(Color("color-text1"))
                    .padding(.horizontal, 12)
                    .frame(minWidth: 62, minHeight: 28)
                    .fixedSize(horizontal: true, vertical: false)
                    .background(Color("color-base1"), in: Capsule())
            }
            .padding(.horizontal, 12)
            .frame(height: 58)
            .background { artwork }
            .contentShape(Rectangle())
            // The supplied artwork is light in both appearances. Resolve
            // the text and button tokens against it without affecting the alert.
            .environment(\.colorScheme, .light)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("stockOrder.duo.quote.offer")
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .alert(title, isPresented: $showsPreview) {
            Button(language.text(.done), role: .cancel) {}
        } message: {
            Text(language.duoQuoteText(
                "这是本地演示，不会提交开户申请。",
                "這是本機示範，不會遞交開戶申請。",
                "This local demo does not submit an account application."
            ))
        }
    }

    private var artwork: some View {
        Image("DuoStockQuoteOfferBackground")
            .resizable(capInsets: EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
            .overlay(alignment: .topLeading) {
                Image("DuoStockQuoteOfferDecoration")
                    .frame(width: 64, height: 54)
                    .mask(alignment: .topLeading) {
                        Image("DuoStockQuoteOfferMask").offset(x: -1, y: -1)
                    }
                    .offset(x: 1, y: 1)
            }
            .accessibilityHidden(true)
    }
}

/// Additional pages stay inside the quote pane so the order form keeps its
/// current symbol, edits and scroll position while the user browses.
struct DuoStockQuoteTab: View {
    let tab: StockDetailPageTab
    let configuration: StockDetailPageConfiguration
    @Binding var relatedInfoInteraction: StockDetailRelatedInfoInteractionState
    let bottomInset: CGFloat

    @Environment(\.demoLanguage) private var language
    @State private var article: NewsStory?
    @State private var selectedETF: StockDetailInstrument?
    @State private var showsMiniChart = true

    private static let usETFs = WatchlistRedesignViewModel().items(for: "ETFs")
        .filter { $0.market == .us && $0.instrumentKind == .etf }

    var body: some View {
        Group {
            if tab == .news {
                news
                    .modifier(DuoOrderScrollObserver())
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        tabContent
                    }
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .padding(.bottom, bottomInset)
                }
                .modifier(DuoOrderScrollObserver())
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .background(Color("color-base1"))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(tab.accessibilityIdentifier)
        .sheet(item: $selectedETF) { instrument in
            StockDetailPage(
                instrument: instrument,
                presentationMode: .advancedTrading,
                showsBottomActionBar: false,
                advancedTradingBottomContentInset: 16,
                onBack: { selectedETF = nil }
            )
        }
        .sheet(item: $article) { story in
            NavigationStack {
                NewsDemoDetailView(articleID: story.id)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(language.text(.done)) { article = nil }
                        }
                    }
            }
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch tab {
        case .options:
            DuoStockOptionChain(symbol: configuration.symbol)
        case .warrants:
            StockDetailQuoteDetails(data: .warrantOrInlineCertificate)
                .padding(16)
        case .etf:
            WatchlistRedesignTableHeader(isMiniKVisible: $showsMiniChart)
            ForEach(Self.usETFs) { item in
                Button {
                    selectedETF = item.stockDetailInstrument
                } label: {
                    WatchlistRedesignRow(item: item, isMiniKVisible: showsMiniChart)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("stockOrder.duo.quote.etf.\(item.symbol)")
            }
        case .analysis:
            if let distribution = configuration.capitalDistributionData {
                StockDetailCapitalDistribution(data: distribution)
            }
            if let flow = configuration.moneyFlowData {
                StockDetailMoneyFlowTrend(data: flow)
                    .padding(.vertical, 16)
            }
        case .data:
            StockDetailHistoryPerformance()
            if let book = configuration.orderBookData {
                StockDetailOrderBook(data: book)
            }
        case .financials:
            StockDetailRelatedInfo(
                items: configuration.relatedItems.filter { item in
                    switch item.content {
                    case .financialReport, .cashDividend: true
                    default: false
                    }
                },
                interactionState: $relatedInfoInteraction
            )
            if let details = configuration.quoteData.details {
                let financialFields = ["marketCap", "shares", "pe", "floatCap", "floatShares", "dividendYield", "dividend"]
                StockDetailQuoteDetails(data: .init(
                    instrument: details.instrument,
                    columns: 2,
                    items: details.items.filter { financialFields.contains($0.id) }
                ))
                .padding(.horizontal, 16)
            }
        case .overview:
            HStack(spacing: 8) {
                Text(configuration.symbol.localizedName(for: language))
                    .modifier(CustomFontModifier(size: 18, font: .bold, lineHeight: 28))
                Text(configuration.symbol.id)
                    .modifier(CustomFontModifier(size: 14, font: .regular, lineHeight: 20))
                Spacer(minLength: 4)
                Text(language.text(configuration.variant.debugTitleKey))
                    .modifier(CustomFontModifier(size: 12, font: .medium, lineHeight: 16))
                    .foregroundStyle(Color("color-text-60"))
            }
            .foregroundStyle(Color("color-text1"))
            .padding(16)
            if let details = configuration.quoteData.details {
                StockDetailQuoteDetails(data: details)
                    .padding(.horizontal, 16)
            }
        case .news, .quote:
            EmptyView()
        }
    }

    private var news: some View {
        let stories = NewsStoryCatalog.bundled.stories.filter { story in
            story.relatedWatchlistAssets.contains { $0.symbol == configuration.symbol.id }
        }
        return NewsWatchlistFeedView(
            stories: stories,
            onArticle: { id in
                article = id.flatMap { NewsStoryCatalog.bundled.story(id: $0) }
            },
            bottomContentClearance: bottomInset
        )
    }
}

/// Local preview quotes anchored to the selected underlying price. The other
/// tabs have existing sample data, but the demo has no options feed.
private struct DuoStockOptionChain: View {
    let symbol: StockOrderSymbol
    @Environment(\.demoLanguage) private var language

    var body: some View {
        let spot = Double(symbol.quote.price.replacingOccurrences(of: ",", with: "")) ?? 0
        let step = max(0.5, (spot / 40).rounded())
        let middle = (spot / step).rounded() * step

        Text("\(symbol.id) · \(language.duoQuoteText("模拟期权报价", "模擬期權報價", "Sample option quotes"))")
            .modifier(CustomFontModifier(size: 14, font: .medium, lineHeight: 20))
            .foregroundStyle(Color("color-text1"))
            .padding(.horizontal, 16)
            .padding(.top, 12)

        Grid(horizontalSpacing: 8, verticalSpacing: 0) {
            GridRow {
                Text(language.duoQuoteText("看涨", "看漲", "Calls"))
                Text(language.duoQuoteText("行权价", "行使價", "Strike"))
                Text(language.duoQuoteText("看跌", "看跌", "Puts"))
            }
            .modifier(CustomFontModifier(size: 14, font: .regular, lineHeight: 20))
            .foregroundStyle(Color("color-text-60"))
            .frame(height: 40)

            ForEach(-5...5, id: \.self) { offset in
                let strike = middle + Double(offset) * step
                if strike > 0 {
                    let premium = step * 3 / Double(2 + abs(offset))
                    GridRow {
                        price(max(0, spot - strike) + premium)
                        price(strike).fontWeight(.bold)
                        price(max(0, strike - spot) + premium)
                    }
                    .background(offset == 0 ? Color("color-blue2") : Color.clear)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func price(_ value: Double) -> some View {
        Text(String(format: "%.2f", value))
            .modifier(CustomFontModifier(size: 14, font: .medium, lineHeight: 20))
            .monospacedDigit()
            .foregroundStyle(Color("color-text1"))
            .frame(maxWidth: .infinity, minHeight: 40)
    }
}

private extension DemoLanguage {
    func duoQuoteText(_ simplified: String, _ traditional: String, _ english: String) -> String {
        StockDetailQuoteLocalizedText(
            simplifiedChinese: simplified,
            traditionalChinese: traditional,
            english: english
        ).text(for: self)
    }
}
