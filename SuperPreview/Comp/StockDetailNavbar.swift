//
//  StockDetailNavbar.swift
//  SuperPreview
//
//  组件名称：详情页紧凑行情栏
//  简介：在详情页滚动时显示股票名称及最新价格、涨跌幅和交易时段。
//  用于：股票详情页向上滚动后的顶部导航栏。
//

import SwiftUI

/// The compact quote displayed beneath a symbol when the detail page scrolls.
///
/// The page owns the scroll measurement and supplies `quoteRevealProgress` to
/// `StockDetailNavbar`, keeping this component reusable for every instrument.
struct StockDetailNavbarQuote: Equatable {
    enum Trend: Equatable {
        case up
        case down
        case flat

        fileprivate func color(reversed: Bool) -> Color {
            switch self {
            case .up:
                MarketColor.resolve("color-red", reversed: reversed)
            case .down:
                MarketColor.resolve("color-green", reversed: reversed)
            case .flat:
                Color("color-text1")
            }
        }

        fileprivate func glyphAssetName(reversed: Bool) -> String? {
            switch self {
            case .up:
                reversed ? "watchlistItem_up_green" : "watchlistItem_up_red"
            case .down:
                reversed ? "watchlistItem_down_red" : "watchlistItem_down_green"
            case .flat:
                nil
            }
        }
    }

    let sessionTitle: String
    let price: String
    let change: String
    let changePercent: String
    let trend: Trend
    private let session: StockDetailTradingSession?

    init(
        sessionTitle: String,
        price: String,
        change: String,
        changePercent: String,
        trend: Trend
    ) {
        self.sessionTitle = sessionTitle
        self.price = price
        self.change = change
        self.changePercent = changePercent
        self.trend = trend
        self.session = nil
    }

    init(
        session: StockDetailTradingSession,
        price: String,
        change: String,
        changePercent: String,
        trend: Trend
    ) {
        self.sessionTitle = ""
        self.price = price
        self.change = change
        self.changePercent = changePercent
        self.trend = trend
        self.session = session
    }

    func localizedSessionTitle(for language: DemoLanguage) -> String {
        guard let session else { return sessionTitle }

        switch session {
        case .trading:
            return language.text(.stockDetailTradingSession)
        case .closed:
            return language.text(.stockDetailClosedSession)
        case .halted:
            return language.text(.stockDetailHaltedSession)
        case .preMarketTrading:
            return language.text(.stockDetailPreMarketNavbar)
        case .afterHoursTrading:
            return language.text(.stockDetailAfterHoursNavbar)
        }
    }
}

enum StockDetailNavbarTrailingAction: Hashable {
    case none
    case share
    case debug
}

enum StockDetailNavbarPresentation: Hashable {
    case standard
    case scroll
}

/// A stock-detail navigation bar with a scroll-driven quote reveal.
///
/// `quoteRevealProgress` is normalized to `0...1`. The future detail page
/// derives it from its real scroll offset and threshold, so the title and quote
/// move together without this component needing to own a `ScrollView`.
struct StockDetailNavbar: View {
    let symbol: String
    let name: String
    let quote: StockDetailNavbarQuote?
    let quoteRevealProgress: CGFloat
    let onBack: () -> Void
    let onShare: () -> Void
    let trailingAction: StockDetailNavbarTrailingAction
    let presentation: StockDetailNavbarPresentation
    let backAccessibilityLabel: String?
    let shareAccessibilityLabel: String?

    @Environment(\.demoLanguage) private var language

    init(
        symbol: String,
        name: String,
        quote: StockDetailNavbarQuote? = nil,
        quoteRevealProgress: CGFloat = 0,
        onBack: @escaping () -> Void = {},
        onShare: @escaping () -> Void = {},
        trailingAction: StockDetailNavbarTrailingAction = .share,
        presentation: StockDetailNavbarPresentation = .standard,
        backAccessibilityLabel: String? = nil,
        shareAccessibilityLabel: String? = nil
    ) {
        self.symbol = symbol
        self.name = name
        self.quote = quote
        self.quoteRevealProgress = quoteRevealProgress
        self.onBack = onBack
        self.onShare = onShare
        self.trailingAction = trailingAction
        self.presentation = presentation
        self.backAccessibilityLabel = backAccessibilityLabel
        self.shareAccessibilityLabel = shareAccessibilityLabel
    }

    var body: some View {
        HStack(spacing: 0) {
            if presentation == .scroll {
                scrollTitleContent
            } else {
                HStack(spacing: DemoNavigationBarLayout.leadingTitleSpacing) {
                    Button(action: onBack) {
                        glyph("NewsDemoNavBack36")
                            .frame(
                                width: DemoNavigationBarLayout.backLabelSize,
                                height: DemoNavigationBarLayout.backLabelSize
                            )
                    }
                    .modifier(DemoNavigationGlassButtonStyle(shape: .circle))
                    .frame(
                        width: DemoNavigationBarLayout.iconButtonWidth,
                        height: StockDetailNavbarLayout.height
                    )
                    .contentShape(Rectangle())
                    .accessibilityLabel(backAccessibilityLabel ?? language.text(.back))
                    .accessibilityIdentifier("stockDetail.navbar.back")

                    titleContent
                }

                Spacer(minLength: 0)

                if trailingAction != .none {
                    Button(action: onShare) {
                        trailingActionContent
                    }
                    .modifier(
                        DemoNavigationGlassButtonStyle(
                            shape: trailingAction == .share ? .circle : .capsule
                        )
                    )
                    .frame(minWidth: StockDetailNavbarLayout.height)
                    .frame(height: StockDetailNavbarLayout.height)
                    .contentShape(Rectangle())
                    .accessibilityLabel(shareAccessibilityLabel ?? trailingActionAccessibilityLabel)
                    .accessibilityIdentifier(trailingActionAccessibilityIdentifier)
                }
            }
        }
        .padding(.horizontal, StockDetailNavbarLayout.horizontalPadding)
        .frame(
            maxWidth: .infinity,
            minHeight: presentation == .scroll
                ? StockDetailNavbarLayout.scrollHeight
                : StockDetailNavbarLayout.height,
            maxHeight: presentation == .scroll
                ? StockDetailNavbarLayout.scrollHeight
                : StockDetailNavbarLayout.height
        )
        .background(Color("color-base1"))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockDetail.navbar")
        // Let the pressed glass extend over the content below the navbar.
        .zIndex(1)
    }

    private var scrollTitleContent: some View {
        HStack(spacing: StockDetailNavbarLayout.scrollTitleSpacing) {
            Text(symbol)
            Text(displayName)
        }
        .modifier(
            CustomFontModifier(
                size: StockDetailNavbarLayout.scrollTitleFontSize,
                font: .bold,
                lineHeight: StockDetailNavbarLayout.scrollTitleLineHeight
            )
        )
        .foregroundColor(Color("color-text1"))
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(symbol) \(displayName)")
        .accessibilityIdentifier("stockDetail.navbar.title")
    }

    private var titleContent: some View {
        ZStack(alignment: .topLeading) {
            titleRow
                .frame(height: StockDetailNavbarLayout.titleHeight, alignment: .leading)
                .offset(y: StockDetailNavbarLayout.titleRestingOffset - titleLift)

            if let quote {
                StockDetailNavbarQuoteLine(quote: quote)
                    .frame(
                        width: StockDetailNavbarLayout.titleWidth,
                        height: StockDetailNavbarLayout.quoteHeight,
                        alignment: .leading
                    )
                    .offset(y: StockDetailNavbarLayout.quoteRestingOffset - quoteLift)
                    .opacity(revealProgress)
                    .accessibilityHidden(revealProgress < 0.5)
            }
        }
        .frame(
            width: StockDetailNavbarLayout.titleWidth,
            height: StockDetailNavbarLayout.height,
            alignment: .topLeading
        )
        .clipped()
        .accessibilityElement(children: .combine)
        .accessibilityLabel(titleAccessibilityLabel)
        .accessibilityIdentifier("stockDetail.navbar.title")
    }

    private var titleRow: some View {
        HStack(spacing: StockDetailNavbarLayout.titleSpacing(for: revealProgress)) {
            Text(symbol)
            Text(displayName)
        }
        .modifier(CustomFontModifier(size: 16, font: .bold, lineHeight: 24))
        .foregroundColor(Color("color-text1"))
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .frame(
            width: StockDetailNavbarLayout.titleWidth,
            height: StockDetailNavbarLayout.titleHeight,
            alignment: .leading
        )
    }

    private func glyph(_ assetName: String) -> some View {
        Image(assetName)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .foregroundStyle(Color("color-text1"))
            .frame(
                width: StockDetailNavbarLayout.iconSize,
                height: StockDetailNavbarLayout.iconSize
            )
    }

    @ViewBuilder
    private var trailingActionContent: some View {
        switch trailingAction {
        case .none:
            EmptyView()
        case .share:
            glyph("FigmaNavShare36")
        case .debug:
            Text(language.text(.debug))
                .modifier(
                    CustomFontModifier(
                        size: 13,
                        font: .medium,
                        lineHeight: 16
                    )
                )
                .foregroundColor(Color("color-text1"))
        }
    }

    private var trailingActionAccessibilityLabel: String {
        switch trailingAction {
        case .none:
            ""
        case .share:
            language.text(.share)
        case .debug:
            language.text(.debug)
        }
    }

    private var trailingActionAccessibilityIdentifier: String {
        switch trailingAction {
        case .none:
            "stockDetail.navbar.none"
        case .share:
            "stockDetail.navbar.share"
        case .debug:
            "stockDetail.navbar.debug"
        }
    }

    private var revealProgress: CGFloat {
        guard quote != nil else { return 0 }
        return min(max(quoteRevealProgress, 0), 1)
    }

    private var titleLift: CGFloat {
        StockDetailNavbarLayout.titleLift * revealProgress
    }

    private var quoteLift: CGFloat {
        StockDetailNavbarLayout.quoteLift * revealProgress
    }

    private var titleAccessibilityLabel: String {
        guard let quote, revealProgress >= 0.5 else {
            return "\(symbol) \(displayName)"
        }

        let separator = language == .english ? ", " : "，"
        return [
            "\(symbol) \(displayName)",
            quote.localizedSessionTitle(for: language),
            quote.price,
            quote.change,
            quote.changePercent
        ].joined(separator: separator)
    }

    private var displayName: String {
        language.watchlistName(symbol: symbol, fallback: name)
    }
}

/// The always-visible Duo header and the scrolling detail title share the
/// same status, price, direction and price-change treatment.
struct StockDetailNavbarQuoteLine: View {
    let quote: StockDetailNavbarQuote
    @Environment(\.demoLanguage) private var language
    @Environment(\.marketColorReversed) private var marketColorReversed

    var body: some View {
        HStack(spacing: StockDetailNavbarLayout.quoteGroupSpacing) {
            Text(quote.localizedSessionTitle(for: language))
                .foregroundColor(Color("color-text1"))

            HStack(spacing: StockDetailNavbarLayout.quoteValueSpacing) {
                Text(quote.price)

                if let glyphAssetName = quote.trend.glyphAssetName(reversed: marketColorReversed) {
                    Image(glyphAssetName)
                        .renderingMode(marketColorReversed ? .template : .original)
                        .resizable()
                        .scaledToFit()
                        .frame(
                            width: StockDetailNavbarLayout.quoteTrendIconSize,
                            height: StockDetailNavbarLayout.quoteTrendIconSize
                        )
                        .accessibilityHidden(true)
                }

                Text(quote.change)
                Text(quote.changePercent)
            }
            .foregroundColor(quote.trend.color(reversed: marketColorReversed))
        }
        .modifier(CustomFontModifier(size: 12, font: .regular, lineHeight: 16))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}

private enum StockDetailNavbarLayout {
    static let horizontalPadding: CGFloat = 16
    static let iconSize: CGFloat = 36
    static let titleWidth: CGFloat = 240
    static let titleHeight: CGFloat = 24
    static let quoteHeight: CGFloat = 16
    static let height: CGFloat = 56
    // Keep the title centered on its own and the two rows centered as a group.
    static let titleRestingOffset: CGFloat = (height - titleHeight) / 2
    static let quoteRestingOffset: CGFloat = (height + titleHeight + quoteHeight) / 2
    static let titleLift: CGFloat = quoteHeight / 2
    static let quoteLift: CGFloat = quoteHeight
    static let scrollHeight: CGFloat = 52
    static let scrollTitleSpacing: CGFloat = 4
    static let scrollTitleFontSize: CGFloat = 20
    static let scrollTitleLineHeight: CGFloat = 32
    static let quoteGroupSpacing: CGFloat = 8
    static let quoteValueSpacing: CGFloat = 4
    static let quoteTrendIconSize: CGFloat = 12

    static func titleSpacing(for progress: CGFloat) -> CGFloat {
        4 + (4 * progress)
    }
}

private struct StockDetailNavbarPreviewHarness: View {
    @State private var revealProgress: CGFloat = 0

    var body: some View {
        VStack(spacing: 20) {
            StockDetailNavbar(
                symbol: "TSLA",
                name: "特斯拉",
                quote: .preview,
                quoteRevealProgress: revealProgress
            )

            Slider(value: $revealProgress, in: 0...1)
                .padding(.horizontal, 16)
        }
        .background(Color("color-base1"))
    }
}

private extension StockDetailNavbarQuote {
    static func preview(session: StockDetailTradingSession) -> StockDetailNavbarQuote {
        StockDetailNavbarQuote(
            session: session,
            price: "1,776.740",
            change: "+1.079",
            changePercent: "+0.25%",
            trend: .up
        )
    }

    static let preview = StockDetailNavbarQuote(
        session: .trading,
        price: "1,776.740",
        change: "+1.079",
        changePercent: "+0.25%",
        trend: .up
    )
}

struct StockDetailNavbar_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            StockDetailNavbar(
                symbol: "TSLA",
                name: "特斯拉",
                quote: .preview
            )
            .previewDisplayName("Default")

            StockDetailNavbar(
                symbol: "TSLA",
                name: "特斯拉",
                quote: .preview(session: .trading),
                quoteRevealProgress: 1
            )
            .previewDisplayName("Trading · Fully Revealed")

            StockDetailNavbar(
                symbol: "TSLA",
                name: "特斯拉",
                quote: .preview(session: .closed),
                quoteRevealProgress: 1
            )
            .previewDisplayName("Closed · Fully Revealed")

            StockDetailNavbar(
                symbol: "TSLA",
                name: "特斯拉",
                quote: .preview(session: .halted),
                quoteRevealProgress: 1
            )
            .previewDisplayName("Halted · Fully Revealed")

            StockDetailNavbar(
                symbol: "TSLA",
                name: "特斯拉",
                quote: .preview(session: .preMarketTrading),
                quoteRevealProgress: 1
            )
            .previewDisplayName("Pre-market · Fully Revealed")

            StockDetailNavbar(
                symbol: "TSLA",
                name: "特斯拉",
                quote: .preview(session: .afterHoursTrading),
                quoteRevealProgress: 1
            )
            .previewDisplayName("After-hours · Fully Revealed")

            StockDetailNavbarPreviewHarness()
                .previewDisplayName("Interactive Reveal")
        }
        .previewLayout(.fixed(width: 402, height: 120))
    }
}
