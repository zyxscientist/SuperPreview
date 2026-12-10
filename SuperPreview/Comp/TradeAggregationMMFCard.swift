//
//  TradeAggregationMMFCard.swift
//  SuperPreview
//
//  组件名称：闲钱理财入口卡片
//  简介：展示闲钱理财的收益说明和申购入口。
//  用于：交易聚合页的总资产下方。
//

import SwiftUI

private enum TradeAggregationMMFCardStyle {
    static let surface = Color(red: 1, green: 208 / 255, blue: 50 / 255).opacity(0.2)
    static let cornerRadius: CGFloat = 10
    static let logoSize = CGSize(width: 56, height: 16)
    static let actionSize = CGSize(width: 64, height: 24)
}

struct TradeAggregationMMFCard: View {
    let onSubscribe: () -> Void
    @Environment(\.demoLanguage) private var language

    init(onSubscribe: @escaping () -> Void = {}) {
        self.onSubscribe = onSubscribe
    }

    private var logoAssetName: String {
        switch language {
        case .simplifiedChinese: return "mmf_logo_zh_hans"
        case .traditionalChinese: return "mmf_logo_zh_hant"
        case .english: return "mmf_logo_en"
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(logoAssetName)
                    .resizable()
                    .scaledToFit()
                    .frame(
                        width: TradeAggregationMMFCardStyle.logoSize.width,
                        height: TradeAggregationMMFCardStyle.logoSize.height
                    )
                    .accessibilityHidden(true)

                Rectangle()
                    .fill(Color("color-separator1"))
                    .frame(width: 1, height: 16)
                    .accessibilityHidden(true)

                Text(language.text(.mmfTagline))
                    .font(.custom("PlusJakartaSans-Regular", size: 12, relativeTo: .caption))
                    .foregroundColor(Color("color-text1"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onSubscribe) {
                Text(language.text(.mmfSubscribe))
                    .font(.custom("PlusJakartaSans-Regular", size: 12, relativeTo: .caption))
                    .foregroundColor(Color("color-text1"))
                    .frame(
                        width: TradeAggregationMMFCardStyle.actionSize.width,
                        height: TradeAggregationMMFCardStyle.actionSize.height
                    )
                    .background(Color("color-base1"), in: Capsule())
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityIdentifier("trade.mmf.subscribe")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            TradeAggregationMMFCardStyle.surface,
            in: RoundedRectangle(
                cornerRadius: TradeAggregationMMFCardStyle.cornerRadius,
                style: .continuous
            )
        )
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("trade.mmf")
    }
}

struct TradeAggregationMMFCard_Previews: PreviewProvider {
    static var previews: some View {
        TradeAggregationMMFCard()
            .environment(\.demoLanguage, .simplifiedChinese)
            .previewLayout(.fixed(width: 382, height: 56))
    }
}
