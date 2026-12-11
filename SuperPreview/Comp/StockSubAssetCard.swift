//
//  StockSubAssetCard.swift
//  SuperPreview
//
//  组件名称：股票子资产卡片
//  简介：展示股票资产的净资产、现金、持仓市值和盈亏摘要。
//  用于：交易聚合 Demo 的股票资产概览区域。
//

import SwiftUI

struct StockSubAssetCardModel {
    let currency: String
    let netAsset: String
    let todayProfitLoss: String
    let securitiesMarketValue: String
    let totalCash: String
    let positionProfitLoss: String
    let fundsInTransit: String
    let ipoFundsInTransit: String
    let frozenFunds: String
    let currencyBalances: [SubAssetCurrencyBalance]

    static let preview = StockSubAssetCardModel(
        currency: "USD",
        netAsset: "8,880,123.01",
        todayProfitLoss: "+1,123.01(+3.12%)",
        securitiesMarketValue: "8,880,123.01",
        totalCash: "122,262,100.12",
        positionProfitLoss: "+9,123,090.12",
        fundsInTransit: "0.00",
        ipoFundsInTransit: "0.00",
        frozenFunds: "0.00",
        currencyBalances: [
            SubAssetCurrencyBalance(
                currency: "HKD",
                flagImageName: "subasset_flag_hkd",
                available: "300.00",
                withdrawable: "300.00",
                buyingPower: "600.00"
            ),
            SubAssetCurrencyBalance(
                currency: "USD",
                flagImageName: "subasset_flag_usd",
                available: "300.00",
                withdrawable: "300.00",
                buyingPower: "300.00"
            ),
            SubAssetCurrencyBalance(
                currency: "CNY",
                flagImageName: "subasset_flag_cny",
                available: "300.00",
                withdrawable: "300.00",
                buyingPower: "300.00"
            )
        ]
    )
}

struct StockSubAssetCard: View {
    let model: StockSubAssetCardModel
    let isNumberHidden: Bool

    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @AppStorage(TradeAggregationExpansionStorageKey.stockSubAssetCard)
    private var isExpanded = false
    @State private var expansionBlurRadius: CGFloat
    @Environment(\.demoLanguage) private var language

    init(
        model: StockSubAssetCardModel = .preview,
        isNumberHidden: Bool = false,
        initiallyExpanded: Bool = false
    ) {
        self.model = model
        self.isNumberHidden = isNumberHidden
        _isExpanded = AppStorage(
            wrappedValue: initiallyExpanded,
            TradeAggregationExpansionStorageKey.stockSubAssetCard
        )
        _expansionBlurRadius = State(initialValue: initiallyExpanded ? 0 : 7)
    }

    var body: some View {
        SubAssetCardContainer {
            SubAssetCardHeader(
                category: .stocks,
                currency: model.currency,
                netAsset: model.netAsset,
                profitLossTitle: language.text(.todayProfitLoss),
                profitLoss: model.todayProfitLoss,
                isNumberHidden: isNumberHidden,
                isExpanded: isExpanded,
                toggleExpansion: toggleExpansion
            )

            SubAssetMetricRow(
                items: [
                    SubAssetMetricItem(
                        id: "securitiesMarketValue",
                        title: language.text(.securitiesMarketValue),
                        value: model.securitiesMarketValue,
                        alignment: .leading,
                        accessibilityLabel: language.accessibilityText(.securitiesMarketValue)
                    ),
                    SubAssetMetricItem(
                        id: "totalCash",
                        title: language.text(.totalCash),
                        value: model.totalCash,
                        alignment: .center,
                        showsDisclosure: true,
                        accessibilityLabel: language.accessibilityText(.totalCash)
                    ),
                    SubAssetMetricItem(
                        id: "positionProfitLoss",
                        title: language.text(.positionProfitLoss),
                        value: model.positionProfitLoss,
                        alignment: .trailing,
                        isGain: true,
                        accessibilityLabel: language.accessibilityText(.positionProfitLoss)
                    )
                ],
                isNumberHidden: isNumberHidden
            )
            .padding(.top, 16)

            VStack(alignment: .leading, spacing: 16) {
                SubAssetMetricRow(
                    items: [
                        SubAssetMetricItem(
                            id: "fundsInTransit",
                            title: language.text(.fundsInTransit),
                            value: model.fundsInTransit,
                            alignment: .leading,
                            accessibilityLabel: language.accessibilityText(.fundsInTransit)
                        ),
                        SubAssetMetricItem(
                            id: "ipoFundsInTransit",
                            title: language.text(.ipoFundsInTransit),
                            value: model.ipoFundsInTransit,
                            alignment: .center,
                            accessibilityLabel: language.accessibilityText(.ipoFundsInTransit)
                        ),
                        SubAssetMetricItem(
                            id: "fundsOnHold",
                            title: language.text(.fundsOnHold),
                            value: model.frozenFunds,
                            alignment: .trailing,
                            accessibilityLabel: language.accessibilityText(.fundsOnHold)
                        )
                    ],
                    isNumberHidden: isNumberHidden
                )

                SubAssetCardSeparator()

                StockSubAssetCashBreakdown(
                    balances: model.currencyBalances,
                    isNumberHidden: isNumberHidden
                )
            }
            .padding(.top, 16)
            .subAssetExpansion(
                isExpanded: isExpanded,
                blurRadius: isExpanded ? 0 : expansionBlurRadius
            )
        }
    }

    private func toggleExpansion() {
        withAnimation(SubAssetCardMotion.expansion(reduceMotion: accessibilityReduceMotion)) {
            isExpanded.toggle()
            expansionBlurRadius = isExpanded ? 0 : 5
        }
    }
}

private struct StockSubAssetCashBreakdown: View {
    let balances: [SubAssetCurrencyBalance]
    let isNumberHidden: Bool
    @Environment(\.demoLanguage) private var language

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                title(.cashAvailable, alignment: .leading)

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(balances) { balance in
                        SubAssetCurrencyValue(
                            flagImageName: balance.flagImageName,
                            value: balance.available,
                            isNumberHidden: isNumberHidden
                        )
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 4) {
                title(.cashWithdrawable, alignment: .center)

                VStack(spacing: 8) {
                    ForEach(balances) { balance in
                        value(balance.withdrawable, alignment: .center)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)

            VStack(alignment: .trailing, spacing: 4) {
                title(.maximumBuyingPower, alignment: .trailing)

                VStack(alignment: .trailing, spacing: 8) {
                    ForEach(balances) { balance in
                        value(balance.buyingPower, alignment: .trailing)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .frame(maxWidth: .infinity, minHeight: 100, maxHeight: 100, alignment: .top)
    }

    private func title(_ key: DemoCopyKey, alignment: Alignment) -> some View {
        Text(language.text(key))
            .font(.custom("PlusJakartaSans-Regular", size: 14, relativeTo: .subheadline))
            .foregroundColor(Color("color-text-60"))
            .frame(maxWidth: .infinity, minHeight: 20, maxHeight: 20, alignment: alignment)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .accessibilityLabel(language.accessibilityText(key))
    }

    private func value(_ text: String, alignment: Alignment) -> some View {
        Text(SubAssetCardValue.display(text, isNumberHidden: isNumberHidden))
            .font(.custom("PlusJakartaSans-Medium", size: 14, relativeTo: .subheadline))
            .foregroundColor(Color("color-text1"))
            .frame(maxWidth: .infinity, minHeight: 20, maxHeight: 20, alignment: alignment)
            .lineLimit(1)
    }
}

struct StockSubAssetCard_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 0) {
            StockSubAssetCard()
            Spacer(minLength: 0)
        }
        .padding(.top, 16)
        .frame(width: 402, height: 420, alignment: .top)
        .background(Color("color-base1"))
        .previewLayout(.fixed(width: 402, height: 420))
        .previewDisplayName("Stock SubAssetCard")
    }
}
