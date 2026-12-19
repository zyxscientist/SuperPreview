//
//  DuoStockPositionsPane.swift
//  SuperPreview
//
//  高频交易的持仓页。各姿态使用同一套单栏资产卡片和持仓明细。
//

import SwiftUI

struct DuoStockPositionsPane: View {
    let controls: DuoOrderControls
    let onTrade: () -> Void
    let onOrders: () -> Void
    let onHolding: (StockHoldingItem) -> Void
    let onHoldingQuote: (StockHoldingItem) -> Void
    let onHoldingDetails: (StockHoldingItem) -> Void

    @Environment(\.duoOrderLayout) private var layout
    @Environment(\.demoLanguage) private var language

    var body: some View {
        VStack(spacing: 0) {
            header

            TradeAggregationDuoView(
                posture: .foldedPortrait,
                onTrade: onTrade,
                onTodayOrders: onOrders,
                onStockOrder: onHolding,
                onStockQuote: onHoldingQuote,
                onStockDetails: onHoldingDetails
            )
            .environment(\.isDuoOrderPositionsPane, true)
        }
        .background(Color("color-base1"))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockOrder.duo.positions")
    }

    private var header: some View {
        HStack(spacing: 12) {
            if !layout.usesRail {
                DuoOrderBackButton(controls: controls)
            }

            Text(language.text(layout.isLandscape ? .positions : .trade))
                .modifier(CustomFontModifier(size: 18, font: .bold, lineHeight: 28))
                .foregroundStyle(Color("color-text1"))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("stockOrder.duo.positions.title")

            if !layout.usesRail {
                DuoOrderUtilityButtons(controls: controls, isQuote: false)
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, layout.usesRail ? 16 : 136)
        .frame(height: 48)
        .padding(.top, 24)
        .padding(.bottom, 12)
    }
}
