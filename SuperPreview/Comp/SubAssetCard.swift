//
//  SubAssetCard.swift
//  SuperPreview
//
//  组件名称：子资产卡片容器
//  简介：统一承载资产类别的摘要信息、展开状态和辅助交互。
//  用于：交易聚合 Demo 的股票、基金和虚拟资产卡片。
//

import Foundation
import SwiftUI

private struct TradeAggregationViewportWidthKey: EnvironmentKey {
    static let defaultValue: CGFloat = 402
}

extension EnvironmentValues {
    var tradeAggregationViewportWidth: CGFloat {
        get { self[TradeAggregationViewportWidthKey.self] }
        set { self[TradeAggregationViewportWidthKey.self] = newValue }
    }
}

enum TradeAggregationExpansionStorageKey {
    static let stockSubAssetCard = "tradeAggregation.subAssetCard.stock.isExpanded"
    static let fundSubAssetCard = "tradeAggregation.subAssetCard.fund.isExpanded"
    static let virtualAssetSubAssetCard = "tradeAggregation.subAssetCard.virtualAsset.isExpanded"
    static let stockHoldingGroups = "tradeAggregation.holdingGroups.stock.collapsedMarkets"
    static let fundHoldingGroups = "tradeAggregation.holdingGroups.fund.collapsedCurrencies"
    static let virtualAssetHoldingGroups = "tradeAggregation.holdingGroups.virtualAsset.collapsedCategories"
    /// The sub-asset card selected on the Duo unfolded layout.
    static let duoSelectedCard = "tradeAggregation.duo.selectedSubAssetCard"
    static let duoCardOrder = "tradeAggregation.duo.subAssetCardOrder"
}

enum TradeAggregationExpansionState {
    static func restoredCollapsed<Value: Hashable & RawRepresentable>(
        for key: String,
        fallback: Set<Value>
    ) -> Set<Value> where Value.RawValue == String {
        guard let rawValues = UserDefaults.standard.stringArray(forKey: key) else {
            return fallback
        }

        return Set(rawValues.compactMap { Value(rawValue: $0) })
    }

    static func saveCollapsed<Value: Hashable & RawRepresentable>(
        _ values: Set<Value>,
        for key: String
    ) where Value.RawValue == String {
        UserDefaults.standard.set(values.map(\.rawValue).sorted(), forKey: key)
    }
}

struct SubAssetCurrencyBalance: Identifiable {
    let currency: String
    let flagImageName: String
    let available: String
    let withdrawable: String
    let buyingPower: String

    var id: String { currency }
}

enum SubAssetCardMotion {
    static func expansion(reduceMotion: Bool) -> Animation? {
        reduceMotion
            ? nil
            : .spring(response: 0.4, dampingFraction: 0.8, blendDuration: 0.2)
    }
}

enum SubAssetCardValue {
    static func display(_ value: String, isNumberHidden: Bool) -> String {
        isNumberHidden ? "***" : value
    }
}

enum SubAssetCardStyle {
    static let cornerRadius: CGFloat = 20
}

struct SubAssetCardContainer<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .padding(12)
        .background(Color("color-grayscale1"))
        .clipShape(RoundedRectangle(cornerRadius: SubAssetCardStyle.cornerRadius, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("trade.subAssetCard")
    }
}

private struct SubAssetExpansionModifier: ViewModifier {
    let isExpanded: Bool
    let blurRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .opacity(isExpanded ? 1 : 0)
            .blur(radius: blurRadius)
            .frame(height: isExpanded ? nil : 0, alignment: .top)
            .clipped()
            .accessibilityHidden(!isExpanded)
            .allowsHitTesting(isExpanded)
    }
}

extension View {
    func subAssetExpansion(isExpanded: Bool, blurRadius: CGFloat) -> some View {
        modifier(
            SubAssetExpansionModifier(
                isExpanded: isExpanded,
                blurRadius: blurRadius
            )
        )
    }
}

struct SubAssetCardHeader: View {
    @Environment(\.marketColorReversed) private var marketColorReversed
    @Environment(\.duoPosture) private var duoPosture
    @Environment(\.isDuoOrderPositionsPane) private var isOrderPositionsPane
    let category: AssetCategory
    let currency: String
    let netAsset: String
    let profitLossTitle: String?
    let profitLoss: String?
    let isNumberHidden: Bool
    let isExpanded: Bool
    let toggleExpansion: () -> Void
    @Environment(\.demoLanguage) private var language

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    if duoPosture == .unfoldedLandscape && !isOrderPositionsPane {
                        Text(category.title(language: language))
                            .font(.custom("PlusJakartaSans-Bold", size: 14, relativeTo: .subheadline))
                            .foregroundColor(Color("color-text1"))
                    }

                    Text("\(language.text(.netAssets)) · \(currency)")
                        .font(.custom("PlusJakartaSans-Regular", size: 14, relativeTo: .subheadline))
                        .foregroundColor(Color("color-text-60"))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(height: 20)

                AssetAmountText(
                    SubAssetCardValue.display(netAsset, isNumberHidden: isNumberHidden),
                    integerFontSize: 24,
                    fractionFontSize: 18
                )
                .foregroundColor(Color("color-text1"))
                .frame(height: amountHeight)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

                if let profitLossTitle, let profitLoss {
                    HStack(spacing: 8) {
                        Text(profitLossTitle)
                            .font(.custom("PlusJakartaSans-Regular", size: 14, relativeTo: .subheadline))
                            .foregroundColor(Color("color-text-60"))

                        Text(SubAssetCardValue.display(profitLoss, isNumberHidden: isNumberHidden))
                            .font(.custom("PlusJakartaSans-Medium", size: 14, relativeTo: .subheadline))
                            .foregroundColor(isNumberHidden ? Color("color-text1") : MarketColor.resolve("color-utility2-red", reversed: marketColorReversed))
                    }
                    .frame(height: 20)
                    .lineLimit(1)
                    .accessibilityIdentifier("trade.subAssetCard.profitLoss")
                }
            }
            .frame(maxWidth: .infinity, minHeight: headerHeight, maxHeight: headerHeight, alignment: .topLeading)

            Spacer(minLength: 0)

            Button(action: toggleExpansion) {
                SubAssetCardExpansionIcon(isExpanded: isExpanded)
            }
            .buttonStyle(PlainButtonStyle())
            .sensoryFeedback(.impact(weight: .medium), trigger: isExpanded)
            .accessibilityLabel(language.text(isExpanded ? .collapseAssetDetails : .expandAssetDetails))
        }
        .frame(maxWidth: .infinity, minHeight: headerHeight, maxHeight: headerHeight, alignment: .top)
    }

    private var amountHeight: CGFloat {
        isOrderPositionsPane ? 36 : 40
    }

    private var headerHeight: CGFloat {
        amountHeight + (profitLossTitle != nil && profitLoss != nil ? 48 : 24)
    }
}

private struct SubAssetCardExpansionIcon: View {
    let isExpanded: Bool
    @Environment(\.isDuoOrderPositionsPane) private var isOrderPositionsPane

    var body: some View {
        Group {
            if #available(iOS 26, *) {
                icon
                    .glassEffect(.regular.interactive(), in: .circle)
            } else {
                icon
                    .background(.ultraThinMaterial, in: Circle())
            }
        }
    }

    private var icon: some View {
        let size: CGFloat = isOrderPositionsPane ? 16 : 20
        return Image("subasset_expand_chevron")
            .resizable()
            .frame(width: size, height: size)
            .rotationEffect(.degrees(isExpanded ? 180 : 0))
            .frame(width: 24, height: 24)
    }
}

struct SubAssetMetricItem: Identifiable {
    let id: String
    let title: String
    let value: String
    let alignment: Alignment
    let isGain: Bool
    let showsDisclosure: Bool
    let accessibilityLabel: String?

    init(
        id: String? = nil,
        title: String,
        value: String,
        alignment: Alignment,
        isGain: Bool = false,
        showsDisclosure: Bool = false,
        accessibilityLabel: String? = nil
    ) {
        self.id = id ?? title
        self.title = title
        self.value = value
        self.alignment = alignment
        self.isGain = isGain
        self.showsDisclosure = showsDisclosure
        self.accessibilityLabel = accessibilityLabel
    }
}

struct SubAssetMetricRow: View {
    @Environment(\.marketColorReversed) private var marketColorReversed
    let items: [SubAssetMetricItem]
    let isNumberHidden: Bool

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items) { item in
                VStack(spacing: 4) {
                    HStack(spacing: item.showsDisclosure ? 2 : 0) {
                        Text(item.title)
                            .accessibilityLabel(item.accessibilityLabel ?? item.title)
                            .accessibilityIdentifier("trade.metric.\(item.id)")
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                            .allowsTightening(true)

                        if item.showsDisclosure {
                            Image("subasset_disclosure_chevron")
                                .resizable()
                                .frame(width: 16, height: 16)
                                .accessibilityHidden(true)
                        }
                    }
                    .font(.custom("PlusJakartaSans-Regular", size: 14, relativeTo: .subheadline))
                    .foregroundColor(Color("color-text-60"))
                    .frame(maxWidth: .infinity, minHeight: 20, maxHeight: 20, alignment: item.alignment)

                    Text(SubAssetCardValue.display(item.value, isNumberHidden: isNumberHidden))
                        .font(.custom("PlusJakartaSans-Medium", size: 14, relativeTo: .subheadline))
                        .foregroundColor(valueColor(for: item))
                        .frame(maxWidth: .infinity, minHeight: 20, maxHeight: 20, alignment: item.alignment)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44, alignment: item.alignment)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44)
    }

    private func valueColor(for item: SubAssetMetricItem) -> Color {
        if item.isGain && !isNumberHidden {
            return MarketColor.resolve("color-utility2-red", reversed: marketColorReversed)
        }
        return Color("color-text1")
    }
}

struct SubAssetCardSeparator: View {
    var body: some View {
        Rectangle()
            .fill(Color("color-separator1"))
            .frame(maxWidth: .infinity, minHeight: 0.5, maxHeight: 0.5)
            .frame(height: 1, alignment: .bottom)
    }
}

struct SubAssetCurrencyValue: View {
    let flagImageName: String
    let value: String
    let isNumberHidden: Bool

    var body: some View {
        HStack(spacing: 4) {
            Image(flagImageName)
                .resizable()
                .frame(width: 16, height: 16)
                .accessibilityHidden(true)

            Text(SubAssetCardValue.display(value, isNumberHidden: isNumberHidden))
                .font(.custom("PlusJakartaSans-Medium", size: 14, relativeTo: .subheadline))
                .foregroundColor(Color("color-text1"))
                .lineLimit(1)
        }
        .frame(height: 20)
    }
}
