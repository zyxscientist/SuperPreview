//
//  StockOrderTradeActionBar.swift
//  SuperPreview
//
//  组件名称：下单交易操作栏
//  简介：提供买入、卖出及高频交易模式下的主要提交操作。
//  用于：股票下单 Demo 和详情页快捷交易面板底部。
//

import SwiftUI

/// Shared screen-bottom geometry for quote and order-entry actions.
enum StockTradingBottomLayout {
    static let actionBarHeight: CGFloat = 60
    static let homeIndicatorAreaHeight: CGFloat = 34
    static let containerHeight = actionBarHeight + homeIndicatorAreaHeight
}

enum StockOrderTradeActionBarStatus: Hashable {
    case locked
    case unlocked
}

enum StockOrderTradeActionBarPlacement: Hashable {
    case bottom
    case inline
}

/// The bottom trade actions for the stock-order page.
///
/// The component defaults to the unlocked state shown in the current design.
/// Its outer capsule uses native Liquid Glass on iOS 26 and gracefully falls
/// back to a system material on earlier versions.
struct StockOrderTradeActionBar: View {
    let status: StockOrderTradeActionBarStatus
    let placement: StockOrderTradeActionBarPlacement
    let singleSide: StockOrderConfirmationSide?
    let onUnlock: () -> Void
    let onBuy: () -> Void
    let onSell: () -> Void

    @Environment(\.demoLanguage) private var language

    init(
        status: StockOrderTradeActionBarStatus = .unlocked,
        placement: StockOrderTradeActionBarPlacement = .bottom,
        singleSide: StockOrderConfirmationSide? = nil,
        onUnlock: @escaping () -> Void = {},
        onBuy: @escaping () -> Void = {},
        onSell: @escaping () -> Void = {}
    ) {
        self.status = status
        self.placement = placement
        self.singleSide = singleSide
        self.onUnlock = onUnlock
        self.onBuy = onBuy
        self.onSell = onSell
    }

    var body: some View {
        actionBarContent
            .frame(maxWidth: .infinity)
            .background {
                if PreviewRuntime.isUITesting {
                    Color.clear
                        .accessibilityElement()
                        .accessibilityLabel("Trade action bar bounds")
                        .accessibilityIdentifier("stockOrder.tradeActionBar.geometry")
                        .allowsHitTesting(false)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("stockOrder.tradeActionBar")
    }

    @ViewBuilder
    private var actionBarContent: some View {
        switch placement {
        case .bottom:
            glassWrappedActions
                .padding(.horizontal, StockOrderTradeActionBarLayout.horizontalPadding)
        case .inline:
            actionButtons
                .padding(.horizontal, StockOrderTradeActionBarLayout.horizontalPadding)
                .frame(height: StockOrderTradeActionBarLayout.inlineContainerHeight)
                .background(Color("color-base1"))
        }
    }

    @ViewBuilder
    private var glassWrappedActions: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: buttonSpacing) {
                actionButtons
                    .padding(StockOrderTradeActionBarLayout.glassInset)
                    .frame(height: StockOrderTradeActionBarLayout.containerHeight)
                    .glassEffect(.regular, in: .capsule)
            }
        } else {
            actionButtons
                .padding(StockOrderTradeActionBarLayout.glassInset)
                .frame(height: StockOrderTradeActionBarLayout.containerHeight)
                .background(.ultraThinMaterial, in: Capsule())
                .shadow(
                    color: Color.black.opacity(0.12),
                    radius: StockOrderTradeActionBarLayout.fallbackShadowRadius,
                    y: StockOrderTradeActionBarLayout.fallbackShadowYOffset
                )
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        switch status {
        case .locked:
            tradeButton(
                title: language.text(.unlockTrading),
                color: Color("color-blue1"),
                action: onUnlock,
                identifier: "unlock"
            )
        case .unlocked:
            HStack(spacing: buttonSpacing) {
                if singleSide != .sell {
                    tradeButton(
                        title: language.text(.buy),
                        color: Color("color-red"),
                        action: onBuy,
                        identifier: "buy"
                    )
                }
                if singleSide != .buy {
                    tradeButton(
                        title: language.text(.sell),
                        color: Color("color-green"),
                        action: onSell,
                        identifier: "sell"
                    )
                }
            }
        }
    }

    private var buttonSpacing: CGFloat {
        placement == .inline
            ? StockOrderTradeActionBarLayout.inlineButtonSpacing
            : StockOrderTradeActionBarLayout.buttonSpacing
    }

    private func tradeButton(
        title: String,
        color: Color,
        action: @escaping () -> Void,
        identifier: String
    ) -> some View {
        Button(action: action) {
            Text(title)
                .modifier(CustomFontModifier(size: 16, font: .bold, lineHeight: 16))
                .foregroundColor(.white)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: StockOrderTradeActionBarLayout.buttonHeight)
                .background(color, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel(title)
        .accessibilityIdentifier("stockOrder.tradeActionBar.\(identifier)")
    }
}

private enum StockOrderTradeActionBarLayout {
    static let horizontalPadding: CGFloat = 16
    static let containerHeight = StockTradingBottomLayout.actionBarHeight
    static let inlineContainerHeight: CGFloat = 68
    static let buttonHeight: CGFloat = 44
    static let glassInset: CGFloat = 8
    static let buttonSpacing: CGFloat = 12
    static let inlineButtonSpacing: CGFloat = 10
    static let fallbackShadowRadius: CGFloat = 20
    static let fallbackShadowYOffset: CGFloat = 4
}

private struct StockOrderTradeActionBarPreviewHarness: View {
    @State private var latestAction = ""
    @State private var status: StockOrderTradeActionBarStatus = .unlocked

    var body: some View {
        VStack(spacing: 24) {
            StockOrderTradeActionBar(
                status: status,
                onUnlock: { latestAction = "unlock" },
                onBuy: { latestAction = "buy" },
                onSell: { latestAction = "sell" }
            )

            Button("Toggle") {
                status = status == .unlocked ? .locked : .unlocked
            }

            Text(latestAction)
        }
        .padding(.top, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color("color-base1"))
    }
}

struct StockOrderTradeActionBar_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            StockOrderTradeActionBarPreviewHarness()
                .environment(\.demoLanguage, .simplifiedChinese)
                .previewDisplayName("Simplified Chinese · Unlocked")

            StockOrderTradeActionBar(status: .unlocked)
                .environment(\.demoLanguage, .english)
                .preferredColorScheme(.dark)
                .previewDisplayName("English · Unlocked")
        }
        .previewLayout(.fixed(width: 402, height: 140))
    }
}
