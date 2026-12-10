//
//  VirtualAssetsQuickMenu.swift
//  SuperPreview
//
//  组件名称：虚拟资产快捷菜单
//  简介：提供虚拟资产转账、记录和其他管理操作的快捷入口。
//  用于：交易聚合 Demo 的虚拟资产页面。
//

import SwiftUI

struct VirtualAssetsQuickMenu: View {
    let itemHeight: CGFloat
    let onTrade: () -> Void
    let onTodayOrders: () -> Void
    let onInternalTransfer: () -> Void
    let onFundRecords: () -> Void
    let onMore: () -> Void
    @Environment(\.demoLanguage) private var language

    init(
        itemHeight: CGFloat = 74,
        onTrade: @escaping () -> Void = {},
        onTodayOrders: @escaping () -> Void = {},
        onInternalTransfer: @escaping () -> Void = {},
        onFundRecords: @escaping () -> Void = {},
        onMore: @escaping () -> Void = {}
    ) {
        self.itemHeight = itemHeight
        self.onTrade = onTrade
        self.onTodayOrders = onTodayOrders
        self.onInternalTransfer = onInternalTransfer
        self.onFundRecords = onFundRecords
        self.onMore = onMore
    }

    var body: some View {
        AssetQuickMenu(
            items: [
                AssetQuickMenuItem(
                    title: language.text(.trade),
                    imageName: "stock_trade_outline",
                    action: onTrade
                ),
                AssetQuickMenuItem(
                    title: language.text(.tradeQuickMenuTodayOrders),
                    imageName: "today_order_outline",
                    action: onTodayOrders
                ),
                AssetQuickMenuItem(
                    title: language.text(.internalTransfer),
                    imageName: "internal_transfer",
                    accessibilityLabel: language.accessibilityText(.internalTransfer),
                    action: onInternalTransfer
                ),
                AssetQuickMenuItem(
                    title: language.text(.cashHistory),
                    imageName: "fund_record",
                    action: onFundRecords
                ),
                AssetQuickMenuItem(
                    title: language.text(.more),
                    imageName: "more_outline",
                    action: onMore
                )
            ],
            itemHeight: itemHeight
        )
    }
}

struct VirtualAssetsQuickMenu_Previews: PreviewProvider {
    static var previews: some View {
        VirtualAssetsQuickMenu()
            .previewLayout(.fixed(width: 402, height: 74))
            .previewDisplayName("Virtual Assets Quick Menu")
    }
}
