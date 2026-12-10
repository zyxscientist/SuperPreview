//
//  TotalAsset.swift
//  SuperPreview
//
//  组件名称：总资产卡片
//  简介：展示总资产、总盈亏及资产趋势等汇总信息。
//  用于：交易聚合 Demo 的页面顶部资产总览。
//

import SwiftUI

struct TotalAsset: View {
    @Environment(\.marketColorReversed) private var marketColorReversed
    let currency: String
    let totalAmount: String
    let totalProfitLoss: String
    let isDataAvailable: Bool

    private let numberVisibilityBinding: Binding<Bool>?
    @State private var localIsNumberHidden: Bool
    @Environment(\.demoLanguage) private var language

    init(
        currency: String = "USD",
        totalAmount: String = "9,123,090.12",
        totalProfitLoss: String = "+9,123,090.12",
        isDataAvailable: Bool = true,
        isNumberHidden: Bool = false
    ) {
        self.currency = currency
        self.totalAmount = totalAmount
        self.totalProfitLoss = totalProfitLoss
        self.isDataAvailable = isDataAvailable
        numberVisibilityBinding = nil
        _localIsNumberHidden = State(initialValue: isNumberHidden)
    }

    init(
        currency: String = "USD",
        totalAmount: String = "9,123,090.12",
        totalProfitLoss: String = "+9,123,090.12",
        isDataAvailable: Bool = true,
        isNumberHidden: Binding<Bool>
    ) {
        self.currency = currency
        self.totalAmount = totalAmount
        self.totalProfitLoss = totalProfitLoss
        self.isDataAvailable = isDataAvailable
        numberVisibilityBinding = isNumberHidden
        _localIsNumberHidden = State(initialValue: isNumberHidden.wrappedValue)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            title

            HStack(alignment: .bottom, spacing: 0) {
                AssetAmountText(numberIsHidden ? "***" : displayedTotalAmount)
                    .foregroundColor(Color("color-text1"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(minWidth: 0, maxWidth: 230, minHeight: 40, maxHeight: 40, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if !numberIsHidden && isDataAvailable {
                    AssetChart()
                }
            }
            .frame(maxWidth: .infinity, minHeight: 40, maxHeight: 40, alignment: .leading)

            totalProfitLossRow
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, minHeight: 100, maxHeight: 100, alignment: .topLeading)
        .background(Color("color-base1"))
    }

    private var title: some View {
        HStack(spacing: 2) {
            Button {
                toggleNumberVisibility()
            } label: {
                Image(numberIsHidden ? "total_asset_hide_number" : "total_asset_show_number")
                    .resizable()
                    .frame(width: 16, height: 16)
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel(language.text(numberIsHidden ? .showAssetValues : .hideAssetValues))

            Text(language.text(.totalAssets))
            Text("·")
            Text(currency)

            Image("total_asset_currency_chevron")
                .resizable()
                .frame(width: 16, height: 16)
                .accessibilityHidden(true)
        }
        .font(.custom("PlusJakartaSans-Regular", size: 14, relativeTo: .subheadline))
        .foregroundColor(Color("color-text-60"))
        .frame(height: 20)
        .accessibilityElement(children: .contain)
    }

    private var totalProfitLossRow: some View {
        HStack(spacing: 8) {
            Text(language.text(.totalProfitLoss))
                .font(.custom("PlusJakartaSans-Medium", size: 16, relativeTo: .body))
                .foregroundColor(Color("color-text1"))

            Text(numberIsHidden ? "***" : displayedTotalProfitLoss)
                .font(.custom("PlusJakartaSans-Medium", size: 16, relativeTo: .body))
                .foregroundColor(totalProfitLossColor)
        }
        .frame(maxWidth: .infinity, minHeight: 24, maxHeight: 24, alignment: .leading)
        .lineLimit(1)
    }

    private var numberIsHidden: Bool {
        numberVisibilityBinding?.wrappedValue ?? localIsNumberHidden
    }

    private var displayedTotalAmount: String {
        isDataAvailable ? totalAmount : "--"
    }

    private var displayedTotalProfitLoss: String {
        isDataAvailable ? totalProfitLoss : "--"
    }

    private var totalProfitLossColor: Color {
        guard isDataAvailable else { return Color("color-text1") }
        guard !numberIsHidden else { return Color("color-text1") }
        return totalProfitLoss.hasPrefix("-")
            ? MarketColor.resolve("color-green", reversed: marketColorReversed)
            : MarketColor.resolve("color-utility2-red", reversed: marketColorReversed)
    }

    private func toggleNumberVisibility() {
        if let numberVisibilityBinding {
            numberVisibilityBinding.wrappedValue.toggle()
        } else {
            localIsNumberHidden.toggle()
        }
    }
}

struct TotalAsset_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            TotalAsset()
                .previewDisplayName("Light · Visible")

            TotalAsset(isNumberHidden: true)
                .previewDisplayName("Light · Hidden")

            TotalAsset()
                .preferredColorScheme(.dark)
                .previewDisplayName("Dark · Visible")

            TotalAsset(isNumberHidden: true)
                .preferredColorScheme(.dark)
                .previewDisplayName("Dark · Hidden")
        }
        .previewLayout(.fixed(width: 402, height: 100))
    }
}
