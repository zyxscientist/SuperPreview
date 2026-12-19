//  Shared presentation for Duo stock-order sheets.
import SwiftUI

enum DuoOrderSearchTarget { case quote, ticket }

enum DuoOrderModal: Equatable {
    case search(DuoOrderSearchTarget)
    case settings, orderType, effectPeriod, coupon
    case confirmation(StockOrderConfirmationSide)

    var isSearch: Bool {
        if case .search = self { return true }
        return false
    }

    var usesActionCards: Bool { self == .orderType || self == .effectPeriod }

    var handleID: String {
        switch self {
        case .search: "stockOrder.duo.search.handle"
        case .settings: "stockOrder.duo.settings.handle"
        case .confirmation: "stockOrder.duo.confirmation.handle"
        case .coupon: "stockOrder.duo.couponSheet.handle"
        case .orderType: "stockOrder.duo.orderType.handle"
        case .effectPeriod: "stockOrder.duo.effectPeriod.handle"
        }
    }
}

/// The backdrop lives in the viewport. Only the card moves, and only the
/// order-specific cards track the movable divider and the status rail.
struct DuoOrderSheetHost<Sheet: View>: View {
    let destination: DuoOrderModal?
    let ticketWidth: CGFloat
    let close: () -> Void
    @ViewBuilder let sheet: (DuoOrderModal, Bool) -> Sheet

    @Environment(\.duoOrderLayout) private var layout
    @Environment(\.demoLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState(resetTransaction: Transaction(animation: .smooth(duration: 0.23)))
    private var drag: CGFloat = 0
    @State private var compact = false

    private var rail: CGFloat { layout.usesRail ? DuoPosture.paneControlsWidth : 0 }
    private let compactHeight: CGFloat = 366

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                if let destination {
                    backdrop(destination)
                        .transition(.opacity)
                    panel(destination, size: proxy.size)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom))
                        // Keep the outgoing card above its fading backdrop.
                        .zIndex(1)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .animation(.easeInOut(duration: reduceMotion ? 0.15 : 0.27), value: destination)
        }
        .allowsHitTesting(destination != nil)
        .onChange(of: destination) { _, current in
            if current == nil { compact = false }
        }
        .environment(\.duoPosture, layout == .folded ? .foldedPortrait : .unfoldedLandscape)
    }

    @ViewBuilder
    private func backdrop(_ destination: DuoOrderModal) -> some View {
        if destination.isSearch && layout == .folded {
            Color("color-base1")
                .ignoresSafeArea()
                .overlay(alignment: .topTrailing) {
                    DuoOrderRail(controls: .init(
                        closing: false, back: close, settings: {}, refresh: {}, showsTools: false
                    ))
                    .frame(width: rail)
                }
        } else {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture(perform: close)
                .accessibilityElement()
                .accessibilityLabel(language.text(.cancel))
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier(destination.isSearch ? "stockOrder.duo.search.dimming" : "stockOrder.duo.sheet.dimming")
        }
    }

    private func panel(_ destination: DuoOrderModal, size: CGSize) -> some View {
        let search = destination.isSearch
        let inset: CGFloat = layout == .portrait ? 84 : 8
        let available = max(0, size.height - inset)
        let width = search
            ? min(653, size.width - (layout == .folded ? rail : 0))
            : min(layout.usesRail ? 366 : 653, ticketWidth - 16)
        let center = search
            ? (layout == .folded ? width / 2 : size.width / 2)
            : size.width - rail - ticketWidth / 2
        let isCoupon = destination == .coupon
        // Dragging a coupon first changes its height. Only the distance past
        // the compact stop moves the bottom edge off screen.
        let minimum = min(available, compactHeight)
        let requested = (compact ? minimum : available) - drag
        let height = isCoupon ? min(available, max(minimum, requested)) : available
        let offset = max(0, isCoupon ? minimum - requested : drag)
        let radius: CGFloat = destination.usesActionCards ? 0 : StockOrderConfirmationSheetLayout.duoCornerRadius

        return VStack(spacing: 0) {
            sheet(destination, compact && drag >= 0)
                .frame(height: isCoupon || search ? height : nil)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: radius, topTrailingRadius: radius))
                .overlay(alignment: .top) {
                    handle(destination, available: available)
                }
                .accessibilityAction(.escape, close)
            if destination.usesActionCards {
                // Keep the empty strip outside the cancel button's hit area.
                Color.clear.frame(height: StockOrderConfirmationSheetLayout.duoBottomPadding)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .frame(width: max(0, width))
        .frame(maxHeight: available, alignment: .bottom)
        .offset(x: center - size.width / 2, y: offset)
    }

    private func handle(_ destination: DuoOrderModal, available: CGFloat) -> some View {
        let isCoupon = destination == .coupon
        return Color.clear
            .frame(height: StockOrderConfirmationSheetLayout.handleAreaHeight)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 4, coordinateSpace: .global)
                    .updating($drag) { value, drag, _ in drag = value.translation.height }
                    .onEnded { value in
                        let distance = value.translation.height
                        let projected = value.predictedEndTranslation.height
                        if isCoupon && !compact && available > compactHeight {
                            if distance > available - compactHeight + 100 {
                                close()
                            } else if distance > 70 || projected > 140 {
                                setCompact(true)
                            }
                        } else if isCoupon && compact && (distance < -50 || projected < -120) {
                            setCompact(false)
                        } else if distance > 100 || projected > 160 {
                            close()
                        }
                    }
            )
            .onTapGesture {
                if isCoupon { setCompact(!compact) }
            }
            .accessibilityElement()
            .accessibilityIdentifier(destination.handleID)
            .accessibilityLabel(language.text(isCoupon ? (compact ? .expand : .collapse) : .cancel))
            .accessibilityValue(isCoupon ? language.text(compact ? .collapsed : .expanded) : "")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                if isCoupon { setCompact(!compact) } else { close() }
            }
    }

    private func setCompact(_ compact: Bool) {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.28)) {
            self.compact = compact
        }
    }
}

struct DuoStockOrderTypeSheet: View {
    @ObservedObject var model: StockOrderDemoViewModel

    let close: () -> Void

    var body: some View {
        StockOrderOrderTypeCards(
            supportedOrderTypes: model.profile.supportedOrderTypes,
            titleHeight: 48,
            titleColor: Color("color-text2"),
            select: { option in
                model.orderType = option.orderType
                close()
            },
            dismiss: close
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockOrder.orderTypeActionSheet")
    }
}

struct DuoStockConfirmationSheet: View {
    @ObservedObject var model: StockOrderDemoViewModel
    let side: StockOrderConfirmationSide
    let coupon: String?
    let onCancel: () -> Void
    let onConfirm: () -> Void

    @Environment(\.demoLanguage) private var language

    var body: some View {
        let order = confirmationData
        let height = StockOrderConfirmationSheetLayout.duoHeight(rowCount: order.rows.count)

        StockOrderConfirmationSheet(
            data: order,
            isDuo: true,
            onCancel: onCancel,
            onConfirm: onConfirm
        )
        .frame(maxHeight: height)
    }

    private var confirmationData: StockOrderConfirmationData {
        let order = model.confirmationData(for: side, language: language)
        var rows = order.rows.map { row in
            switch row.id {
            case "orderType":
                let title = language.orderSheetText("订单类型", "訂單類型", "Order type")
                return StockOrderConfirmationRow(id: row.id, label: title, value: row.value)
            case "triggerPrice":
                return StockOrderConfirmationRow(
                    id: row.id, label: row.label, value: model.duoBidPrice ?? row.value
                )
            case "quantity":
                guard let quantity = Int(row.value) else { return row }
                let value = quantity.formatted(.number.locale(Locale(identifier: "en_US")))
                return StockOrderConfirmationRow(id: row.id, label: row.label, value: value)
            default:
                return row
            }
        }
        if let coupon {
            let cashback = language.orderSheetText("返现", "返現", "Cashback")
            rows.append(.init(id: "coupon", label: language.tradingCouponTitle, value: "\(cashback) \(coupon)"))
        }
        return StockOrderConfirmationData(estimatedAmount: order.estimatedAmount, rows: rows, warning: order.warning)
    }
}

/// The mock coupons have the same value but distinct identities.
struct DuoTradingCoupon {
    let index: Int
    let amount = "HKD 100"
}

struct DuoStockCouponSheet: View {
    @Binding var coupon: DuoTradingCoupon?

    @Environment(\.demoLanguage) private var language
    let compact: Bool
    let close: () -> Void

    private var groups: [[Int]] {
        compact ? [[coupon?.index ?? 0]] : [[0, 1], [2, 3, 4]]
    }

    var body: some View {
        VStack(spacing: 0) {
            StockOrderSheetHandle()

            Text(language.tradingCouponTitle)
                .modifier(CustomFontModifier(size: 18, font: .medium, lineHeight: 28))
                .foregroundStyle(Color("color-text1"))
                .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("stockOrder.duo.couponSheet.title")

            ScrollView {
                VStack(spacing: 20) {
                    ForEach(groups, id: \.self) { group in
                        couponGroup(group)
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollBounceBehavior(.basedOnSize)

            Button {
                coupon = nil
                close()
            } label: {
                Text(language.orderSheetText("不使用交易现金券", "不使用交易現金券", "Don't use a trading coupon"))
                    .modifier(CustomFontModifier(size: 14, font: .regular, lineHeight: 20))
                    .foregroundStyle(Color("color-blue1"))
                    .frame(maxWidth: .infinity, minHeight: 60)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("stockOrder.duo.couponSheet.none")
        }
        .background(Color("color-base1"))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockOrder.duo.couponSheet")
    }

    private func couponGroup(_ group: [Int]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(language.orderSheetText("2025.12.12 到期", "2025.12.12 到期", "Expires Dec 12, 2025"))
                .modifier(CustomFontModifier(size: 12, font: .regular, lineHeight: 16))
                .foregroundStyle(Color("color-text2"))
                .frame(minHeight: 16)

            VStack(spacing: 16) {
                ForEach(group, id: \.self) { index in
                    DuoTradingCouponCard(index: index, isSelected: coupon?.index == index) {
                        coupon = DuoTradingCoupon(index: index)
                        close()
                    }
                }
            }
        }
    }
}

private struct DuoTradingCouponCard: View {
    let index: Int
    let isSelected: Bool
    let onSelect: () -> Void

    @Environment(\.demoLanguage) private var language
    @Environment(\.duoOrderLayout) private var layout
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onSelect) {
                HStack(spacing: 12) {
                    couponIcon
                    couponValue
                    selectionMark
                }
                .padding(.vertical, 16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityIdentifier("stockOrder.duo.couponSheet.option.\(index)")

            instructions
                .overlay(alignment: .top) {
                    Image(layout.usesRail ? "DuoCouponSeparator" : "DuoCouponSeparatorWide")
                        .renderingMode(.template)
                        .resizable()
                        .foregroundStyle(.primary)
                        .frame(height: 1)
                        .accessibilityHidden(true)
                }
        }
        .padding(.horizontal, 12)
        .background(Color("color-grayscale1"), in: RoundedRectangle(cornerRadius: 10))
    }

    // The artwork is a stack of Figma vector layers with a localized ribbon.
    private var couponIcon: some View {
        ZStack {
            Image("DuoCouponBase")
            Image("DuoCouponCash").offset(x: 1.33, y: -3.69)
            Image("DuoCouponHighlight").offset(x: 1.33, y: -4.69)
            Image("DuoCouponLabel")
        }
        .frame(width: 40, height: 40)
        .overlay(alignment: .bottom) {
            Text(language.orderSheetText("现金券", "現金券", "Cash"))
                .font(.custom(CustomFontModifier.CustomFont.regular.rawValue, fixedSize: 7))
                .foregroundStyle(Color("color-neutral-contrary2"))
                .frame(height: 8)
                .padding(.bottom, 2)
        }
        .accessibilityHidden(true)
    }

    private var couponValue: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .bottom, spacing: 4) {
                Text("100")
                    .modifier(CustomFontModifier(size: 24, font: .medium, lineHeight: 28))
                    .frame(height: 28)
                Text("HKD")
                    .modifier(CustomFontModifier(size: 12, font: .medium, lineHeight: 16))
                    .frame(height: 16)
                    .padding(.bottom, 2)
            }
            .foregroundStyle(Color("color-red"))
            Text(language.tradingCouponTitle)
                .modifier(CustomFontModifier(size: 14, font: .medium, lineHeight: 20))
                .foregroundStyle(Color("color-text1"))
                .frame(minHeight: 20)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var selectionMark: some View {
        Group {
            if isSelected {
                Image("DuoCouponSelected")
                    .renderingMode(.template)
                    .foregroundStyle(Color("color-text1"))
            } else {
                Circle()
                    .strokeBorder(Color("color-text2"), lineWidth: 1.6)
                    .frame(width: 20, height: 20)
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }

    private var instructions: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                isExpanded.toggle()
            } label: {
                HStack(spacing: 12) {
                    Text(language.orderSheetText("使用说明", "使用說明", "How to use"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image("DuoCouponChevron")
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 40)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(language.text(isExpanded ? .expanded : .collapsed))
            .accessibilityIdentifier("stockOrder.duo.couponSheet.details.\(index)")

            if isExpanded {
                Text(language.orderSheetText(
                    "选择现金券后，可在订单确认页查看返现金额。",
                    "選擇現金券後，可在訂單確認頁查看返現金額。",
                    "Select a coupon to see the cashback amount on the order confirmation screen."
                ))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 12)
            }
        }
        .modifier(CustomFontModifier(size: 12, font: .regular, lineHeight: 16))
        .foregroundStyle(Color("color-text2"))
    }
}

private extension DemoLanguage {
    var tradingCouponTitle: String {
        orderSheetText("交易现金券", "交易現金券", "Trading coupon")
    }

    func orderSheetText(_ simplified: String, _ traditional: String, _ english: String) -> String {
        switch self {
        case .simplifiedChinese: simplified
        case .traditionalChinese: traditional
        case .english: english
        }
    }
}
