//
//  DemoLocalization.swift
//  SuperPreview
//
//  组件名称：Demo 多语言文案中心
//  简介：集中维护简体中文、繁体中文和英文的 Demo 界面文案。
//  用于：所有近期 Demo 的语言切换和本地化展示。
//

import SwiftUI

enum DemoLanguage: String, CaseIterable, Identifiable {
    case simplifiedChinese = "zh-Hans"
    case traditionalChinese = "zh-Hant"
    case english = "en"

    static let storageKey = "compare.demo.interfaceLanguage"

    var id: String { rawValue }

    /// Language names stay self-described so the picker is always recoverable.
    var nativeName: String {
        switch self {
        case .simplifiedChinese:
            return "简体中文"
        case .traditionalChinese:
            return "繁體中文"
        case .english:
            return "English"
        }
    }
}

/// The language selected in any of the large demo pages is shared by the
/// entire demo surface and persisted for the next launch.
final class DemoLanguageStore: ObservableObject {
    @Published var language: DemoLanguage {
        didSet {
            guard oldValue != language else { return }
            UserDefaults.standard.set(language.rawValue, forKey: DemoLanguage.storageKey)
        }
    }

    init(initialLanguage: DemoLanguage? = nil) {
        if let initialLanguage {
            language = initialLanguage
        } else {
            language = UserDefaults.standard.string(forKey: DemoLanguage.storageKey)
                .flatMap(DemoLanguage.init(rawValue:))
                ?? .simplifiedChinese
        }
    }
}

/// Appearance switches shared by the demo pages. The state intentionally lives
/// above the individual pages so every debug panel controls the same visual
/// treatment while the app is running.
final class DemoAppearanceStore: ObservableObject {
    static var isLiquidGlassUsageToggleSupported: Bool {
        if #available(iOS 27.0, *) {
            return true
        }

        return false
    }

    @Published private(set) var isReducedLiquidGlassUsageEnabled: Bool

    init() {
        isReducedLiquidGlassUsageEnabled = !Self.isLiquidGlassUsageToggleSupported
    }

    func setReducedLiquidGlassUsageEnabled(_ isEnabled: Bool) {
        isReducedLiquidGlassUsageEnabled = Self.isLiquidGlassUsageToggleSupported
            ? isEnabled
            : true
    }
}

private struct DemoLanguageKey: EnvironmentKey {
    static let defaultValue = DemoLanguage.simplifiedChinese
}

private struct MarketColorReversedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var demoLanguage: DemoLanguage {
        get { self[DemoLanguageKey.self] }
        set { self[DemoLanguageKey.self] = newValue }
    }

    var marketColorReversed: Bool {
        get { self[MarketColorReversedKey.self] }
        set { self[MarketColorReversedKey.self] = newValue }
    }
}

enum MarketColor {
    static let storageKey = "demo.marketColorReversed"

    static func resolve(_ assetName: String, reversed: Bool) -> Color {
        let pairs = [
            "color-utility-red": "color-utility-green",
            "color-utility-green": "color-utility-red",
            "color-utility2-red": "color-utility2-green",
            "color-utility2-green": "color-utility2-red",
            "color-red": "color-green",
            "color-green": "color-red",
            "color-futu-red": "color-futu-green",
            "color-futu-green": "color-futu-red"
        ]
        return Color(reversed ? (pairs[assetName] ?? assetName) : assetName)
    }
}

enum DemoCopyKey {
    case newWatchlist, newTrade, stockOrderPage, debug, done, interfaceLanguage
    case loadingDemo, loading, loadingLightMode, loadingDarkMode, simulateLoading
    case simulateToast, simulateToastQueue
    case toastOrderSubmitted, toastAddedToWatchlist, toastDeletedFromWatchlist, toastOrderCancelled
    case marketColors, redUpGreenDown, greenUpRedDown
    case reduceLiquidGlassUsage, reduceLiquidGlassUsageDetails
    case reduceLiquidGlassUsageUnavailableDetails
    case liquidGlassUsageEnabled
    case liquidGlassUsageUnavailableTitle, liquidGlassUsageUnavailableMessage
    case liquidGlassUsageUnavailableDismiss
    case navigateOnTap, navigateOnTapOn, navigateOnTapOff, tabBarFontSize
    case simulateQuoteUpdates, quoteUpdatesOn, quoteUpdatesOff, updateSpeed
    case slow, medium, fast, mixed
    case all, hkStocks, chinaAShares, usStocks, etfs, custom
    case marketConnect, rwa
    case marketIndexHangSeng, marketIndexEnterprises, marketIndexRedChips
    case marketIndexDowJones, marketIndexNasdaq, marketIndexSP500
    case marketIndexShanghai, marketIndexShenzhen, marketIndexCSI300
    case marketIndexCardMaterial, marketIndexLiquidGlass, marketIndexFrostedGlass
    case marketIndexFrostedThickness
    case marketIndexMaterialUltraThin, marketIndexMaterialThin, marketIndexMaterialRegular
    case marketIndexMaterialThick, marketIndexMaterialUltraThick
    case marketCryptoBitcoin, marketCryptoEthereum, marketCryptoSolana
    case crypto24hRankings, cryptoMarketCap, cryptoGainers, cryptoLosers, cryptoTurnover
    case marketGlobeAccessibility, exportMarketGlobeParameters, showShaderOnly, hideIndices
    case marketGlobeExportFailedTitle, marketGlobeExportFailedMessage
    case marketBreadthDistribution, marketBreadthUpdatedFormat
    case marketBreadthDownAccessibilityFormat, marketBreadthUpAccessibilityFormat
    case marketQuickStockScreener, marketQuickETF, marketQuickWarrants
    case marketQuickHKADRs, marketQuickMarginableStocks
    case marketStockScreenerTitle, marketStockScreenerSubtitle
    case marketConceptSectorsTitle, marketConceptAI, marketConceptSemiconductors
    case marketConceptCloudComputing, marketConceptElectricVehicles
    case marketConceptCybersecurity, marketConceptBigTech
    case marketConceptAccessibilityFormat
    case marketUSPopularStocks, marketUSChinaStocks, marketUSTechStocks, marketUSETFs
    case connectAShares, connectHKShares, connectNorthOverview, connectSouthOverview
    case connectUpdated, connectPreviousTurnover, connectTotalValue, connectSegmentValue
    case connectShanghaiNorth, connectShenzhenNorth, connectShanghaiSouth, connectShenzhenSouth
    case connectRemainingQuota, connectQuotaSufficient, connectQuotaInsufficient
    case connectRankingsTab, connectTopTurnover, connectAHShares, connectShanghaiFilter, connectShenzhenFilter
    case marketIndustrySectors, marketHeatmapTitle, marketRankingsTitle, viewAll
    case marketMainBoard, marketGemBoard
    case marketIndustryAccessibilityFormat, marketHeatmapAccessibilityFormat
    case marketRankingAccessibilityFormat
    case ipoTodaySubscriptionsFormat, ipoUpcomingListingsFormat, ipoNameAndCodeFormat
    case ipoSubscribeAccessibilityFormat
    case ipoSubscribe, ipoRemainingMinutesFormat, ipoRemainingHoursFormat, ipoRemainingDaysHoursFormat
    case ipoGreyMarketTradingTime, ipoListingTime, ipoAddToWatchlist
    case ipoUpTo, ipoLeverage, ipoCashSubscriptionFeeZero
    case marketSanFrancisco, marketNewYork, marketToronto, marketLondon
    case marketTokyo, marketShanghai, marketShenzhen, marketHongKong
    case marketSingapore, marketSydney, marketSaoPaulo, marketCapeTown
    case name, price, enterPrice, decreasePrice, increasePrice, priceAction
    case share
    case quantity, enterQuantity, minimumQuantity, decreaseQuantity, increaseQuantity
    case quickQuantityInput, hideQuickQuantityInput
    case amount, estimatedAmount, atMarketPrice, marketPrice, buyingUsesMargin
    case transactionAccount, direction, transactionFeesAndTaxes, commissionRate, minimumCommission
    case triggerPrice, executionType, confirm
    case effectPeriod, dayValid, goodTillCancelled
    case selectEffectPeriod, chooseEffectPeriod, effectPeriodInformation
    case extendedHours, extendedHoursAllowed, extendedHoursNotAllowed
    case selectExtendedHours, chooseExtendedHours, extendedHoursInformation
    case cashPurchasable, maximumPurchasable, positionSellable, fullPosition
    case priceAboveCurrentPrice, priceBelowCurrentPrice
    case priceTracking, specifiedPrice, followMarketPrice, followBidOne, followAskOne
    case changePercent, preMarket, afterHours
    case stockInputPlaceholder, searchPlaceholder, search, cancel, clear, delete
    case recentSearches, clearSearchHistory, noSearchResult, networkUnavailable, refreshNow
    case expand, collapse, expandChart, collapseChart, closingAuction, volatilityCoolingOff, priceRange
    case stockDetailTradingSession, stockDetailClosedSession, stockDetailHaltedSession
    case stockDetailPreMarketTrading, stockDetailAfterHoursTrading
    case stockDetailPreMarketNavbar, stockDetailAfterHoursNavbar
    case stockDetailHigh, stockDetailLow, stockDetailTurnover, zeroValue
    case viewMarketBadgeDetails, currentPrice, expandQuoteDetails, collapseQuoteDetails
    case stockDetailDisclaimer
    case stockDetailTabQuote, stockDetailTabWarrants, stockDetailTabOptions, stockDetailTabETF
    case stockDetailTabData, stockDetailTabAnalysis, stockDetailTabNews
    case stockDetailTabFinancials, stockDetailTabOverview
    case stockDetailVariantHongKongStock, stockDetailVariantHongKongETF
    case stockDetailVariantUSStock, stockDetailVariantUSETF
    case stockDetailVariantAShareStock, stockDetailVariantAShareETF
    case stockDetailVariantCrypto, stockDetailVariantOther
    case orderType, limitOrder, enhancedLimitOrder, marketOrder
    case auctionLimitOrder, auctionMarketOrder, oddLotOrder, conditionalOrder
    case orderStatusHeader, symbolHeader, orderPriceHeader, quantityFilledHeader
    case selectOrderType, chooseOrderType, orderTypeInformation, marketOrderReminder
    case buyOrderBook, sellOrderBook, expandOrderBook, collapseOrderBook
    case buy, sell, unlockTrading, orderPendingSubmission, orderPendingFill, orderPartiallyFilled
    case orderFilled, orderFailed, orderExpired, orderCancelled, amendOrder, cancelOrder
    case addToWatchlist, editWatchlist
    case watchlistFavoriteAnimation, editWatchlistGroup, defaultWatchlistGroup, deleteFromWatchlist
    case adrConversionPrice, relativeToHKStock, relativeToUSStock
    case resultsAnnouncement, exDividendInformation, extendedHoursQuote
    case addEarningsCalendarReminder, removeEarningsCalendarReminder, added, notAdded
    case brokerBuy, brokerSell, tenLevels, brokerSeat, brokerCount
    case capitalDistribution, netFlow, inflow, outflow, largeOrder, mediumOrder, smallOrder
    case unitTenThousands, moneyFlowTrend
    case watchlist, trade, reminder, wealth, news, markets, me
    case scroll
    case stocks, funds, virtualAssets, cryptocurrency, positions, positionDetails
    case totalAssets, totalProfitLoss, netAssets, todayProfitLoss, yesterdayProfitLoss
    case securitiesMarketValue, totalCash, positionProfitLoss
    case fundsInTransit, ipoFundsInTransit, fundsOnHold
    case cashAvailable, cashWithdrawable, maximumBuyingPower
    case securitiesMarginAccount, virtualAssetCashAccount, back, refresh
    case fundMarketValue, positionIncome, virtualAssetMarketValue
    case todayOrders, tradeQuickMenuTodayOrders, historyOrders, noTodayOrders, noPositions, ipoCenter, deposit, more
    case transactionHistory, recurringInvestment, statements
    case internalTransfer, cashHistory
    case quote, order, advancedTradingOrders, highFrequencyTradingTools, highFrequencyTradingMode, details, subscribe, redeem, recurringInvestmentTag
    case expanded, collapsed, expandPositions, collapsePositions
    case expandFundPositions, collapseFundPositions
    case valuesHidden, positionDataShown, expandQuickActions, collapseQuickActions
    case showAssetValues, hideAssetValues, expandAssetDetails, collapseAssetDetails
    case legacyFundInformation, supportsTPlusZero, closePricingInformation
    case hkStockGroup, chinaStockGroup, usStockGroup
    case hkdFundGroup, usdFundGroup, cnyFundGroup
    case cryptoGroup, rwaGroup, cryptoPricingInfo
    case marketValueQuantityHeader, lastCostHeader, dayProfitLossHeader
    case positionProfitLossHeader, portfolioWeightHeader
    case marketValueYesterdayHeader, positionIncomeHeader
    case mrNotice, mrNoticeAccessibility, systemUpgrade, maintenanceDetails
    case summerCampaignAccessibility
    case limitedTime, summerCampaignHeadline, summerCampaignPeriod
    case simulateLiveData, liveDataOn, liveDataOff, mrTestMode, mrTestDetails
    case showSummerCampaign, summerCampaignDetails
    case enableDebugStateMatrix, restoreNormalAndLiveData
    case mmfTagline, mmfSubscribe
    case assetColumnWidth
}

extension DemoLanguage {
    func text(_ key: DemoCopyKey) -> String {
        let values = DemoCopy.values[key] ?? ("", "", "")
        switch self {
        case .simplifiedChinese:
            return values.0
        case .traditionalChinese:
            return values.1
        case .english:
            return values.2
        }
    }

    func securityName(id: String, fallback: String) -> String {
        guard let values = DemoCopy.securityNames[id] else { return fallback }
        switch self {
        case .simplifiedChinese:
            return values.0
        case .traditionalChinese:
            return values.1
        case .english:
            return values.2
        }
    }

    func accessibilityText(_ key: DemoCopyKey) -> String {
        guard self == .english else { return text(key) }
        return DemoCopy.englishAccessibility[key] ?? text(key)
    }

    func actionAccessibilityLabel(name: String, action: String) -> String {
        switch self {
        case .simplifiedChinese, .traditionalChinese:
            return "\(name)，\(action)"
        case .english:
            return "\(name), \(action)"
        }
    }

    func watchlistTabTitle(_ internalTitle: String) -> String {
        let key: DemoCopyKey
        switch internalTitle {
        case "全部": key = .all
        case "港股": key = .hkStocks
        case "沪深": key = .chinaAShares
        case "美股": key = .usStocks
        case "ETFs": key = .etfs
        default: key = .custom
        }
        return text(key)
    }

    func marketTabTitle(_ internalTitle: String) -> String {
        switch internalTitle {
        case "港股": return text(.hkStocks)
        case "美股": return text(.usStocks)
        case "沪深港通": return text(.marketConnect)
        case "加密货币": return text(.cryptocurrency)
        case "RWA": return text(.rwa)
        default: return internalTitle
        }
    }

    func marketDataName(_ id: String, fallback: String) -> String {
        guard let values = DemoCopy.marketDataNames[id] else { return fallback }
        switch self {
        case .simplifiedChinese: return values.0
        case .traditionalChinese: return values.1
        case .english: return values.2
        }
    }

    func marketSecurityName(code: String, fallback: String) -> String {
        guard let id = DemoCopy.marketSecurityNameIDs[code] else { return fallback }
        return securityName(id: id, fallback: fallback)
    }

    func ipoCompanyName(id: String, fallback: String) -> String {
        guard let id = DemoCopy.ipoCompanyNameIDs[id] else { return fallback }
        return securityName(id: id, fallback: fallback)
    }

    func ipoRemainingTime(seconds: Int) -> String {
        let seconds = max(0, seconds)
        let hours = seconds / 3_600
        let days = hours / 24
        let remainingHours = hours % 24
        let key: DemoCopyKey
        let arguments: [CVarArg]
        if hours == 0 {
            key = .ipoRemainingMinutesFormat
            arguments = [seconds / 60]
        } else if days == 0 {
            key = .ipoRemainingHoursFormat
            arguments = [hours]
        } else {
            key = .ipoRemainingDaysHoursFormat
            arguments = [days, remainingHours]
        }

        return String(
            format: text(key),
            locale: Locale(identifier: rawValue),
            arguments: arguments
        )
    }

    func watchlistName(symbol: String, fallback: String) -> String {
        let localizationID = DemoCopy.watchlistNameIDs[symbol]
        return localizationID.map { securityName(id: $0, fallback: fallback) } ?? fallback
    }

    func speedTitle(_ speed: WatchlistRedesignPriceSimulationSpeed) -> String {
        switch speed {
        case .slow: return text(.slow)
        case .medium: return text(.medium)
        case .fast: return text(.fast)
        case .mixed: return text(.mixed)
        }
    }

    func sessionTitle(_ internalLabel: String) -> String {
        internalLabel == "盘前" ? text(.preMarket) : text(.afterHours)
    }
}

private enum DemoCopy {
    typealias Values = (String, String, String)

    static let values: [DemoCopyKey: Values] = [
        .newWatchlist: ("新自选", "新自選", "New Watchlist"),
        .loadingDemo: ("Loading 加载指示器", "Loading 載入指示器", "Loading Indicator"),
        .loading: ("加载中", "載入中", "Loading"),
        .loadingLightMode: ("浅色模式", "淺色模式", "Light Mode"),
        .loadingDarkMode: ("深色模式", "深色模式", "Dark Mode"),
        .simulateLoading: ("模拟加载", "模擬載入", "Simulate Loading"),
        .newTrade: ("新交易", "新交易", "New Trade"),
        .stockOrderPage: ("股票下单页", "股票下單頁", "Stock Order"),
        .debug: ("调试", "除錯", "Debug"),
        .done: ("完成", "完成", "Done"),
        .simulateToast: ("循环播放 Toast", "循環播放 Toast", "Loop Toast"),
        .simulateToastQueue: ("排队播放 3 条 Toast", "排隊播放 3 則 Toast", "Queue 3 Toasts"),
        .toastOrderSubmitted: ("订单已提交", "訂單已提交", "Order submitted"),
        .toastAddedToWatchlist: ("已添加自选", "已加入自選", "Added to Watchlist"),
        .toastDeletedFromWatchlist: ("已删除自选", "已刪除自選", "Deleted from Watchlist"),
        .toastOrderCancelled: ("订单已撤销", "訂單已撤銷", "Order cancelled"),
        .interfaceLanguage: ("界面语言", "介面語言", "Interface Language"),
        .marketColors: ("涨跌色", "漲跌色", "Market Colors"),
        .marketIndexCardMaterial: ("指数卡片材质", "指數卡片材質", "Index Card Material"),
        .marketIndexLiquidGlass: ("液态玻璃", "液態玻璃", "Liquid Glass"),
        .marketIndexFrostedGlass: ("毛玻璃", "毛玻璃", "Frosted Glass"),
        .marketIndexFrostedThickness: ("毛玻璃厚度", "毛玻璃厚度", "Material Thickness"),
        .marketIndexMaterialUltraThin: ("超薄", "超薄", "Ultra Thin"),
        .marketIndexMaterialThin: ("薄", "薄", "Thin"),
        .marketIndexMaterialRegular: ("常规", "常規", "Regular"),
        .marketIndexMaterialThick: ("厚", "厚", "Thick"),
        .marketIndexMaterialUltraThick: ("超厚", "超厚", "Ultra Thick"),
        .redUpGreenDown: ("红涨绿跌", "紅漲綠跌", "Red Up, Green Down"),
        .greenUpRedDown: ("绿涨红跌", "綠漲紅跌", "Green Up, Red Down"),
        .reduceLiquidGlassUsage: ("减少液态玻璃使用", "減少液態玻璃使用", "Reduce Liquid Glass"),
        .reduceLiquidGlassUsageDetails: ("开启后，选中态恢复为实心 Capsule 样式", "開啟後，選中態恢復為實心 Capsule 樣式", "Selected states use the original solid Capsule style when enabled."),
        .reduceLiquidGlassUsageUnavailableDetails: ("当前系统已自动启用减少液态玻璃使用", "目前系統已自動啟用減少液態玻璃使用", "Reduced Liquid Glass is automatically enabled on this system."),
        .liquidGlassUsageEnabled: ("已开启", "已開啟", "On"),
        .liquidGlassUsageUnavailableTitle: ("功能不可用", "功能不可用", "Feature Unavailable"),
        .liquidGlassUsageUnavailableMessage: ("该功能仅支持在 iOS 27 及以上版本的设备上使用。", "此功能僅支援在 iOS 27 及以上版本的裝置上使用。", "This feature is only supported on devices running iOS 27 or later."),
        .liquidGlassUsageUnavailableDismiss: ("知道了", "知道了", "OK"),
        .navigateOnTap: ("点按后跳转", "點按後跳轉", "Navigate on Tap"),
        .navigateOnTapOn: ("开启后，松开点按会进入空白详情页", "開啟後，放開點按會進入空白詳情頁", "When enabled, releasing a tap opens the blank detail screen."),
        .navigateOnTapOff: ("关闭后，仅展示列表的点按背景效果", "關閉後，僅顯示列表的點按背景效果", "When disabled, taps only show the row press effect."),
        .tabBarFontSize: ("Tab Bar 字号", "Tab Bar 字號", "Tab Bar Font Size"),
        .simulateQuoteUpdates: ("模拟行情刷新", "模擬行情更新", "Simulate Quote Updates"),
        .quoteUpdatesOn: ("股票价格和涨跌幅会持续变化", "股票價格及漲跌幅會持續變化", "Stock prices and percentage changes update continuously."),
        .quoteUpdatesOff: ("基金不会参与模拟刷新", "基金不會參與模擬更新", "Funds are excluded from simulated updates."),
        .updateSpeed: ("刷新速度", "更新速度", "Update Speed"),
        .slow: ("慢", "慢", "Slow"),
        .medium: ("中", "中", "Medium"),
        .fast: ("快", "快", "Fast"),
        .mixed: ("混合", "混合", "Mixed"),
        .all: ("全部", "全部", "All"),
        .hkStocks: ("港股", "港股", "HK"),
        .chinaAShares: ("沪深", "滬深", "SH/SZ"),
        .usStocks: ("美股", "美股", "US"),
        .etfs: ("ETFs", "ETFs", "ETFs"),
        .custom: ("自定义", "自訂", "Custom"),
        .marketConnect: ("沪深港通", "滬深港通", "Stock Connect"),
        .rwa: ("RWA", "RWA", "RWA"),
        .marketIndexHangSeng: ("恒生指数", "恒生指數", "Hang Seng"),
        .marketIndexEnterprises: ("国企指数", "國企指數", "HSCEI"),
        .marketIndexRedChips: ("红筹指数", "紅籌指數", "Red Chips"),
        .marketIndexDowJones: ("道琼斯指数", "道瓊斯指數", "Dow Jones"),
        .marketIndexNasdaq: ("纳斯达克指数", "納斯達克指數", "Nasdaq"),
        .marketIndexSP500: ("标普500", "標普500", "S&P 500"),
        .marketIndexShanghai: ("上证指数", "上證指數", "SSE Index"),
        .marketIndexShenzhen: ("深证成指", "深證成指", "SZSE Index"),
        .marketIndexCSI300: ("沪深300", "滬深300", "CSI 300"),
        .marketCryptoBitcoin: ("比特币", "比特幣", "Bitcoin"),
        .marketCryptoEthereum: ("以太坊", "以太坊", "Ethereum"),
        .marketCryptoSolana: ("索拉纳", "索拉納", "Solana"),
        .crypto24hRankings: ("24H榜单", "24H榜單", "24H Rankings"),
        .cryptoMarketCap: ("市值", "市值", "Market Cap"),
        .cryptoGainers: ("涨幅", "漲幅", "Gainers"),
        .cryptoLosers: ("跌幅", "跌幅", "Losers"),
        .cryptoTurnover: ("成交额", "成交額", "Turnover"),
        .marketGlobeAccessibility: ("市场地球仪", "市場地球儀", "Market globe"),
        .exportMarketGlobeParameters: ("导出当前参数", "匯出目前參數", "Export Current Parameters"),
        .showShaderOnly: ("仅显示 Shader", "只顯示 Shader", "Show Shader Only"),
        .hideIndices: ("隐藏指数", "隱藏指數", "Hide Indices"),
        .marketGlobeExportFailedTitle: ("导出失败", "匯出失敗", "Export Failed"),
        .marketGlobeExportFailedMessage: ("无法生成参数文件，请重试。", "無法產生參數檔案，請重試。", "The parameter file could not be created. Please try again."),
        .marketBreadthDistribution: ("涨跌分布", "漲跌分布", "Market Overview"),
        .marketBreadthUpdatedFormat: ("更新：%@", "更新：%@", "Updated: %@"),
        .marketBreadthDownAccessibilityFormat: ("下跌 %@", "下跌 %@", "Down %@"),
        .marketBreadthUpAccessibilityFormat: ("上涨 %@", "上漲 %@", "Up %@"),
        .marketQuickStockScreener: ("选股器", "選股器", "Screener"),
        .marketQuickETF: ("ETF", "ETF", "ETF"),
        .marketQuickWarrants: ("窝轮牛熊", "窩輪牛熊", "Warrants"),
        .marketQuickHKADRs: ("港股ADR", "港股ADR", "HK ADRs"),
        .marketQuickMarginableStocks: ("可融资股票", "可融資股票", "Marginable"),
        .marketStockScreenerTitle: ("选股器", "選股器", "Stock Screener"),
        .marketStockScreenerSubtitle: ("自定义条件，发现心仪股票", "自訂條件，發現心儀股票", "Build custom filters to find stocks you like"),
        .marketConceptSectorsTitle: ("概念板块", "概念板塊", "Concepts"),
        .marketConceptAI: ("人工智能", "人工智能", "Artificial Intelligence"),
        .marketConceptSemiconductors: ("半导体", "半導體", "Semiconductors"),
        .marketConceptCloudComputing: ("云计算", "雲端計算", "Cloud Computing"),
        .marketConceptElectricVehicles: ("新能源汽车", "新能源汽車", "Electric Vehicles"),
        .marketConceptCybersecurity: ("网络安全", "網絡安全", "Cybersecurity"),
        .marketConceptBigTech: ("大型科技", "大型科技股", "Big Tech"),
        .marketConceptAccessibilityFormat: ("%@，涨跌幅 %@，领涨股 %@ %@", "%@，漲跌幅 %@，領漲股 %@ %@", "%@, change %@, leading stock %@ %@"),
        .marketUSPopularStocks: ("热门股票", "熱門股票", "Popular"),
        .marketUSChinaStocks: ("中概股", "中概股", "China Stocks"),
        .marketUSTechStocks: ("科技股", "科技股", "Tech"),
        .marketUSETFs: ("ETF", "ETF", "ETF"),
        .connectAShares: ("A股通", "A股通", "Northbound"),
        .connectHKShares: ("港股通", "港股通", "Southbound"),
        .connectNorthOverview: ("北向资金总览", "北向資金總覽", "Northbound Overview"),
        .connectSouthOverview: ("南向资金总览", "南向資金總覽", "Southbound Overview"),
        .connectUpdated: ("更新：10/09 15:00", "更新：10/09 15:00", "Updated: 10/09 15:00"),
        .connectPreviousTurnover: ("上日成交总额", "上日成交總額", "Previous Day Turnover"),
        .connectTotalValue: ("3,888.98亿", "3,888.98億", "388.898B"),
        .connectSegmentValue: ("1345.36亿", "1345.36億", "134.536B"),
        .connectShanghaiNorth: ("沪港通", "滬港通", "Shanghai Connect"),
        .connectShenzhenNorth: ("深股通", "深股通", "Shenzhen Connect"),
        .connectShanghaiSouth: ("港股通(沪)", "港股通(滬)", "HK Connect (SH)"),
        .connectShenzhenSouth: ("港股通(深)", "港股通(深)", "HK Connect (SZ)"),
        .connectRemainingQuota: ("当日剩余额度", "當日剩餘額度", "Remaining Quota"),
        .connectQuotaSufficient: ("充足", "充足", "Sufficient"),
        .connectQuotaInsufficient: ("不充足", "不充足", "Insufficient"),
        .connectRankingsTab: ("沪深港通", "滬深港通", "Stock Connect"),
        .connectTopTurnover: ("十大成交", "十大成交", "Top Turnover"),
        .connectAHShares: ("AH股", "AH股", "A/H Shares"),
        .connectShanghaiFilter: ("沪港通", "滬港通", "Shanghai Connect"),
        .connectShenzhenFilter: ("深港通", "深港通", "Shenzhen Connect"),
        .marketIndustrySectors: ("行业板块", "行業板塊", "Sectors"),
        .marketHeatmapTitle: ("热力图", "熱力圖", "Heatmap"),
        .marketRankingsTitle: ("港股榜单", "港股榜單", "Stock Rankings"),
        .viewAll: ("查看全部", "查看全部", "View All"),
        .marketMainBoard: ("主板", "主板", "Main Board"),
        .marketGemBoard: ("创业板", "創業板", "GEM"),
        .marketIndustryAccessibilityFormat: ("%@，涨跌幅 %@，领涨股 %@ %@", "%@，漲跌幅 %@，領漲股 %@ %@", "%@, change %@, leading stock %@ %@"),
        .marketHeatmapAccessibilityFormat: ("%@，涨跌幅 %@", "%@，漲跌幅 %@", "%@, change %@"),
        .marketRankingAccessibilityFormat: ("%@，%@，价格 %@，涨跌幅 %@", "%@，%@，價格 %@，漲跌幅 %@", "%@, %@, Price %@, change %@"),
        .ipoTodaySubscriptionsFormat: ("今日认购 %d", "今日認購 %d", "Available %d"),
        .ipoUpcomingListingsFormat: ("待上市  %d", "待上市  %d", "Listing Soon  %d"),
        .ipoNameAndCodeFormat: ("%@（%@）", "%@（%@）", "%@ (%@)"),
        .ipoSubscribeAccessibilityFormat: ("认购%@，%@", "認購%@，%@", "Subscribe to %@. Time remaining: %@"),
        .ipoSubscribe: ("认购", "認購", "Subscribe"),
        .ipoRemainingMinutesFormat: ("剩余 %d 分钟", "剩餘 %d 分鐘", "%dM left"),
        .ipoRemainingHoursFormat: ("剩余%d小时", "剩餘%d小時", "%dH left"),
        .ipoRemainingDaysHoursFormat: ("剩余%d天%d小时", "剩餘%d天%d小時", "%dD %dH left"),
        .ipoGreyMarketTradingTime: ("暗盘交易时间：", "暗盤交易時間：", "Grey Market Trading: "),
        .ipoListingTime: ("上市时间：", "上市時間：", "Listing Date: "),
        .ipoAddToWatchlist: ("添加到自选", "加入自選", "Add to watchlist"),
        .ipoUpTo: ("最高 ", "最高 ", "Up to "),
        .ipoLeverage: (" 倍杠杆", " 倍槓桿", "× leverage"),
        .ipoCashSubscriptionFeeZero: ("现金认购手续费0", "現金認購手續費0", "Zero cash subscription fee"),
        .marketSanFrancisco: ("三藩市", "三藩市", "San Francisco"),
        .marketNewYork: ("纽约", "紐約", "New York"),
        .marketToronto: ("多伦多", "多倫多", "Toronto"),
        .marketLondon: ("伦敦", "倫敦", "London"),
        .marketShenzhen: ("深圳", "深圳", "Shenzhen"),
        .marketHongKong: ("香港", "香港", "Hong Kong"),
        .marketShanghai: ("上海", "上海", "Shanghai"),
        .marketTokyo: ("东京", "東京", "Tokyo"),
        .marketSingapore: ("新加坡", "新加坡", "Singapore"),
        .marketSydney: ("悉尼", "悉尼", "Sydney"),
        .marketSaoPaulo: ("圣保罗", "聖保羅", "São Paulo"),
        .marketCapeTown: ("开普敦", "開普敦", "Cape Town"),
        .name: ("名称", "名稱", "Name"),
        .price: ("价格", "價格", "Price"),
        .share: ("分享", "分享", "Share"),
        .enterPrice: ("输入价格", "輸入價格", "Enter Price"),
        .decreasePrice: ("降低价格", "降低價格", "Decrease price"),
        .increasePrice: ("提高价格", "提高價格", "Increase price"),
        .priceAction: ("价格功能", "價格功能", "Price action"),
        .quantity: ("数量", "數量", "Quantity"),
        .enterQuantity: ("输入数量", "輸入數量", "Enter QTY"),
        .minimumQuantity: ("最小%@", "最小%@", "Min. %@"),
        .decreaseQuantity: ("减少数量", "減少數量", "Decrease quantity"),
        .increaseQuantity: ("增加数量", "增加數量", "Increase quantity"),
        .quickQuantityInput: ("快捷输入", "快捷輸入", "Quick input"),
        .hideQuickQuantityInput: ("收起快捷输入", "收起快捷輸入", "Hide quick input"),
        .amount: ("金额", "金額", "Amount"),
        .estimatedAmount: ("预估金额", "預估金額", "Estimated amount"),
        .atMarketPrice: ("按市价", "按市價", "At market price"),
        .marketPrice: ("市价", "市價", "Market price"),
        .buyingUsesMargin: ("买入将使用融资", "買入將使用融資", "Buy will use margin"),
        .transactionAccount: ("交易账户", "交易帳戶", "Trading account"),
        .direction: ("方向", "方向", "Side"),
        .transactionFeesAndTaxes: ("交易费用及税项", "交易費用及稅項", "Fees and taxes"),
        .commissionRate: ("佣金费率", "佣金費率", "Commission rate"),
        .minimumCommission: ("0.00%，最低0.00", "0.00%，最低0.00", "0.00%, min. 0.00"),
        .triggerPrice: ("触发价", "觸發價", "Trigger price"),
        .executionType: ("委托类型", "委託類型", "Execution type"),
        .confirm: ("确定", "確定", "Confirm"),
        .effectPeriod: ("有效期", "有效期", "Time In Force"),
        .dayValid: ("当日有效", "當日有效", "Day"),
        .goodTillCancelled: ("撤单前有效", "撤單前有效", "GTC"),
        .selectEffectPeriod: ("选择有效期", "選擇有效期", "Select Time In Force"),
        .chooseEffectPeriod: ("请选择有效期", "請選擇有效期", "Please select a validity"),
        .effectPeriodInformation: ("有效期说明", "有效期說明", "Validity information"),
        .extendedHours: ("盘前后", "盤前後", "ETH"),
        .extendedHoursAllowed: ("允许", "允許", "Allow"),
        .extendedHoursNotAllowed: ("不允许", "不允許", "Do not allow"),
        .selectExtendedHours: ("选择盘前后", "選擇盤前後", "Select extended hours"),
        .chooseExtendedHours: ("请选择盘前后", "請選擇盤前後", "Please select extended hours"),
        .extendedHoursInformation: ("盘前后说明", "盤前後說明", "Extended-hours information"),
        .cashPurchasable: ("现金可买", "現金可買", "Cash Buy Qty"),
        .maximumPurchasable: ("最大可买", "最大可買", "Max Buy Qty"),
        .positionSellable: ("持仓可卖", "持倉可賣", "Max Sell Qty"),
        .fullPosition: ("全仓", "全倉", "Full"),
        .priceAboveCurrentPrice: ("高于当前价%@", "高於當前價%@", "%@ above current price"),
        .priceBelowCurrentPrice: ("低于当前价%@", "低於當前價%@", "%@ below current price"),
        .priceTracking: ("价格跟踪", "價格跟蹤", "Price tracking"),
        .specifiedPrice: ("指定价", "指定價", "Lmt Price"),
        .followMarketPrice: ("跟市价", "跟市價", "Market Price"),
        .followBidOne: ("跟买一", "跟買一", "Bid 1"),
        .followAskOne: ("跟卖一", "跟賣一", "Ask 1"),
        .changePercent: ("涨跌幅", "漲跌幅", "Chg%"),
        .preMarket: ("盘前", "盤前", "Pre"),
        .afterHours: ("盘后", "盤後", "Post"),
        .stockInputPlaceholder: ("请输入股票", "請輸入股票", "Symbol/Name"),
        .searchPlaceholder: ("代码/名称/全拼/首字母", "代碼/名稱/全拼/首字母", "Symbol/Name"),
        .search: ("搜索", "搜尋", "Search"),
        .cancel: ("取消", "取消", "Cancel"),
        .clear: ("清除", "清除", "Clear"),
        .delete: ("删除", "刪除", "Delete"),
        .recentSearches: ("最近搜索", "最近搜尋", "Recent searches"),
        .clearSearchHistory: ("清除最近搜索", "清除最近搜尋", "Clear recent searches"),
        .noSearchResult: ("无搜索结果", "無搜尋結果", "No results"),
        .networkUnavailable: ("网络不可用", "網絡不可用", "Network Unavailable"),
        .refreshNow: ("立即刷新", "立即重新整理", "Refresh now"),
        .expand: ("展开", "展開", "Expand"),
        .collapse: ("收起", "收起", "Collapse"),
        .expandChart: ("展开图表", "展開圖表", "Open Chart"),
        .collapseChart: ("收起图表", "收起圖表", "Collapse Chart"),
        .closingAuction: ("竞价时段", "競價時段", "CAS"),
        .volatilityCoolingOff: ("冷静期", "冷靜期", "VCM"),
        .priceRange: ("价格范围", "價格範圍", "Price range"),
        .stockDetailTradingSession: ("交易中", "交易中", "Trading"),
        .stockDetailClosedSession: ("已收盘", "已收市", "Closed"),
        .stockDetailHaltedSession: ("停牌", "停牌", "Halted"),
        .stockDetailPreMarketTrading: ("盘前交易中", "盤前交易中", "Pre-market trading"),
        .stockDetailAfterHoursTrading: ("盘后交易中", "盤後交易中", "After-hours trading"),
        .stockDetailPreMarketNavbar: ("盘前", "盤前", "Pre-market"),
        .stockDetailAfterHoursNavbar: ("盘后", "盤後", "After-hours"),
        .stockDetailHigh: ("最高", "最高", "High"),
        .stockDetailLow: ("最低", "最低", "Low"),
        .stockDetailTurnover: ("成交额", "成交額", "Turnover"),
        .zeroValue: ("零值", "零值", "Zero"),
        .viewMarketBadgeDetails: ("查看市场标识详情", "查看市場標識詳情", "View market badge details"),
        .currentPrice: ("现价", "現價", "Last price"),
        .expandQuoteDetails: ("展开更多行情数据", "展開更多行情資料", "Expand quote details"),
        .collapseQuoteDetails: ("收起更多行情数据", "收起更多行情資料", "Collapse quote details"),
        .stockDetailDisclaimer: (
            "提示:本页面仅供阁下参考，并非有鱼智能科技有限公司(以下简称「有鱼」)的官方立场，亦不构成任何投资决策的招揽、邀约和建议。由于资料或数据可能得自第三方，有鱼将尽可能确认资料来源之可靠性，但有鱼并不对第三方所提供数据或资料之准确性负责，且有鱼不会就本页面所载任何资料、预测及/或意见的公平性、准确性、时限性、完整性或正确性，以及任何该等预测及/或意见所依据的基准作出任何明文或暗示的保证、陈述、担保或承诺而负责或承担法律责任。务请阁下注意，投资涉及风险，证券及投资的价值可升亦可跌，过往的表现不一定可以预示日后的表现。如有疑问，请咨询阁下的专业顾问。",
            "提示:本頁面僅供閣下參考，並非有魚智能科技有限公司(以下簡稱「有魚」)的官方立場，亦不構成任何投資決策的招攬、邀約和建議。由於資料或數據可能得自第三方，有魚將盡可能確認資料來源之可靠性，但有魚並不對第三方所提供數據或資料之準確性負責，且有魚不會就本頁面所載任何資料、預測及/或意見的公平性、準確性、時限性、完整性或正確性，以及任何該等預測及/或意見所依據的基準作出任何明文或暗示的保證、陳述、擔保或承諾而負責或承擔法律責任。務請閣下注意，投資涉及風險，證券及投資的價值可升亦可跌，過往的表現不一定可以預示日後的表現。如有疑問，請諮詢閣下的專業顧問。",
            "Notice: This page is for reference only and does not represent the official position of Yuu Smart Technology Limited (\"Yuu\"), nor does it constitute a solicitation, invitation, or recommendation to make any investment decision. Information may come from third parties. Yuu makes no express or implied representation or warranty as to its fairness, accuracy, timeliness, completeness, or correctness. Investment involves risk, and the value of securities and investments may rise or fall. Past performance is not indicative of future results. Please consult your professional adviser if you have any questions."
        ),
        .stockDetailTabQuote: ("报价", "報價", "Quote"),
        .stockDetailTabWarrants: ("轮证", "輪證", "Warrants"),
        .stockDetailTabOptions: ("期权", "期權", "Options"),
        .stockDetailTabETF: ("ETF", "ETF", "ETF"),
        .stockDetailTabData: ("数据", "數據", "Data"),
        .stockDetailTabAnalysis: ("分析", "分析", "Analysis"),
        .stockDetailTabNews: ("资讯", "資訊", "News"),
        .stockDetailTabFinancials: ("财务", "財務", "Financials"),
        .stockDetailTabOverview: ("简况", "簡況", "Overview"),
        .stockDetailVariantHongKongStock: ("港股正股", "港股正股", "HK Stock"),
        .stockDetailVariantHongKongETF: ("港股 ETF", "港股 ETF", "HK ETF"),
        .stockDetailVariantUSStock: ("美股正股", "美股正股", "US Stock"),
        .stockDetailVariantUSETF: ("美股 ETF", "美股 ETF", "US ETF"),
        .stockDetailVariantAShareStock: ("沪深正股", "滬深正股", "A-Share Stock"),
        .stockDetailVariantAShareETF: ("沪深 ETF", "滬深 ETF", "A-Share ETF"),
        .stockDetailVariantCrypto: ("加密货币", "加密貨幣", "Crypto"),
        .stockDetailVariantOther: ("其他", "其他", "Other"),
        .orderType: ("类型", "類型", "Type"),
        .limitOrder: ("限价单", "限價單", "Limit Order"),
        .enhancedLimitOrder: ("增强限价单", "增強限價單", "Enhanced Limit Order"),
        .marketOrder: ("市价单", "市價單", "Market Order"),
        .auctionLimitOrder: ("竞价限价单", "競價限價單", "Auction Limit Order"),
        .auctionMarketOrder: ("竞价市价单", "競價市價單", "Auction Market Order"),
        .oddLotOrder: ("碎股单", "碎股單", "Odd Lot Order"),
        .conditionalOrder: ("条件单", "條件單", "Conditional Order"),
        .orderStatusHeader: ("订单状态", "訂單狀態", "Status"),
        .symbolHeader: ("名称代码", "名稱代碼", "Name"),
        .orderPriceHeader: ("委托价", "委託價", "Price"),
        .quantityFilledHeader: ("数量/已成", "數量/已成", "Qty/Filled"),
        .selectOrderType: ("选择订单类型", "選擇訂單類型", "Select order type"),
        .chooseOrderType: ("请选择订单类型", "請選擇訂單類型", "Please select an order type"),
        .orderTypeInformation: ("订单类型说明", "訂單類型說明", "Order type information"),
        .marketOrderReminder: ("请留意市价单的成交价格并没有任何保证，订单将可能以任何价格成交", "請留意市價單的成交價格並沒有任何保證，訂單將可能以任何價格成交", "Please note that a market order's execution price is not guaranteed and it may be filled at any price."),
        .buyOrderBook: ("买盘", "買盤", "Bid"),
        .sellOrderBook: ("卖盘", "賣盤", "Ask"),
        .expandOrderBook: ("展开买卖盘", "展開買賣盤", "Expand order book"),
        .collapseOrderBook: ("收起买卖盘", "收起買賣盤", "Collapse order book"),
        .buy: ("买入", "買入", "Buy"),
        .sell: ("卖出", "賣出", "Sell"),
        .unlockTrading: ("解锁交易", "解鎖交易", "Unlock Trading"),
        .orderPendingSubmission: ("待提交", "待提交", "Pending"),
        .orderPendingFill: ("待成交", "待成交", "Submmited"),
        .orderPartiallyFilled: ("部分成交", "部分成交", "Partially Filled"),
        .orderFilled: ("全部成交", "全部成交", "Filled"),
        .orderFailed: ("下单失败", "下單失敗", "Failed"),
        .orderExpired: ("已失效", "已失效", "Expired"),
        .orderCancelled: ("已撤单", "已撤單", "Cancelled"),
        .amendOrder: ("改单", "改單", "Amend"),
        .cancelOrder: ("撤单", "撤單", "Cancel"),
        .addToWatchlist: ("添加自选", "加入自選", "Add to Watchlist"),
        .editWatchlist: ("编辑自选", "編輯自選", "Edit Watchlist"),
        .watchlistFavoriteAnimation: ("加自选按钮动画", "加入自選按鈕動畫", "Add to Watchlist Animation"),
        .editWatchlistGroup: ("编辑分组", "編輯分組", "Edit Group"),
        .defaultWatchlistGroup: ("默认分组", "預設分組", "Default Group"),
        .deleteFromWatchlist: ("删除自选", "刪除自選", "Delete from Watchlist"),
        .adrConversionPrice: ("ADR换算价", "ADR換算價", "ADR conversion price"),
        .relativeToHKStock: ("相对港股", "相對港股", "vs HK stock"),
        .relativeToUSStock: ("相对美股", "相對美股", "vs US stock"),
        .resultsAnnouncement: ("公布业绩", "公布業績", "Earning Release"),
        .exDividendInformation: ("除权除息信息", "除權除息資訊", "Ex-dividend information"),
        .extendedHoursQuote: ("盘前盘后行情", "盤前盤後行情", "Extended-hours quote"),
        .addEarningsCalendarReminder: ("添加业绩日历提醒", "加入業績日曆提醒", "Add earnings calendar reminder"),
        .removeEarningsCalendarReminder: ("移除业绩日历提醒", "移除業績日曆提醒", "Remove earnings calendar reminder"),
        .added: ("已添加", "已加入", "Added"),
        .notAdded: ("未添加", "未加入", "Not added"),
        .brokerBuy: ("买盘经纪", "買盤經紀", "Bid brokers"),
        .brokerSell: ("卖盘经纪", "賣盤經紀", "Ask brokers"),
        .tenLevels: ("十档", "十檔", "10 levels"),
        .brokerSeat: ("经纪商席位", "經紀商席位", "Broker seat"),
        .brokerCount: ("经纪商", "經紀商", "brokers"),
        .capitalDistribution: ("资金分布", "資金分布", "Capital Distribution"),
        .netFlow: ("净流", "淨流", "Net flow"),
        .inflow: ("流入", "流入", "Inflow"),
        .outflow: ("流出", "流出", "Outflow"),
        .largeOrder: ("大单", "大單", "L"),
        .mediumOrder: ("中单", "中單", "M"),
        .smallOrder: ("小单", "小單", "S"),
        .unitTenThousands: ("单位：万", "單位：萬", "Unit: 10K"),
        .moneyFlowTrend: ("资金流向", "資金流向", "Money Flow"),
        .watchlist: ("自选", "自選", "Watchlist"),
        .trade: ("交易", "交易", "Trade"),
        .reminder: ("提醒", "提醒", "Reminder"),
        .scroll: ("浏览", "瀏覽", "Scroll"),
        .wealth: ("理财", "理財", "Wealth"),
        .news: ("资讯", "資訊", "News"),
        .markets: ("市场", "市場", "Markets"),
        .me: ("我的", "我的", "Me"),
        .stocks: ("股票", "股票", "Stocks"),
        .funds: ("基金", "基金", "Funds"),
        .virtualAssets: ("虚拟资产", "虛擬資產", "Virtual Assets"),
        .cryptocurrency: ("加密货币", "加密貨幣", "Crypto"),
        .positions: ("持仓", "持倉", "Positions"),
        .positionDetails: ("持仓明细", "持倉明細", "Position Details"),
        .assetColumnWidth: ("资产栏宽度", "資產欄寬度", "Asset column width"),
        .totalAssets: ("总资产", "總資產", "Total Assets"),
        .totalProfitLoss: ("总盈亏", "總盈虧", "Total P/L"),
        .netAssets: ("净资产", "淨資產", "Net Assets"),
        .todayProfitLoss: ("今日盈亏", "今日盈虧", "Today's P/L"),
        .yesterdayProfitLoss: ("昨日收益", "昨日收益", "Last Chg"),
        .securitiesMarketValue: ("证券市值", "證券市值", "Sec. MKV"),
        .totalCash: ("总现金", "總現金", "Total Cash"),
        .positionProfitLoss: ("持仓盈亏", "持倉盈虧", "Pos. P/L"),
        .fundsInTransit: ("在途资金", "在途資金", "In Transit"),
        .ipoFundsInTransit: ("IPO 在途资金", "IPO 在途資金", "IPO in Transit"),
        .fundsOnHold: ("冻结资金", "凍結資金", "Frozen Funds"),
        .cashAvailable: ("现金可用", "現金可用", "Available"),
        .cashWithdrawable: ("现金可取", "現金可取", "Withdrawable"),
        .maximumBuyingPower: ("最大购买力", "最大購買力", "Max. BP"),
        .securitiesMarginAccount: ("证券融资账户", "證券融資帳戶", "Securities Margin Account"),
        .virtualAssetCashAccount: ("虚拟资产现金账户", "虛擬資產現金帳戶", "Virtual Asset Cash Account"),
        .back: ("返回", "返回", "Back"),
        .refresh: ("刷新", "重新整理", "Refresh"),
        .fundMarketValue: ("基金市值", "基金市值", "Fund MKV"),
        .positionIncome: ("持仓收益", "持倉收益", "Pos. Income"),
        .virtualAssetMarketValue: ("虚拟资产市值", "虛擬資產市值", "Crypto MKV"),
        .todayOrders: ("今日订单", "今日訂單", "Orders"),
        .tradeQuickMenuTodayOrders: ("今日订单", "今日訂單", "Today's Orders"),
        .historyOrders: ("历史订单", "歷史訂單", "History"),
        .noTodayOrders: ("暂无今日订单", "暫無今日訂單", "No orders today"),
        .noPositions: ("暂无持仓", "暫無持倉", "No positions"),
        .ipoCenter: ("新股中心", "新股中心", "IPO Center"),
        .deposit: ("入金", "入金", "Deposit"),
        .more: ("更多", "更多", "More"),
        .transactionHistory: ("交易记录", "交易記錄", "Funds Record"),
        .recurringInvestment: ("我的定投", "我的定投", "My AIP"),
        .statements: ("结单", "結單", "Statements"),
        .internalTransfer: ("资金内转", "資金內轉", "Transfer"),
        .cashHistory: ("资金记录", "資金記錄", "Cash History"),
        .quote: ("行情", "行情", "Quote"),
        .order: ("下单", "下單", "Trade"),
        .advancedTradingOrders: ("订单", "訂單", "Orders"),
        .highFrequencyTradingTools: ("高频交易工具", "高頻交易工具", "High-frequency trading tools"),
        .highFrequencyTradingMode: ("模式", "模式", "Mode"),
        .details: ("详情", "詳情", "Details"),
        .subscribe: ("申购", "申購", "Subscribe"),
        .redeem: ("赎回", "贖回", "Redeem"),
        .recurringInvestmentTag: ("定投", "定投", "AIP"),
        .expanded: ("已展开", "已展開", "Expanded"),
        .collapsed: ("已收起", "已收起", "Collapsed"),
        .expandPositions: ("双击展开持仓", "點兩下展開持倉", "Double-tap to expand positions"),
        .collapsePositions: ("双击收起持仓", "點兩下收起持倉", "Double-tap to collapse positions"),
        .expandFundPositions: ("双击展开基金持仓", "點兩下展開基金持倉", "Double-tap to expand fund positions"),
        .collapseFundPositions: ("双击收起基金持仓", "點兩下收起基金持倉", "Double-tap to collapse fund positions"),
        .valuesHidden: ("数值已隐藏", "數值已隱藏", "Values hidden"),
        .positionDataShown: ("持仓数据已显示", "持倉資料已顯示", "Position data shown"),
        .expandQuickActions: ("双击展开快捷操作", "點兩下展開快捷操作", "Double-tap to expand quick actions"),
        .collapseQuickActions: ("双击收起快捷操作", "點兩下收起快捷操作", "Double-tap to collapse quick actions"),
        .showAssetValues: ("显示资产数字", "顯示資產數字", "Show asset values"),
        .hideAssetValues: ("隐藏资产数字", "隱藏資產數字", "Hide asset values"),
        .expandAssetDetails: ("展开资产详情", "展開資產詳情", "Expand asset details"),
        .collapseAssetDetails: ("收起资产详情", "收起資產詳情", "Collapse asset details"),
        .legacyFundInformation: ("旧基金说明", "舊基金說明", "Legacy fund information"),
        .supportsTPlusZero: ("支持 T+0", "支援 T+0", "Supports T plus zero settlement"),
        .closePricingInformation: ("关闭计价说明", "關閉計價說明", "Close pricing information"),
        .hkStockGroup: ("港股 · HKD", "港股 · HKD", "HK Stocks·HKD"),
        .chinaStockGroup: ("A股 · CNH", "A股 · CNH", "A-Shares·CNH"),
        .usStockGroup: ("美股 · USD", "美股 · USD", "US Stocks·USD"),
        .hkdFundGroup: ("港币基金", "港幣基金", "HKD Funds"),
        .usdFundGroup: ("美元基金", "美元基金", "USD Funds"),
        .cnyFundGroup: ("人民币基金", "人民幣基金", "CNH Funds"),
        .cryptoGroup: ("加密货币 · USD", "加密貨幣 · USD", "Crypto·USD"),
        .rwaGroup: ("RWA · USD", "RWA · USD", "RWA·USD"),
        .cryptoPricingInfo: ("您可以港币或美元直接买卖加密货币。成交后，加密货币持仓明细将以美元计价。", "您可以港幣或美元直接買賣加密貨幣。成交後，加密貨幣持倉明細將以美元計價。", "Trade crypto in HKD or USD. Positions are valued in USD after execution."),
        .marketValueQuantityHeader: ("市值/持有", "市值/持有", "MKV/Qty"),
        .lastCostHeader: ("现价/成本", "現價/成本", "Last/Cost"),
        .dayProfitLossHeader: ("今日盈亏", "今日盈虧", "Day P/L"),
        .positionProfitLossHeader: ("持仓盈亏", "持倉盈虧", "Pos. P/L"),
        .portfolioWeightHeader: ("持仓占比", "持倉佔比", "Weight"),
        .marketValueYesterdayHeader: ("市值/昨日收益", "市值/昨日收益", "MKV/Last Chg"),
        .positionIncomeHeader: ("持仓收益", "持倉收益", "Pos. Inc."),
        .mrNotice: ("系统维护期间无法获取总资产数据，完成后将恢复正常", "系統維護期間無法取得總資產資料，完成後將恢復正常", "Total asset data unavailable during maintenance"),
        .mrNoticeAccessibility: ("系统维护提示：系统维护期间无法获取总资产数据，完成后将恢复正常", "系統維護提示：系統維護期間無法取得總資產資料，完成後將恢復正常", "System maintenance notice: Total asset data is unavailable during maintenance and will return when complete."),
        .systemUpgrade: ("正在升级系统", "正在升級系統", "System Upgrade in Progress"),
        .maintenanceDetails: ("升级时间：YYYY/MM/DD HH:MM 至 YYYY/MM/DD HH:MM，升级期间可能影响交易与数据展示，升级完成后系统将恢复正常", "升級時間：YYYY/MM/DD HH:MM 至 YYYY/MM/DD HH:MM，升級期間可能影響交易與資料顯示，升級完成後系統將恢復正常", "Maintenance window: YYYY/MM/DD HH:MM to YYYY/MM/DD HH:MM. Trading and data display may be affected. Service will return when the upgrade is complete."),
        .summerCampaignAccessibility: ("夏季新客开户礼遇活动", "暑期新客開戶禮遇活動", "Summer new-client offer"),
        .limitedTime: ("限时活动", "活動到期即止", "LIMITED TIME"),
        .summerCampaignHeadline: ("夏季新客开户礼遇", "暑期新客開戶禮遇", "SUMMER WELCOME OFFER"),
        .summerCampaignPeriod: ("活动期限 2026.7.10–10.31", "活動期限 2026.7.10–10.31", "JUL 10 – OCT 31, 2026"),
        .mmfTagline: ("T+0 当日计息，闲钱不闲置", "T+0 當日計息，閒錢不閒置", "T+0 same-day interest, idle cash put to work"),
        .mmfSubscribe: ("申购", "申購", "Subscribe"),
        .simulateLiveData: ("模拟实时数据", "模擬即時資料", "Simulate Live Data"),
        .liveDataOn: ("不同资产会以各自节奏持续刷新", "不同資產會按各自節奏持續更新", "Each asset refreshes continuously at its own pace."),
        .liveDataOff: ("开启后模拟推送，数字会小幅变化", "開啟後模擬推送，數值會輕微變動", "Simulates live updates with small value changes."),
        .mrTestMode: ("MR 测试状态", "MR 測試狀態", "MR Test Mode"),
        .mrTestDetails: ("股票和基金显示系统升级状态，虚拟资产保持正常", "股票與基金顯示系統升級狀態，虛擬資產維持正常", "Stocks and funds show maintenance; virtual assets remain available."),
        .showSummerCampaign: ("显示夏季运营广告", "顯示夏季營運廣告", "Show Summer Campaign Banner"),
        .summerCampaignDetails: ("在总资产下方展示夏季新客活动图", "在總資產下方顯示夏季新客活動圖", "Show the summer new-client banner below Total Assets."),
        .enableDebugStateMatrix: ("启用调试状态矩阵", "啟用除錯狀態矩陣", "Enable Debug State Matrix"),
        .restoreNormalAndLiveData: ("恢复正常并启用实时数据", "恢復正常並啟用即時資料", "Restore Normal State and Enable Live Data")
    ]

    static let securityNames: [String: Values] = [
        "market-hk-meituan": ("美团-W", "美團-W", "Meituan-W"),
        "market-hk-byd": ("比亚迪股份", "比亞迪股份", "BYD Company"),
        "market-hk-zijin": ("紫金矿业", "紫金礦業", "Zijin Mining"),
        "market-hk-alibaba": ("阿里巴巴-W", "阿里巴巴-W", "Alibaba-W"),
        "market-hk-kingdee": ("金蝶国际", "金蝶國際", "Kingdee International"),
        "market-hk-tencent": ("腾讯控股", "騰訊控股", "Tencent Holdings"),
        "market-hk-shangri-la": ("香格里拉(亚洲)", "香格里拉（亞洲）", "Shangri-La Asia"),
        "market-hk-aia": ("友邦保险", "友邦保險", "AIA Group"),
        "market-hk-shenhua": ("中国神华", "中國神華", "China Shenhua Energy"),
        "market-hk-china-mobile": ("中国移动", "中國移動", "China Mobile"),
        "market-hk-crmi": ("中国再生医学", "中國再生醫學", "China Regenerative Medicine"),
        "ipo-eswin": ("奕斯伟计算", "奕斯偉計算", "ESWIN Computing"),
        "ipo-eswin-computer": ("奕斯伟计算机", "奕斯偉計算機", "ESWIN Computer"),
        "ipo-dji": ("大疆创新", "大疆創新", "DJI"),
        "ipo-starwave": ("星海科技", "星海科技", "Starwave Technology"),
        "hk-tencent": ("腾讯控股", "騰訊控股", "Tencent"),
        "hk-hstech": ("南方恒生科技", "南方恆生科技", "CSOP HST"),
        "hk-alibaba": ("阿里巴巴-W", "阿里巴巴-W", "Alibaba-W"),
        "hk-xiaomi": ("小米集团-W", "小米集團-W", "Xiaomi-W"),
        "cn-tcl": ("TCL 科技", "TCL 科技", "TCL Tech"),
        "cn-powerchina": ("中国电建", "中國電建", "POWERCHINA"),
        "cn-moutai": ("贵州茅台", "貴州茅台", "Moutai"),
        "cn-byd": ("比亚迪", "比亞迪", "BYD"),
        "cn-catl": ("宁德时代", "寧德時代", "CATL"),
        "cn-cmb": ("招商银行", "招商銀行", "CMB"),
        "us-apple": ("苹果", "蘋果", "Apple"),
        "us-nvidia": ("英伟达", "英偉達", "NVIDIA"),
        "us-tesla": ("特斯拉", "特斯拉", "Tesla"),
        "us-microsoft": ("微软", "微軟", "Microsoft"),
        "fund-hkd-1": ("南方港元货币市场基金", "南方港元貨幣市場基金", "CSOP HKD Money Market Fund"),
        "fund-hkd-2": ("汇丰环球货币基金-港元", "滙豐環球貨幣基金－港元", "HSBC Global Money Fund – HKD"),
        "fund-usd-1": ("摩根美元货币基金", "摩根美元貨幣基金", "JPMorgan USD Money Market Fund"),
        "fund-usd-2": ("富兰克林美元短债基金", "富蘭克林美元短債基金", "Franklin USD Short Duration Bond Fund"),
        "fund-cny-1": ("华夏人民币货币基金", "華夏人民幣貨幣基金", "ChinaAMC RMB Money Market Fund"),
        "fund-cny-2": ("易方达稳健短债基金", "易方達穩健短債基金", "E Fund Stable Short-Term Bond Fund"),
        "crypto-btc": ("比特币", "比特幣", "Bitcoin"),
        "crypto-eth": ("以太币", "以太幣", "Ether"),
        "crypto-sol": ("Solana", "Solana", "Solana"),
        "crypto-xrp": ("瑞波币", "瑞波幣", "XRP"),
        "crypto-doge": ("狗狗币", "狗狗幣", "Dogecoin"),
        "crypto-link": ("Chainlink", "Chainlink", "Chainlink"),
        "rwa-xaua": ("黄金代币", "黃金代幣", "Tokenized Gold"),
        "wl-hk-alibaba": ("阿里巴巴-W", "阿里巴巴-W", "Alibaba-W"),
        "wl-hk-tencent": ("腾讯控股", "騰訊控股", "Tencent"),
        "wl-hk-xiaomi": ("小米集团-W", "小米集團-W", "Xiaomi-W"),
        "wl-hk-meituan": ("美团-W", "美團-W", "Meituan-W"),
        "wl-cn-catl": ("宁德时代", "寧德時代", "CATL"),
        "wl-cn-moutai": ("贵州茅台", "貴州茅台", "Moutai"),
        "wl-cn-byd": ("比亚迪", "比亞迪", "BYD"),
        "wl-cn-cmb": ("招商银行", "招商銀行", "CMB"),
        "wl-us-nvidia": ("英伟达", "英偉達", "NVIDIA"),
        "wl-us-apple": ("苹果", "蘋果", "Apple"),
        "wl-us-tesla": ("特斯拉", "特斯拉", "Tesla"),
        "wl-us-microsoft": ("微软", "微軟", "Microsoft"),
        "wl-us-amazon": ("亚马逊", "亞馬遜", "Amazon"),
        "wl-us-alphabet-a": ("谷歌-A", "Google-A", "Alphabet A"),
        "wl-us-meta": ("Meta", "Meta", "Meta"),
        "wl-us-broadcom": ("博通", "博通", "Broadcom"),
        "wl-us-amd": ("AMD", "AMD", "AMD"),
        "wl-us-netflix": ("奈飞", "奈飛", "Netflix"),
        "wl-us-jpmorgan": ("摩根大通", "摩根大通", "JPMorgan Chase"),
        "wl-us-walmart": ("沃尔玛", "沃爾瑪", "Walmart"),
        "wl-us-coca-cola": ("可口可乐", "可口可樂", "Coca-Cola"),
        "wl-us-disney": ("迪士尼", "迪士尼", "Disney"),
        "wl-us-hybl": ("海博思创", "海博思創", "Hybl"),
        "wl-us-spcx": ("SPACEX", "SPACEX", "SPACEX"),
        "wl-cn-haitian": ("海天味业", "海天味業", "Haitian Flavor"),
        "wl-etf-hstech": ("恒生科技ETF", "恒生科技ETF", "Hang Seng TECH ETF"),
        "wl-etf-nasdaq-cn": ("纳指100ETF", "納指100ETF", "Nasdaq-100 ETF"),
        "wl-fund-energy": ("贝莱德世界能源基金", "貝萊德世界能源基金", "World Energy Fund"),
        "wl-etf-voo": ("先锋标普500ETF", "先鋒標普500ETF", "Vanguard S&P 500"),
        "wl-etf-qqq": ("纳指100ETF", "納指100ETF", "Nasdaq-100 ETF"),
        "wl-crypto-btc": ("比特币/美元", "比特幣/美元", "Bitcoin/USD"),
        "wl-crypto-eth": ("以太坊/美元", "以太坊/美元", "Ethereum/USD"),
        "wl-us-alibaba": ("阿里巴巴", "阿里巴巴", "Alibaba"),
        "wl-etf-fxi": ("安硕中国大盘ETF", "安碩中國大型股ETF", "China Large-Cap ETF")
    ]

    static let marketSecurityNameIDs: [String: String] = [
        "03690": "market-hk-meituan",
        "01211": "market-hk-byd",
        "02899": "market-hk-zijin",
        "09988": "market-hk-alibaba",
        "00268": "market-hk-kingdee",
        "00700": "market-hk-tencent",
        "00069": "market-hk-shangri-la",
        "01299": "market-hk-aia",
        "01088": "market-hk-shenhua",
        "00941": "market-hk-china-mobile",
        "08158": "market-hk-crmi"
    ]

    static let ipoCompanyNameIDs: [String: String] = [
        "subscription-1": "ipo-eswin",
        "subscription-2": "ipo-dji",
        "subscription-3": "ipo-dji",
        "upcoming-1": "ipo-eswin-computer",
        "upcoming-2": "ipo-dji",
        "upcoming-3": "ipo-starwave"
    ]

    static let marketDataNames: [String: Values] = [
        "industry.precious-metals": ("黄金与贵金属", "黃金與貴金屬", "Gold & Precious Metals"),
        "industry.hotels-restaurants": ("酒店餐馆与休闲", "酒店餐館與休閒", "Hotels, Restaurants & Leisure"),
        "industry.paper-forest-products": ("纸类与林业产品", "紙類與林業產品", "Paper & Forest Products"),
        "industry.automobiles": ("汽车", "汽車", "Automobiles"),
        "industry.software-services": ("软件服务", "軟體服務", "Software Services"),
        "industry.coal": ("煤炭", "煤炭", "Coal"),
        "industry.health-care": ("医疗健康", "醫療健康", "Health Care"),
        "industry.electric-utilities": ("电力公用事业", "電力公用事業", "Electric Utilities"),
        "industry.agricultural-products": ("农产品", "農產品", "Agricultural Products"),
        "industry-leader.precious-metals": ("紫金矿业 02899", "紫金礦業 02899", "Zijin Mining 02899"),
        "industry-leader.hotels-restaurants": ("香格里拉(亚洲) 00069", "香格里拉（亞洲） 00069", "Shangri-La Asia 00069"),
        "industry-leader.paper-forest-products": ("理文造纸 02314", "理文造紙 02314", "Lee & Man Paper 02314"),
        "industry-leader.automobiles": ("比亚迪股份 01211", "比亞迪股份 01211", "BYD Company 01211"),
        "industry-leader.software-services": ("金蝶国际 00268", "金蝶國際 00268", "Kingdee International 00268"),
        "industry-leader.coal": ("中国神华 01088", "中國神華 01088", "China Shenhua Energy 01088"),
        "industry-leader.health-care": ("药明生物 02269", "藥明生物 02269", "WuXi Biologics 02269"),
        "industry-leader.electric-utilities": ("华润电力 00836", "華潤電力 00836", "China Resources Power 00836"),
        "industry-leader.agricultural-products": ("中粮家佳康 01610", "中糧家佳康 01610", "COFCO Joycome 01610"),
        "industry.us-semiconductors": ("半导体与电子元件", "半導體與電子元件", "Semiconductors & Components"),
        "industry.us-internet-retail": ("互联网零售", "互聯網零售", "Internet Retail"),
        "industry.us-aerospace-defense": ("航空航天与国防", "航空航天與國防", "Aerospace & Defense"),
        "industry.us-banks": ("银行", "銀行", "Banks"),
        "industry.us-oil-gas": ("石油与天然气", "石油與天然氣", "Oil & Gas"),
        "industry.us-pharma-biotech": ("制药与生物科技", "製藥與生物科技", "Pharmaceuticals & Biotechnology"),
        "industry.us-airlines": ("航空公司", "航空公司", "Airlines"),
        "industry.us-real-estate": ("房地产", "房地產", "Real Estate"),
        "industry.us-food-beverages": ("食品与饮料", "食品與飲料", "Food & Beverage"),
        "industry-leader.us-semiconductors": ("英伟达 NVDA", "英偉達 NVDA", "NVIDIA NVDA"),
        "industry-leader.us-internet-retail": ("亚马逊 AMZN", "亞馬遜 AMZN", "Amazon AMZN"),
        "industry-leader.us-aerospace-defense": ("洛克希德·马丁 LMT", "洛克希德·馬丁 LMT", "Lockheed Martin LMT"),
        "industry-leader.us-banks": ("摩根大通 JPM", "摩根大通 JPM", "JPMorgan Chase JPM"),
        "industry-leader.us-oil-gas": ("埃克森美孚 XOM", "埃克森美孚 XOM", "Exxon Mobil XOM"),
        "industry-leader.us-pharma-biotech": ("礼来 LLY", "禮來 LLY", "Eli Lilly LLY"),
        "industry-leader.us-airlines": ("达美航空 DAL", "達美航空 DAL", "Delta Air Lines DAL"),
        "industry-leader.us-real-estate": ("普洛斯 PLD", "普洛斯 PLD", "Prologis PLD"),
        "industry-leader.us-food-beverages": ("可口可乐 KO", "可口可樂 KO", "Coca-Cola KO"),
        "heatmap.internet-content": ("互联网内容与信息", "互聯網內容與資訊", "Internet Content & Information"),
        "heatmap.bank": ("银行", "銀行", "Banks"),
        "heatmap.insurance": ("保险", "保險", "Insurance"),
        "heatmap.biotech-pharma": ("药品制造商-生物", "藥品製造商－生物", "Biopharmaceuticals"),
        "heatmap.internet-retail": ("互联网零售", "互聯網零售", "Internet Retail"),
        "heatmap.software": ("软件-基", "軟體－基礎設施", "Software - Infrastructure"),
        "heatmap.semiconductor": ("半导体", "半導體", "Semiconductors")
    ]

    static let watchlistNameIDs: [String: String] = [
        "09988": "wl-hk-alibaba",
        "00700": "wl-hk-tencent",
        "01810": "wl-hk-xiaomi",
        "03690": "wl-hk-meituan",
        "300750": "wl-cn-catl",
        "600519": "wl-cn-moutai",
        "002594": "wl-cn-byd",
        "600036": "wl-cn-cmb",
        "NVDA": "wl-us-nvidia",
        "AAPL": "wl-us-apple",
        "TSLA": "wl-us-tesla",
        "MSFT": "wl-us-microsoft",
        "AMZN": "wl-us-amazon",
        "GOOGL": "wl-us-alphabet-a",
        "META": "wl-us-meta",
        "AVGO": "wl-us-broadcom",
        "AMD": "wl-us-amd",
        "NFLX": "wl-us-netflix",
        "JPM": "wl-us-jpmorgan",
        "WMT": "wl-us-walmart",
        "KO": "wl-us-coca-cola",
        "DIS": "wl-us-disney",
        "HYBL": "wl-us-hybl",
        "SPCX": "wl-us-spcx",
        "600388": "wl-cn-haitian",
        "03032": "wl-etf-hstech",
        "513100": "wl-etf-nasdaq-cn",
        "LU012376428": "wl-fund-energy",
        "VOO": "wl-etf-voo",
        "QQQ": "wl-etf-qqq",
        "BTC/USD": "wl-crypto-btc",
        "ETH/USD": "wl-crypto-eth",
        "BABA": "wl-us-alibaba",
        "FXI": "wl-etf-fxi"
    ]

    static let englishAccessibility: [DemoCopyKey: String] = [
        .securitiesMarketValue: "Securities Market Value",
        .positionProfitLoss: "Position Profit/Loss",
        .fundsInTransit: "Funds in Transit",
        .ipoFundsInTransit: "IPO Funds in Transit",
        .cashAvailable: "Cash Available to Trade",
        .cashWithdrawable: "Withdrawable Cash",
        .maximumBuyingPower: "Maximum Buying Power",
        .securitiesMarginAccount: "Securities Margin Account",
        .back: "Back",
        .refresh: "Refresh",
        .stockInputPlaceholder: "Enter stock",
        .searchPlaceholder: "Symbol, name, pinyin, or initials",
        .search: "Search",
        .cancel: "Cancel",
        .clear: "Clear",
        .delete: "Delete",
        .recentSearches: "Recent searches",
        .clearSearchHistory: "Clear recent searches",
        .noSearchResult: "No search results",
        .networkUnavailable: "Network unavailable",
        .refreshNow: "Refresh now",
        .expandChart: "Open Chart",
        .collapseChart: "Collapse chart",
        .closingAuction: "Closing auction",
        .volatilityCoolingOff: "Cooling-off period",
        .priceRange: "Price range",
        .fundMarketValue: "Fund Market Value",
        .positionIncome: "Position Income",
        .virtualAssetMarketValue: "Virtual Asset Market Value",
        .todayOrders: "Today's Orders",
        .recurringInvestment: "My Automatic Investment Plan",
        .internalTransfer: "Internal Funds Transfer",
        .marketValueQuantityHeader: "Market Value and Quantity",
        .lastCostHeader: "Last Price and Average Cost",
        .dayProfitLossHeader: "Today's Profit/Loss",
        .positionProfitLossHeader: "Position Profit/Loss",
        .portfolioWeightHeader: "Portfolio Weight",
        .marketValueYesterdayHeader: "Market Value and Last Change",
        .positionIncomeHeader: "Position Income",
        .recurringInvestmentTag: "Automatic Investment Plan"
    ]
}

struct DemoMarketColorPicker: View {
    @AppStorage(MarketColor.storageKey) private var isReversed = false
    @Environment(\.demoLanguage) private var language

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(language.text(.marketColors))
                .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 24))
                .foregroundColor(Color("color-text1"))

            Picker(language.text(.marketColors), selection: $isReversed) {
                Text(language.text(.redUpGreenDown))
                    .tag(false)
                    .accessibilityIdentifier("debug.marketColors.redUp")
                Text(language.text(.greenUpRedDown))
                    .tag(true)
                    .accessibilityIdentifier("debug.marketColors.greenUp")
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("debug.marketColors")
        }
    }
}

struct DemoLanguagePicker: View {
    @Binding var language: DemoLanguage
    @Environment(\.demoLanguage) private var interfaceLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(interfaceLanguage.text(.interfaceLanguage))
                .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 24))
                .foregroundColor(Color("color-text1"))

            Picker(interfaceLanguage.text(.interfaceLanguage), selection: $language) {
                ForEach(DemoLanguage.allCases) { option in
                    Text(option.nativeName)
                        .tag(option)
                        .accessibilityIdentifier("demo.language.option.\(option.rawValue)")
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("demo.language.picker")
        }
    }
}

struct DemoLiquidGlassUsageToggle: View {
    @Binding var isReducedLiquidGlassUsageEnabled: Bool
    @Environment(\.demoLanguage) private var interfaceLanguage
    @State private var isShowingUnsupportedAlert = false

    private var isToggleSupported: Bool {
        DemoAppearanceStore.isLiquidGlassUsageToggleSupported
    }

    var body: some View {
        toggleContent
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .alert(isPresented: $isShowingUnsupportedAlert) {
            Alert(
                title: Text(interfaceLanguage.text(.liquidGlassUsageUnavailableTitle)),
                message: Text(interfaceLanguage.text(.liquidGlassUsageUnavailableMessage)),
                dismissButton: .default(
                    Text(interfaceLanguage.text(.liquidGlassUsageUnavailableDismiss))
                )
            )
        }
        .onAppear {
            guard !isToggleSupported else { return }
            isReducedLiquidGlassUsageEnabled = true
        }
    }

    private var detailsKey: DemoCopyKey {
        isToggleSupported
            ? .reduceLiquidGlassUsageDetails
            : .reduceLiquidGlassUsageUnavailableDetails
    }

    @ViewBuilder
    private var toggleContent: some View {
        if isToggleSupported {
            Toggle(isOn: guardedBinding) {
                label
            }
        } else {
            Button(action: presentUnsupportedAlert) {
                HStack(alignment: .center, spacing: 12) {
                    label

                    Spacer(minLength: 0)

                    Toggle(isOn: .constant(true)) {
                        EmptyView()
                    }
                    .labelsHidden()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel(interfaceLanguage.text(.reduceLiquidGlassUsage))
            .accessibilityValue(interfaceLanguage.text(.liquidGlassUsageEnabled))
            .accessibilityHint(interfaceLanguage.text(.liquidGlassUsageUnavailableMessage))
        }
    }

    private var label: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(interfaceLanguage.text(.reduceLiquidGlassUsage))
                .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 24))
                .foregroundColor(Color("color-text1"))

            Text(interfaceLanguage.text(detailsKey))
                .modifier(CustomFontModifier(size: 13, font: .regular, lineHeight: 16))
                .foregroundColor(Color("color-text-60"))
        }
    }

    private func presentUnsupportedAlert() {
        isReducedLiquidGlassUsageEnabled = true
        isShowingUnsupportedAlert = true
    }

    private var guardedBinding: Binding<Bool> {
        Binding(
            get: { isReducedLiquidGlassUsageEnabled },
            set: { newValue in
                guard isToggleSupported else {
                    isReducedLiquidGlassUsageEnabled = true
                    isShowingUnsupportedAlert = true
                    return
                }

                isReducedLiquidGlassUsageEnabled = newValue
            }
        )
    }
}
