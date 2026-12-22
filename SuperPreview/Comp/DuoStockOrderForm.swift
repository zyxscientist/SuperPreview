//
//  DuoStockOrderForm.swift
//  SuperPreview
//
//  组件名称：Duo 普通下单表单
//  简介：按面板宽度排列标的、盘口、下单参数和可用数量。
//

import SwiftUI

extension EnvironmentValues {
    /// Only the Duo order pane stretches the value column to its trailing inset.
    @Entry var isDuoStockOrderForm = false
}

struct DuoStockOrderForm: View {
    @ObservedObject var model: StockOrderDemoViewModel
    let hasSeparateQuote: Bool
    let amendmentSide: StockOrderConfirmationSide?
    let coupon: String?
    @Binding var modal: DuoOrderModal?

    @Environment(\.demoLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var focusedInput: StockOrderFormInputFocus?
    @State private var isPriceTargetMenuPresented = false

    private var isAmending: Bool { amendmentSide != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            StockOrderSymbolInput(
                symbol: model.selection,
                isChartExpanded: $model.isChartExpanded,
                showsQuoteSummary: !hasSeparateQuote,
                allowsSymbolChange: !isAmending,
                onSearchRequested: { modal = .search(.ticket) },
                onClearSelection: clearSelection
            )
            .simultaneousGesture(TapGesture().onEnded { dismissInput() })

            if !hasSeparateQuote, model.showsOrderBook, let depth = model.profile.orderBookDepth {
                StockOrderBook(
                    depth: depth,
                    distribution: model.profile.orderBookDistribution,
                    bidLevels: model.duoLevels(model.profile.bidLevels),
                    askLevels: model.duoLevels(model.profile.askLevels),
                    isExpanded: $model.isOrderBookExpanded
                )
                .simultaneousGesture(TapGesture().onEnded { dismissInput() })
            }

            // Only the split-view buy amendment omits the original order type.
            if !(hasSeparateQuote && amendmentSide == .buy) {
                StockOrderOrderTypeInput(
                    selection: $model.orderType,
                    supportedOrderTypes: model.profile.supportedOrderTypes,
                    presentsSelectionSheet: false,
                    onSelectionRequested: { modal = .orderType }
                )
            }

            if !model.isMarketOrder {
                StockOrderPriceInput(
                    price: editablePrice,
                    priceTarget: $model.priceTarget,
                    focusedInput: $focusedInput,
                    isTargetMenuPresented: $isPriceTargetMenuPresented,
                    currentPrice: model.currentPrice,
                    supportedPriceTargets: model.selection == nil ? [.specifiedPrice] : model.profile.supportedPriceTargets,
                    areNudgeButtonsEnabled: model.selection != nil,
                    onDecrease: decreasePrice,
                    onIncrease: model.increasePrice
                )
            }

            StockOrderQuantityInput(
                quantity: $model.quantity,
                quickInputColumns: model.profile.duoQuickInputs(language: language),
                focusedInput: $focusedInput,
                inputMode: quantityInputMode,
                areNudgeButtonsEnabled: model.selection != nil,
                showsQuickInputValues: model.selection != nil,
                onDecrease: model.decreaseQuantity,
                onIncrease: model.increaseQuantity,
                onQuickInput: { _ in dismissInput() }
            )
            .id(model.selection?.id)
            .simultaneousGesture(TapGesture().onEnded { isPriceTargetMenuPresented = false })

            amountRow

            StockOrderEffectPeriodInput(
                selection: $model.effectPeriod,
                presentsSelectionSheet: false,
                onSelectionRequested: { modal = .effectPeriod }
            )

            StockOrderQuantityAvailability(
                quantity: $model.quantity,
                cashPurchasable: model.profile.cashPurchasable,
                maximumPurchasable: model.profile.maximumPurchasable,
                positionSellable: model.profile.positionSellable,
                onSelect: { _ in dismissInput() }
            )
            .disabled(model.selection == nil)
            .padding(.vertical, 8)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Color("color-base1").onTapGesture(perform: dismissInput))
        .environment(\.isDuoStockOrderForm, true)
        .onSubmit(dismissInput)
        .toolbar {
            if focusedInput != nil {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(language.text(.done), action: dismissInput)
                        .accessibilityIdentifier("stockOrder.duo.keyboard.done")
                }
            }
        }
        // Settings and confirmation can open outside the form while a price
        // field is still focused. Never leave its keyboard behind a sheet.
        .onChange(of: modal) { _, sheet in
            if sheet != nil { dismissInput() }
        }
        .onChange(of: model.selection) { _, _ in dismissInput() }
        .onChange(of: model.orderType) { _, _ in
            dismissInput()
            if model.isMarketOrder { model.priceTarget = .specifiedPrice }
        }
        .onChange(of: model.priceTarget) { _, target in model.updateDuoPriceTarget(target) }
        .onDisappear(perform: dismissInput)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockOrder.duo.form")
    }

    private var amountRow: some View {
        HStack(spacing: 0) {
            StockOrderAmountField(
                price: model.price,
                quantity: model.quantity,
                currencyCode: model.profile.currencyCode,
                orderType: model.orderType,
                usesMargin: isAmending && model.profile.usesMargin && !model.isMarketOrder,
                hasSymbol: model.selection != nil
            )
            .onTapGesture(perform: dismissInput)

            if !isAmending {
                Button {
                    modal = .coupon
                } label: {
                    Text(coupon ?? couponTitle)
                        .modifier(CustomFontModifier(size: 12, font: .regular, lineHeight: 16))
                        .foregroundStyle(Color("color-blue1"))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(minWidth: 44, maxWidth: 96, minHeight: 44, alignment: .trailing)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(couponTitle)
                .accessibilityValue(coupon ?? "")
                .accessibilityIdentifier("stockOrder.duo.coupon")
                .padding(.trailing, 16)
            }
        }
    }

    private var couponTitle: String {
        switch language {
        case .simplifiedChinese: "交易现金券"
        case .traditionalChinese: "交易現金券"
        case .english: "Trading coupon"
        }
    }

    private var quantityInputMode: StockOrderQuantityInputMode {
        switch model.profile.quantityInputMode {
        case .wholeNumber:
            return .wholeNumber
        case let .decimal(maxFractionDigits, _):
            return .decimal(
                maxFractionDigits: maxFractionDigits,
                placeholder: String(format: language.text(.minimumQuantity), "0.00001")
            )
        }
    }

    // Programmatic quotes update the model directly. Manual edits leave tracking
    // mode so a later refresh can't overwrite the user's limit price.
    private var editablePrice: Binding<String> {
        Binding(
            get: { model.price },
            set: { value in
                guard model.price != value else { return }
                if model.priceTarget != .specifiedPrice { model.priceTarget = .specifiedPrice }
                model.price = value
            }
        )
    }

    private func decreasePrice() {
        let value = Decimal(string: model.price, locale: .duoOrderNumbers) ?? model.currentPrice
        guard let value, value > model.profile.priceStep else { return }
        model.decreasePrice()
    }

    private func clearSelection() {
        dismissInput()
        HapticManager.instance.impactHaptic(type: .medium)
        withAnimation(StockOrderMotion.expansion(reduceMotion: reduceMotion)) {
            model.selection = nil
        }
    }

    private func dismissInput() {
        focusedInput = nil
        isPriceTargetMenuPresented = false
    }
}

private extension Locale {
    static let duoOrderNumbers = Locale(identifier: "en_US_POSIX")
}

extension StockOrderDemoViewModel {
    // Each market fixture has a single reference stock. Keep its depth, volumes
    // and spread, but center its prices on the selected stock's quote.
    fileprivate func duoLevels(_ levels: [StockOrderBookLevel]) -> [StockOrderBookLevel] {
        guard let currentPrice, let reference = profile.currentPrice, currentPrice != reference else {
            return levels
        }
        let delta = currentPrice - reference
        let digits = profile.priceFractionDigits
        let style = Decimal.FormatStyle.number.locale(.duoOrderNumbers)
            .grouping(.never).precision(.fractionLength(digits))
        return levels.compactMap { level in
            guard let base = Decimal(string: level.price, locale: .duoOrderNumbers),
                  base + delta > 0 else { return nil }
            return StockOrderBookLevel(
                id: level.id,
                price: (base + delta).formatted(style),
                quantity: level.quantity,
                brokerCount: level.brokerCount,
                volumeFraction: level.volumeFraction
            )
        }
    }

    var duoBidPrice: String? { duoLevels(profile.bidLevels).first?.price }

    func updateDuoPriceTarget(_ target: StockOrderPriceTarget) {
        guard selection != nil, !isMarketOrder else { return }
        switch target {
        case .specifiedPrice, .marketPrice:
            updatePriceTarget(target)
        case .bidOne:
            if let duoBidPrice { price = duoBidPrice }
        case .askOne:
            if let ask = duoLevels(profile.askLevels).first { price = ask.price }
        }
    }
}

private extension StockOrderDemoProfile {
    /// Use the same balances as the availability buttons, including fractional
    /// crypto units. The phone demo's fixed full-position samples are HK-only.
    func duoQuickInputs(language: DemoLanguage) -> [StockOrderQuantityQuickInputColumn] {
        let digits = quantityInputMode.maxFractionDigits ?? 0
        let style = Decimal.FormatStyle.number.locale(Locale(identifier: "en_US"))
            .precision(.fractionLength(digits))

        func column(
            _ key: DemoCopyKey,
            id: StockOrderQuantityAvailabilitySelection,
            value: StockOrderQuantityAvailabilityValue
        ) -> StockOrderQuantityQuickInputColumn {
            let available = Decimal(string: value.inputValue, locale: .duoOrderNumbers) ?? 0
            return StockOrderQuantityQuickInputColumn(
                id: id.rawValue,
                title: language.text(key),
                tone: id == .positionSellable ? .sell : .buy,
                options: (1...4).map { divisor in
                    let quantity = available / Decimal(divisor)
                    return StockOrderQuantityQuickInputItem(
                        fractionLabel: divisor == 1 ? language.text(.fullPosition) : "1/\(divisor)",
                        displayQuantity: quantity.formatted(style),
                        inputValue: quantity.formatted(style.grouping(.never))
                    )
                }
            )
        }

        var result = [column(.cashPurchasable, id: .cashPurchasable, value: cashPurchasable)]
        if let maximumPurchasable {
            result.append(column(.maximumPurchasable, id: .maximumPurchasable, value: maximumPurchasable))
        }
        result.append(column(.positionSellable, id: .positionSellable, value: positionSellable))
        return result
    }
}
