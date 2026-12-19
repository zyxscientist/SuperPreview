//
//  TodayOrdersPageView.swift
//  SuperPreview
//
//  组件名称：今日订单页面 Demo
//  简介：集中展示当日订单，支持展开订单详情和执行订单操作。
//  用于：交易聚合 Demo 的今日订单入口。
//

import SwiftUI

/// A standalone today's-orders page launched from the trade aggregation quick menu.
///
/// The page owns the single expanded row so expanding one order collapses the
/// previous order, matching the interaction used by the order form.
struct TodayOrdersPageView: View {
    let orders: [StockOrderTodayOrderItem]
    let onOrderAction: (StockOrderTodayOrderItem, StockOrderTodayOrderAction) -> Void
    let showsNavbar: Bool
    let onBack: (() -> Void)?
    let navigationBackSwipePolicy: NavigationBackSwipePolicy?
    let bottomContentInset: CGFloat
    let duoWidth: CGFloat?
    let isSearching: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.demoLanguage) private var language
    @Environment(\.dismiss) private var dismiss
    @State private var expandedOrderID: StockOrderTodayOrderItem.ID?
    @State private var statusFilter: StockOrderTodayOrderStatus?

    init(
        orders: [StockOrderTodayOrderItem],
        onOrderAction: @escaping (
            StockOrderTodayOrderItem,
            StockOrderTodayOrderAction
        ) -> Void = { _, _ in },
        showsNavbar: Bool = true,
        onBack: (() -> Void)? = nil,
        navigationBackSwipePolicy: NavigationBackSwipePolicy? = .system,
        bottomContentInset: CGFloat = 0,
        duoWidth: CGFloat? = nil,
        isSearching: Bool = false
    ) {
        self.orders = orders
        self.onOrderAction = onOrderAction
        self.showsNavbar = showsNavbar
        self.onBack = onBack
        self.navigationBackSwipePolicy = navigationBackSwipePolicy
        self.bottomContentInset = bottomContentInset
        self.duoWidth = duoWidth
        self.isSearching = isSearching
    }

    private var columns: StockOrderTableColumns {
        duoWidth.map(StockOrderTableColumns.fitting) ?? .standard
    }

    private var visibleOrders: [StockOrderTodayOrderItem] {
        guard let statusFilter else { return orders }
        return orders.filter { $0.status == statusFilter }
    }

    var body: some View {
        let displayed = visibleOrders
        VStack(spacing: 0) {
            if showsNavbar {
                StockOrderNavbar(
                    accountTitle: language.text(.todayOrders),
                    showsDebugButton: false,
                    onBack: handleBack
                )
                .accessibilityIdentifier("todayOrders.navbar")
            }

            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                    Section {
                        if displayed.isEmpty {
                            emptyState
                        } else {
                            ForEach(displayed) { order in
                                orderRow(order)
                            }
                        }
                    } header: {
                        StockOrderTableHeader(
                            columns: columns,
                            statuses: Set(orders.map(\.status)),
                            filter: duoWidth == nil ? nil : $statusFilter
                        )
                        .frame(width: duoWidth ?? 402, height: 32)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color("color-base1"))
                        .accessibilityIdentifier("todayOrders.header")
                    }
                    Color.clear
                        .frame(height: bottomContentInset)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .onChange(of: displayed.map(\.id)) { _, ids in
                if let expandedOrderID, !ids.contains(expandedOrderID) {
                    self.expandedOrderID = nil
                }
            }
            .modifier(DuoOrderScrollObserver())
            .accessibilityIdentifier("todayOrders.scroll")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color("color-base1"))
        .toolbar(.hidden, for: .navigationBar)
        .modifier(TodayOrdersNavigationBackSwipeModifier(policy: navigationBackSwipePolicy))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("todayOrders.page")
    }

    private func handleBack() {
        if let onBack {
            onBack()
        } else {
            dismiss()
        }
    }

    private func orderRow(_ order: StockOrderTodayOrderItem) -> some View {
        StockOrderTodayOrder(
            isActionGroupExpanded: orderExpansionBinding(for: order.id),
            side: order.side,
            status: order.status,
            productName: order.productName,
            symbol: order.symbol,
            price: order.price,
            quantity: order.quantity,
            filledQuantity: order.filledQuantity,
            tag: order.tag,
            showsStatusIcon: order.showsStatusIcon,
            actions: order.actions,
            columns: columns
        ) { action in
            onOrderAction(order, action)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("todayOrders.order.\(order.id)")
    }

    private var emptyState: some View {
        let noResults = isSearching || statusFilter != nil
        return VStack(spacing: 12) {
            Image(noResults ? "stock_order_no_result" : "empty_portfolio")
                .resizable()
                .scaledToFit()
                .frame(width: noResults ? 130 : 64, height: noResults ? 80 : 56)
                .accessibilityHidden(true)

            Text(language.text(noResults ? .noSearchResult : .noTodayOrders))
                .modifier(CustomFontModifier(size: 14, font: .regular, lineHeight: 20))
                .foregroundColor(Color("color-text-60"))
        }
        .frame(maxWidth: .infinity, minHeight: 180, maxHeight: 180)
        .accessibilityIdentifier("todayOrders.empty")
    }

    private func orderExpansionBinding(
        for id: StockOrderTodayOrderItem.ID
    ) -> Binding<Bool> {
        Binding(
            get: { expandedOrderID == id },
            set: { isExpanded in
                withAnimation(SubAssetCardMotion.expansion(reduceMotion: reduceMotion)) {
                    expandedOrderID = isExpanded ? id : nil
                }
            }
        )
    }
}

private struct TodayOrdersNavigationBackSwipeModifier: ViewModifier {
    let policy: NavigationBackSwipePolicy?

    @ViewBuilder
    func body(content: Content) -> some View {
        if let policy {
            content.navigationBackSwipe(policy)
        } else {
            content
        }
    }
}

struct TodayOrdersPageView_Previews: PreviewProvider {
    static var previews: some View {
        TodayOrdersPageView(
            orders: StockOrderDemoViewModel.makeDemoTodayOrders(language: .simplifiedChinese)
        )
        .environment(\.demoLanguage, .simplifiedChinese)
        .previewLayout(.fixed(width: 402, height: 874))
    }
}
