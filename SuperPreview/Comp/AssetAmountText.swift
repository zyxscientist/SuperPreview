//
//  AssetAmountText.swift
//  SuperPreview
//
//  组件名称：资产大金额文本
//  简介：整数和小数可使用不同字号，共用文字基线。
//  用于：总资产和各类子资产卡片的主要金额。
//

import SwiftUI

struct AssetAmountText: View {
    let value: String
    private let integerFontSize: CGFloat
    private let fractionFontSize: CGFloat

    init(_ value: String, integerFontSize: CGFloat = 30, fractionFontSize: CGFloat = 24) {
        self.value = value
        self.integerFontSize = integerFontSize
        self.fractionFontSize = fractionFontSize
    }

    var body: some View {
        Text(attributedValue)
            .accessibilityLabel(value)
    }

    private var attributedValue: AttributedString {
        var text = AttributedString(value)
        text.font = .custom("PlusJakartaSans-Bold", size: integerFontSize, relativeTo: .largeTitle)

        // Keep the supplied formatting and apply the smaller font to the
        // decimal separator as well. Masked and unavailable values stay whole.
        if let separator = text.range(of: ".") {
            text[separator.lowerBound...].font = .custom(
                "PlusJakartaSans-Bold",
                size: fractionFontSize,
                relativeTo: .largeTitle
            )
        }

        return text
    }
}
