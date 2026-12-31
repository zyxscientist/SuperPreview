import XCTest
import UIKit

final class TradeLayoutAdaptationUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait

        app = XCUIApplication()
        app.launchArguments += [
            "-UITesting",
            "-UIPreferredContentSizeCategory",
            "UICTContentSizeCategoryL"
        ]
        app.launchEnvironment["UITEST_MODE"] = "1"
        app.launch()
    }

    override func tearDown() {
        if (testRun?.failureCount ?? 0) > 0 {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = "failure-screenshot"
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
        super.tearDown()
    }

    func testMainTabSwitchingPreservesPageStateAcrossToolbarBranches() throws {
        enterWatchlist()
        waitFor("watchlist.tab.港股").tap()
        XCTAssertTrue(waitFor("watchlist.tab.港股").isSelected)

        enterTrade()
        waitFor("trade.categoryTab.virtualAssets").tap()
        XCTAssertTrue(waitFor("trade.categoryTab.virtualAssets").isSelected)

        // The remaining four tabs share the search toolbar branch. Crossing
        // either Debug branch must preserve the already mounted page states.
        for tab in [3, 4, 5, 6] {
            selectMainTab("mainTab.tab\(tab)")
            XCTAssertTrue(waitFor("mainTab.tab\(tab)").isSelected)

            enterWatchlist()
            XCTAssertTrue(waitFor("watchlist.tab.港股").isSelected)
            XCTAssertTrue(waitFor("watchlist.debug.open").isHittable)

            enterTrade()
            XCTAssertTrue(waitFor("trade.categoryTab.virtualAssets").isSelected)
            XCTAssertTrue(waitFor("trade.debug.open").isHittable)
        }

        // Reselecting the current tab must not reset its local selection.
        enterTrade()
        XCTAssertTrue(waitFor("trade.categoryTab.virtualAssets").isSelected)
        enterWatchlist()
        XCTAssertTrue(waitFor("watchlist.tab.港股").isSelected)
    }

    func testCompareComponentLibraryUsesFullWidthAndNavigates() throws {
        enterComponentLibrary()

        let componentLibrary = waitFor("compare.componentLibrary")
        assertWidth(of: componentLibrary, equals: expectedViewportWidth)

        let tabBarTop = waitFor("mainTab.tab6").frame.minY
        for identifier in ["compare.newWatchlist", "compare.newTrade"] {
            let entry = waitFor(identifier)
            XCTAssertGreaterThan(entry.frame.midY, componentLibrary.frame.minY)
            XCTAssertLessThan(entry.frame.midY, tabBarTop)
            let destination = app.navigationBars[entry.staticTexts.firstMatch.label]
            entry.tap()
            XCTAssertTrue(destination.waitForExistence(timeout: 5))
            destination.buttons.firstMatch.tap()
        }

        componentLibrary.swipeUp()
        let lastComponent = app.staticTexts["Liquid Glass 调研"].firstMatch
        XCTAssertTrue(lastComponent.waitForExistence(timeout: 5))
        lastComponent.tap()
        XCTAssertTrue(app.navigationBars["Liquid Glass 调研"].waitForExistence(timeout: 5))
    }

    func testCompareComponentLibraryOpensSystemSegmentedControlDemo() throws {
        enterComponentLibrary()

        let entry = waitFor("compare.systemSegmentedControl")
        XCTAssertTrue(entry.isHittable)
        entry.tap()

        XCTAssertTrue(waitFor("compare.systemSegmentedControl.demo").exists)
        let segmentedControl = app.segmentedControls["compare.systemSegmentedControl.primary"].firstMatch
        XCTAssertTrue(
            segmentedControl.waitForExistence(timeout: 5),
            "Missing native Segmented Control"
        )
    }

    func testCompareComponentLibraryOpensLoadingDemo() throws {
        func recordPreview(_ name: String) {
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = "loading-\(name)"
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }

        enterComponentLibrary()
        let library = element("compare.componentLibrary")
        let entry = element("compare.loading")
        for _ in 0..<3 where !entry.exists || !entry.isHittable {
            library.swipeUp()
        }
        XCTAssertTrue(entry.isHittable)
        entry.tap()

        let light = waitFor("loading.light").frame
        let dark = waitFor("loading.dark").frame
        XCTAssertEqual(light.width, dark.width, accuracy: 0.5)
        XCTAssertEqual(light.height, dark.height, accuracy: 0.5)
        XCTAssertEqual(light.midY, dark.midY, accuracy: 0.5)
        XCTAssertLessThan(light.maxX, dark.minX)
        XCTAssertTrue(waitFor("loading.thickness.regular").isSelected)

        for level in ["ultraThin", "thin", "thick", "ultraThick", "regular"] {
            let button = app.buttons["loading.thickness.\(level)"]
            button.tap()
            XCTAssertTrue(button.isSelected)
            recordPreview(level)
        }

        waitFor("loading.simulate").tap()
        let overlay = waitFor("loading.overlay", timeout: 2)
        recordPreview("overlay")
        XCTAssertTrue(overlay.waitForNonExistence(timeout: 4))
        XCTAssertTrue(waitFor("loading.simulate").isEnabled)
    }

    func testLiquidGlassDebugToggleFollowsRuntimeAvailability() throws {
        enterWatchlist()

        waitFor("watchlist.debug.open").tap()
        let switchControl = app.switches["watchlist.debug.reduceLiquidGlass"].firstMatch

        if switchControl.waitForExistence(timeout: 2) {
            waitForSwitchValue(switchControl, expected: "0")

            switchControl.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
            waitForSwitchValue(switchControl, expected: "1")

            switchControl.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
            waitForSwitchValue(switchControl, expected: "0")
        } else {
            let row = app.buttons["watchlist.debug.reduceLiquidGlass"].firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 8), "Missing restricted Liquid Glass debug row")

            row.tap()
            let alert = app.alerts["功能不可用"].firstMatch
            XCTAssertTrue(alert.waitForExistence(timeout: 5), "Missing unsupported-version alert")
            XCTAssertTrue(
                alert.staticTexts["该功能仅支持在 iOS 27 及以上版本的设备上使用。"].exists,
                "Unsupported-version alert should explain the iOS 27 requirement"
            )
            alert.buttons["知道了"].tap()
            XCTAssertTrue(
                app.staticTexts["当前系统已自动启用减少液态玻璃使用"].exists,
                "Restricted Liquid Glass row should explain its automatic state"
            )
        }
    }

    func testTradeCategoryCardsMenusAndHoldingViewports() throws {
        enterTrade()

        for category in ["stocks", "funds", "virtualAssets"] {
            let tab = waitFor("trade.categoryTab.\(category)")
            tab.tap()
            let page = waitFor("trade.categoryPage")
            assertWidth(of: page, equals: expectedViewportWidth)
            assertWidth(of: waitFor("trade.subAssetCard"), equals: expectedViewportWidth - 32)
            assertWidth(of: waitFor("trade.quickMenu.inline"), equals: expectedViewportWidth)
            assertWidth(of: waitFor("trade.holdingsViewport"), equals: expectedViewportWidth)
        }
    }

    func testVirtualAssetsOmitTodayProfitLossFields() throws {
        enterTrade()

        waitFor("trade.categoryTab.virtualAssets").tap()

        let card = waitFor("trade.subAssetCard")
        XCTAssertFalse(
            card.descendants(matching: .any)["trade.subAssetCard.profitLoss"].exists,
            "Virtual-asset SubAssetCard must not show today's P/L"
        )
        XCTAssertTrue(
            waitFor("trade.metric.positionProfitLoss").exists,
            "Virtual-asset SubAssetCard must keep position P/L"
        )
        let cryptocurrencyTable = waitFor("trade.virtualTable.cryptocurrency")
        XCTAssertFalse(
            cryptocurrencyTable.descendants(matching: .any)["trade.header.dayProfitLossHeader"].exists,
            "Cryptocurrency holdings must not show a today's P/L column"
        )

        let rwaTable = waitFor("trade.virtualTable.rwa")
        XCTAssertTrue(
            rwaTable.descendants(matching: .any)["trade.header.dayProfitLossHeader"].exists,
            "RWA holdings must keep a today's P/L column"
        )
    }

    func testTradeExpansionHorizontalScrollAndStickyMenu() throws {
        enterTrade()

        let card = waitFor("trade.subAssetCard")
        waitForButton("展开资产详情").tap()
        XCTAssertTrue(waitForButton("收起资产详情").exists)
        assertWidth(of: card, equals: expectedViewportWidth - 32)

        waitForButton("隐藏资产数字").tap()
        XCTAssertTrue(waitForButton("显示资产数字").exists)

        let holdings = waitFor("trade.holdingsViewport")
        let fixedMarketHeader = waitFor("trade.market.hongKong")
        let fixedNameCell = waitForButton("腾讯控股，00700")
        holdings.swipeLeft()
        XCTAssertTrue(fixedMarketHeader.exists)
        XCTAssertTrue(fixedNameCell.exists)
        assertWidth(of: holdings, equals: expectedViewportWidth)

        fixedMarketHeader.tap()
        XCTAssertEqual(fixedMarketHeader.value as? String, "已收起")
        fixedMarketHeader.tap()
        XCTAssertEqual(fixedMarketHeader.value as? String, "已展开")

        let inlineMenu = waitFor("trade.quickMenu.inline")
        let inlineFrame = inlineMenu.frame
        let scroll = app.scrollViews["trade.scroll"].firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: 8), "Missing trade vertical scroll view")
        for _ in 0..<6 where !element("trade.quickMenu.pinned").exists {
            scroll.swipeUp()
        }

        let pinnedMenu = waitFor("trade.quickMenu.pinned")
        XCTAssertEqual(pinnedMenu.frame.minX, inlineFrame.minX, accuracy: 1)
        XCTAssertEqual(pinnedMenu.frame.width, inlineFrame.width, accuracy: 1)

        // The pinned menu covers the first holding after the vertical swipe.
        // Return to the normal scroll position before tapping that row; this
        // keeps the test gesture on the holding rather than on the overlay.
        for _ in 0..<3 where pinnedMenu.exists {
            scroll.swipeDown()
        }
        XCTAssertFalse(pinnedMenu.exists, "Pinned menu should release before tapping the first holding")

        let holding = waitFor("trade.holding.hk-tencent")
        holding.tap()
        let quote = waitFor("trade.holding.hk-tencent.quote")
        XCTAssertTrue(quote.isHittable)

        let lastHolding = waitFor("trade.holding.us-tesla")
        for _ in 0..<12 where !lastHolding.isHittable {
            scroll.swipeUp()
        }
        XCTAssertTrue(lastHolding.isHittable)
        lastHolding.tap()
        XCTAssertTrue(waitFor("trade.holding.us-tesla.quote").isHittable)
    }

    func testTradeDebugStatesAndLiveRefreshKeepFramesStable() throws {
        enterTrade()

        let baselineCard = waitFor("trade.subAssetCard").frame
        let baselineMenu = waitFor("trade.quickMenu.inline").frame
        let baselineHoldings = waitFor("trade.holdingsViewport").frame

        waitFor("trade.debug.open").tap()
        XCTAssertTrue(waitFor("trade.debug.title").exists)
        waitFor("trade.debug.enableStateMatrix").tap()
        dismissDebugPanel()

        XCTAssertEqual(waitFor("trade.debug.status.summerAd").label, "SUMMER_ENABLED")
        XCTAssertEqual(waitFor("trade.debug.status.mr").label, "MR_ENABLED")
        XCTAssertTrue(waitFor("trade.mrNotice").exists)
        XCTAssertTrue(waitFor("trade.summerAd").exists)
        waitFor("trade.categoryTab.virtualAssets").tap()
        assertWidth(of: waitFor("trade.categoryPage"), equals: expectedViewportWidth)
        assertWidth(of: waitFor("trade.subAssetCard"), equals: expectedViewportWidth - 32)
        assertWidth(of: waitFor("trade.quickMenu.inline"), equals: expectedViewportWidth)
        assertWidth(of: waitFor("trade.holdingsViewport"), equals: expectedViewportWidth)
        XCTAssertTrue(waitFor("trade.mrNotice").exists)
        XCTAssertTrue(waitFor("trade.summerAd").exists)

        waitFor("trade.categoryTab.stocks").tap()
        XCTAssertEqual(waitFor("trade.debug.status.mr").label, "MR_ENABLED")
        XCTAssertTrue(waitFor("trade.mrMaintenance").exists)

        waitFor("trade.debug.open").tap()
        waitFor("trade.debug.enableLiveData").tap()
        XCTAssertEqual(waitFor("trade.debug.status.mr").label, "MR_DISABLED")
        XCTAssertEqual(waitFor("trade.debug.status.liveData").label, "LIVE_ENABLED")
        dismissDebugPanel()

        let cardAfterToggle = waitFor("trade.subAssetCard").frame
        let menuAfterToggle = waitFor("trade.quickMenu.inline").frame
        let holdingsAfterToggle = waitFor("trade.holdingsViewport").frame
        XCTAssertEqual(cardAfterToggle.width, baselineCard.width, accuracy: 1)
        XCTAssertEqual(menuAfterToggle.width, baselineMenu.width, accuracy: 1)
        XCTAssertEqual(holdingsAfterToggle.width, baselineHoldings.width, accuracy: 1)

        // The simulated stream refreshes after 4.5–5.5 seconds. Frames must remain stable.
        sleep(6)
        XCTAssertEqual(waitFor("trade.subAssetCard").frame, cardAfterToggle)
        XCTAssertEqual(waitFor("trade.quickMenu.inline").frame.width, menuAfterToggle.width, accuracy: 1)
        XCTAssertEqual(waitFor("trade.holdingsViewport").frame.width, holdingsAfterToggle.width, accuracy: 1)
    }

    func testTradeAndWatchlistShareThreeLanguageSelection() throws {
        enterTrade()

        openDebugAndSelectLanguage("English")
        XCTAssertEqual(waitFor("trade.categoryTab.stocks").label, "Stocks")
        XCTAssertEqual(waitFor("trade.metric.securitiesMarketValue").label, "Securities Market Value")
        XCTAssertEqual(waitFor("trade.header.marketValueQuantityHeader").label, "Market Value and Quantity")
        XCTAssertEqual(waitFor("trade.debug.status.marketValueHeader").label, "MKV/Qty")
        XCTAssertTrue(app.staticTexts["Position Details"].exists)

        openDebugAndSelectLanguage("繁體中文")
        XCTAssertEqual(waitFor("trade.categoryTab.virtualAssets").label, "虛擬資產")
        XCTAssertTrue(app.staticTexts["持倉明細"].exists)

        openDebugAndSelectLanguage("简体中文")
        XCTAssertEqual(waitFor("trade.categoryTab.stocks").label, "股票")

        openDebugAndSelectLanguage("English")
        selectMainTab("mainTab.tab1")
        XCTAssertTrue(waitFor("watchlist.root").exists)
        XCTAssertEqual(waitFor("watchlist.header.changePercent").label, "Percentage Change")
        XCTAssertEqual(waitFor("watchlist.debug.status.changeHeader").label, "Chg%")
    }

    func testStockDetailDebugLanguageSelectionUpdatesPage() throws {
        enterComponentLibrary()

        let detailEntry = waitFor("compare.stockDetailUSCommonStock")
        let componentLibrary = waitFor("compare.componentLibrary")
        let mainTabBarItem = waitFor("mainTab.tab6")

        for _ in 0..<6 where !detailEntry.isHittable {
            componentLibrary.swipeUp()
        }

        // The last component-library cell can report as hittable while it is
        // still covered by the persistent main tab bar. Move it fully above
        // that bar before delivering the tap.
        for _ in 0..<8 where detailEntry.frame.maxY >= mainTabBarItem.frame.minY {
            componentLibrary.swipeUp()
        }

        XCTAssertTrue(
            detailEntry.isHittable && detailEntry.frame.maxY < mainTabBarItem.frame.minY,
            "Stock detail entry should be reachable in the component library"
        )
        detailEntry.tap()

        XCTAssertTrue(waitFor("stockDetail.page").exists)
        waitFor("stockDetail.navbar.debug").tap()
        XCTAssertTrue(waitFor("stockDetail.debug.sheet").exists)
        selectStockDetailLanguage("简体中文")
        dismissStockDetailDebugPanel()
        XCTAssertEqual(waitFor("stockDetail.page.headerTab.quote", label: "报价").label, "报价")

        waitFor("stockDetail.navbar.debug").tap()
        XCTAssertTrue(waitFor("stockDetail.debug.sheet").exists)
        XCTAssertTrue(waitFor("stockDetail.debug.language").exists)

        selectStockDetailLanguage("English")
        dismissStockDetailDebugPanel()
        XCTAssertEqual(waitFor("stockDetail.page.headerTab.quote", label: "Quote").label, "Quote")
        XCTAssertEqual(waitFor("stockDetail.bottomActionBar.trade").label, "Trade")
        XCTAssertTrue(waitFor("stockDetail.page.disclaimer").label.hasPrefix("Notice:"))

        waitFor("stockDetail.navbar.debug").tap()
        selectStockDetailLanguage("繁體中文")
        dismissStockDetailDebugPanel()
        XCTAssertEqual(waitFor("stockDetail.page.headerTab.quote", label: "報價").label, "報價")
        XCTAssertTrue(waitFor("stockDetail.page.disclaimer").label.hasPrefix("提示:本頁面"))

        waitFor("stockDetail.navbar.debug").tap()
        selectStockDetailLanguage("简体中文")
        dismissStockDetailDebugPanel()
        XCTAssertEqual(waitFor("stockDetail.page.headerTab.quote", label: "报价").label, "报价")
    }

    func testStockDetailTradePrefillsSelectedInstrumentAndReturns() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")

        XCTAssertTrue(waitFor("stockDetail.page").exists)
        waitFor("stockDetail.bottomActionBar.trade").tap()

        assertStockOrderPrefill(
            symbol: "NVDA",
            name: "英伟达",
            price: "142.61"
        )

        waitFor("stockOrder.navbar.back").tap()
        XCTAssertTrue(waitFor("stockDetail.page").exists)

        // The same detail page can open a new order route after returning.
        waitFor("stockDetail.bottomActionBar.trade").tap()
        assertStockOrderPrefill(
            symbol: "NVDA",
            name: "英伟达",
            price: "142.61"
        )
    }

    func testStockDetailTradePrefillsMarketAndQuoteSnapshot() throws {
        enterWatchlist()

        let cases = [
            (tab: "watchlist.tab.港股", row: "watchlist.row.hk:09988", symbol: "09988", name: "阿里巴巴-W", price: "118.600"),
            (tab: "watchlist.tab.ETFs", row: "watchlist.row.hk:03032", symbol: "03032", name: "恒生科技ETF", price: "4.812"),
            (tab: "watchlist.tab.美股", row: "watchlist.row.us:NVDA", symbol: "NVDA", name: "英伟达", price: "142.61"),
            (tab: "watchlist.tab.ETFs", row: "watchlist.row.us:VOO", symbol: "VOO", name: "先锋标普500ETF", price: "512.33"),
            (tab: "watchlist.tab.沪深", row: "watchlist.row.cn:300750", symbol: "300750", name: "宁德时代", price: "189.610"),
            (tab: "watchlist.tab.ETFs", row: "watchlist.row.cn:513100", symbol: "513100", name: "纳指100ETF", price: "1.482"),
            (tab: "watchlist.tab.自定义", row: "watchlist.row.crypto:BTC/USD", symbol: "BTC/USD", name: "比特币/美元", price: "66666.61")
        ]

        for item in cases {
            waitFor(item.tab).tap()
            tapWatchlistRow(item.row)

            XCTAssertTrue(waitFor("stockDetail.page").exists)
            waitFor("stockDetail.bottomActionBar.trade").tap()
            assertStockOrderPrefill(
                symbol: item.symbol,
                name: item.name,
                price: item.price
            )

            waitFor("stockOrder.navbar.back").tap()
            XCTAssertTrue(waitFor("stockDetail.page").exists)
            waitFor("stockDetail.navbar.back").tap()
            XCTAssertTrue(waitFor("watchlist.root").exists)
        }
    }

    func testStockDetailTradeUsesCurrentScrollInstrument() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")

        XCTAssertTrue(waitFor("stockDetail.page").exists)
        waitFor("stockDetail.bottomActionBar.scroll").tap()

        let scrollRoot = waitFor("stockDetail.scroll.root")
        let secondSymbol = waitFor("stockDetail.scroll.symbol.us:AAPL")
        secondSymbol.tap()
        waitForCommittedInstrument("us:AAPL")
        waitForParentCommittedInstrument("us:AAPL")

        tapCurrentScrollCardNavbar(app)
        waitForDisappearance(scrollRoot)
        XCTAssertTrue(waitFor("stockDetail.page").exists)
        XCTAssertTrue(waitFor("stockDetail.navbar.title").label.contains("AAPL"))

        waitFor("stockDetail.bottomActionBar.trade").tap()
        assertStockOrderPrefill(
            symbol: "AAPL",
            name: "苹果",
            price: "212.45"
        )
    }

    func testStockDetailEdgeSwipeBackReturnsToWatchlist() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")

        XCTAssertTrue(waitFor("stockDetail.page").exists)
        performHorizontalDrag(fromX: 0.01, toX: 0.82)

        XCTAssertTrue(
            waitFor("watchlist.root").exists,
            "A leading-edge drag should pop the detail page"
        )
    }

    func testStockDetailEdgeSwipeCancellationKeepsRoute() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")

        let detail = waitFor("stockDetail.page")
        performHorizontalDrag(fromX: 0.01, toX: 0.18)

        XCTAssertTrue(
            detail.waitForExistence(timeout: 3),
            "A short, cancelled drag must keep the detail route active"
        )
        XCTAssertTrue(waitFor("stockDetail.bottomActionBar.trade").exists)
    }

    func testStockDetailScrollDismissRestoresEdgeSwipeAcrossMarkets() throws {
        enterWatchlist()

        let cases = [
            (tab: "watchlist.tab.美股", row: "watchlist.row.us:NVDA"),
            (tab: "watchlist.tab.港股", row: "watchlist.row.hk:09988")
        ]

        for item in cases {
            waitFor(item.tab).tap()
            tapWatchlistRow(item.row)

            XCTAssertTrue(waitFor("stockDetail.page").exists)
            waitFor("stockDetail.bottomActionBar.scroll").tap()

            let scroll = waitFor("stockDetail.scroll.root")
            waitFor("stockDetail.scroll.close").tap()
            waitForDisappearance(scroll)
            XCTAssertTrue(waitFor("stockDetail.page").exists)

            performHorizontalDrag(fromX: 0.01, toX: 0.82)
            XCTAssertTrue(
                waitFor("watchlist.root").exists,
                "Closing Scroll must restore the edge pop for \(item.row)"
            )
        }
    }

    func testStockDetailScrollSelectionAndCancelledSwipeKeepBackSwipeHealthy() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")

        XCTAssertTrue(waitFor("stockDetail.page").exists)
        waitFor("stockDetail.bottomActionBar.scroll").tap()

        let scroll = waitFor("stockDetail.scroll.root")
        waitFor("stockDetail.scroll.symbol.us:AAPL").tap()
        waitForCommittedInstrument("us:AAPL")
        waitForParentCommittedInstrument("us:AAPL")

        waitFor("stockDetail.scroll.close").tap()
        waitForDisappearance(scroll)

        // A cancelled native pop must not leave the recognizer disabled for
        // the following completed pop.
        performHorizontalDrag(fromX: 0.01, toX: 0.18)
        XCTAssertTrue(waitFor("stockDetail.page").exists)

        performHorizontalDrag(fromX: 0.01, toX: 0.82)
        XCTAssertTrue(waitFor("watchlist.root").exists)
    }

    func testStockDetailScrollExitPreservesCenterPagerAfterInstrumentChange() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")

        XCTAssertTrue(waitFor("stockDetail.page").exists)
        waitFor("stockDetail.bottomActionBar.scroll").tap()

        let scroll = waitFor("stockDetail.scroll.root")
        waitFor("stockDetail.scroll.symbol.us:AAPL").tap()
        waitForCommittedInstrument("us:AAPL")
        waitForParentCommittedInstrument("us:AAPL")
        waitFor("stockDetail.scroll.close").tap()
        waitForDisappearance(scroll)

        let analysisTab = waitFor("stockDetail.page.headerTab.analysis")
        analysisTab.tap()
        XCTAssertTrue(analysisTab.isSelected)
        sleep(1)

        performHorizontalDrag(fromX: 0.52, toX: 0.97)

        XCTAssertTrue(waitFor("stockDetail.page").exists)
        XCTAssertTrue(
            waitFor("stockDetail.page.headerTab.etf").isSelected,
            "The rebuilt detail pager must keep center-swipe behavior after Scroll"
        )
    }

    func testStockDetailScrollRepeatedOpenChangeCloseKeepsBackSwipe() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")

        XCTAssertTrue(waitFor("stockDetail.page").exists)

        waitFor("stockDetail.bottomActionBar.scroll").tap()
        var scroll = waitFor("stockDetail.scroll.root")
        waitFor("stockDetail.scroll.symbol.us:AAPL").tap()
        waitForCommittedInstrument("us:AAPL")
        waitForParentCommittedInstrument("us:AAPL")
        waitFor("stockDetail.scroll.close").tap()
        waitForDisappearance(scroll)

        waitFor("stockDetail.bottomActionBar.scroll").tap()
        scroll = waitFor("stockDetail.scroll.root")
        swipeCurrentScrollCardUp(app)
        waitForCommittedInstrument("us:TSLA")
        waitForParentCommittedInstrument("us:TSLA")
        waitFor("stockDetail.scroll.close").tap()
        waitForDisappearance(scroll)

        performHorizontalDrag(fromX: 0.01, toX: 0.82)
        XCTAssertTrue(
            waitFor("watchlist.root").exists,
            "Repeated Scroll presentation must not leave edge pop disabled"
        )
    }

    func testStockOrderSystemEdgeSwipeBackReturnsToDetail() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")
        waitFor("stockDetail.bottomActionBar.trade").tap()
        assertStockOrderPrefill(symbol: "NVDA", name: "英伟达", price: "142.61")

        performHorizontalDrag(fromX: 0.01, toX: 0.82)

        XCTAssertTrue(
            waitFor("stockDetail.page").exists,
            "The order page should use the native edge pop and return to detail"
        )
        let orderPage = app.descendants(matching: .any)["stockOrder.demo"].firstMatch
        let goneExpectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"),
            object: orderPage
        )
        XCTAssertEqual(XCTWaiter.wait(for: [goneExpectation], timeout: 3), .completed)
    }

    func testStockOrderEdgeSwipeWithKeyboardReturnsToDetail() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")
        waitFor("stockDetail.bottomActionBar.trade").tap()

        let priceField = app.textFields["stockOrder.priceInput.field"].firstMatch
        XCTAssertTrue(priceField.waitForExistence(timeout: 5), "Missing order price field")
        priceField.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3), "Keyboard did not appear")

        performHorizontalDrag(fromX: 0.01, toX: 0.82)

        XCTAssertTrue(
            waitFor("stockDetail.page").exists,
            "An edge back swipe must not get stuck while the keyboard is visible"
        )
    }

    func testStockOrderConfirmationCardBlocksBackSwipeUntilDismissed() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")
        waitFor("stockDetail.bottomActionBar.trade").tap()

        waitFor("stockOrder.tradeActionBar.buy").tap()
        XCTAssertTrue(waitFor("stockOrder.confirmationSheet").exists)

        performHorizontalDrag(fromX: 0.01, toX: 0.82)
        XCTAssertTrue(
            waitFor("stockOrder.confirmationSheet").exists,
            "The confirmation card must own the interaction before navigation can pop"
        )

        waitFor("stockOrder.confirmationSheet.button.cancel").tap()
        XCTAssertTrue(waitFor("stockOrder.demo").exists)

        performHorizontalDrag(fromX: 0.01, toX: 0.82)
        XCTAssertTrue(waitFor("stockDetail.page").exists)
    }

    func testWatchlistRootRejectsBackSwipe() throws {
        enterWatchlist()

        performHorizontalDrag(fromX: 0.01, toX: 0.82)

        XCTAssertTrue(waitFor("watchlist.root").exists)
    }

    func testStockDetailCenterSwipeUsesPagerInsteadOfNavigationPop() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")

        let analysisTab = waitFor("stockDetail.page.headerTab.analysis")
        analysisTab.tap()
        XCTAssertTrue(analysisTab.isSelected)
        sleep(1)

        // Detail pages opt into edge-only navigation, so a center swipe is
        // left to the TabView pager and must not pop the navigation route.
        performHorizontalDrag(fromX: 0.52, toX: 0.97)

        XCTAssertTrue(waitFor("stockDetail.page").exists)
        XCTAssertTrue(
            waitFor("stockDetail.page.headerTab.etf").isSelected,
            "A center right swipe should page to the preceding detail tab, not pop detail"
        )
    }

    func testScrollIgnoresNavigationBackSwipe() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")
        waitFor("stockDetail.bottomActionBar.scroll").tap()

        let scroll = waitFor("stockDetail.scroll.root")
        performHorizontalDrag(fromX: 0.01, toX: 0.82)

        XCTAssertTrue(
            scroll.waitForExistence(timeout: 3),
            "Scroll is a full-screen cover and must not be closed by navigation back"
        )
    }

    func testStockDetailScrollUsesWatchlistSnapshotAndExitsToSelectedInstrument() throws {
        enterWatchlist()

        let firstRow = waitFor("watchlist.row.us:NVDA")
        XCTAssertTrue(firstRow.isHittable)
        firstRow.tap()

        XCTAssertTrue(waitFor("stockDetail.page").exists)
        waitFor("stockDetail.bottomActionBar.scroll").tap()

        let scrollRoot = waitFor("stockDetail.scroll.root")
        XCTAssertTrue(waitFor("stockDetail.scroll.close").exists)
        let firstSymbol = waitFor("stockDetail.scroll.symbol.us:NVDA")
        XCTAssertTrue(firstSymbol.isSelected)
        waitForCommittedInstrument("us:NVDA")
        waitForParentCommittedInstrument("us:NVDA")
        XCTAssertFalse(
            app.descendants(matching: .any)["stockDetail.scroll.symbol.fund:LU012376428"].exists,
            "Funds must not enter the Scroll snapshot"
        )

        let secondSymbol = waitFor("stockDetail.scroll.symbol.us:AAPL")
        secondSymbol.tap()
        let selectedExpectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "selected == true"),
            object: secondSymbol
        )
        XCTAssertEqual(
            XCTWaiter.wait(for: [selectedExpectation], timeout: 2),
            .completed,
            "The symbol bar should select the fast-jumped instrument"
        )
        waitForCommittedInstrument("us:AAPL")
        waitForParentCommittedInstrument("us:AAPL")

        let thirdSymbol = waitFor("stockDetail.scroll.symbol.us:TSLA")
        swipeCurrentScrollCardUp(app)
        let swipeExpectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "selected == true"),
            object: thirdSymbol
        )
        XCTAssertEqual(
            XCTWaiter.wait(for: [swipeExpectation], timeout: 2),
            .completed,
            "An upward swipe should advance to the next instrument"
        )
        waitForCommittedInstrument("us:TSLA")
        waitForParentCommittedInstrument("us:TSLA")

        waitFor("stockDetail.scroll.close").tap()
        waitForDisappearance(scrollRoot)
        XCTAssertTrue(waitFor("stockDetail.page").exists)
        XCTAssertTrue(
            waitFor("stockDetail.navbar.title").label.contains("TSLA"),
            "Exiting Scroll should keep the currently viewed instrument"
        )
    }

    func testStockDetailScrollCurrentCardTapExitsToSelectedInstrument() throws {
        enterWatchlist()

        let firstRow = waitFor("watchlist.row.us:NVDA")
        XCTAssertTrue(firstRow.isHittable)
        firstRow.tap()

        XCTAssertTrue(waitFor("stockDetail.page").exists)
        waitFor("stockDetail.bottomActionBar.scroll").tap()

        let scrollRoot = waitFor("stockDetail.scroll.root")
        let secondSymbol = waitFor("stockDetail.scroll.symbol.us:AAPL")
        secondSymbol.tap()
        waitForCommittedInstrument("us:AAPL")
        waitForParentCommittedInstrument("us:AAPL")

        tapCurrentScrollCardNavbar(app)
        waitForDisappearance(scrollRoot)
        XCTAssertTrue(waitFor("stockDetail.page").exists)
        XCTAssertTrue(
            waitFor("stockDetail.navbar.title").label.contains("AAPL"),
            "Tapping the current Scroll card should exit to the selected instrument"
        )

        performHorizontalDrag(fromX: 0.01, toX: 0.82)
        XCTAssertTrue(waitFor("watchlist.root").exists)
    }

    func testStockDetailScrollLeftSwipeOpensOrderForCurrentInstrument() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")

        XCTAssertTrue(waitFor("stockDetail.page").exists)
        waitFor("stockDetail.bottomActionBar.scroll").tap()

        _ = waitFor("stockDetail.scroll.root")
        waitForCommittedInstrument("us:NVDA")

        // A partial left drag should finish from its current position; there
        // is no distance-to-commit threshold.
        swipeCurrentScrollCardToOrder(app, fromX: 0.86, toX: 0.50)

        let transitionProgress = app.staticTexts["stockDetail.scroll.orderTransition.progress"].firstMatch
        XCTAssertTrue(
            transitionProgress.waitForExistence(timeout: 3),
            "Scroll should expose transition progress only in UI-test builds"
        )
        XCTAssertEqual(Double(transitionProgress.label) ?? -1, 1, accuracy: 0.01)
        let transitionDuration = app.staticTexts["stockDetail.scroll.orderTransition.duration"].firstMatch
        XCTAssertTrue(transitionDuration.waitForExistence(timeout: 3))
        XCTAssertGreaterThan(Double(transitionDuration.label) ?? -1, 0)

        assertStockOrderPrefill(
            symbol: "NVDA",
            name: "英伟达",
            price: "142.61"
        )

        // The order page owns its symbol selection. Changing it must not
        // mutate the Scroll card that is still underneath this page.
        waitFor("stockOrder.symbolInput.selectedSymbol").tap()
        // The composed search box exposes its text-field role under the
        // container identifier.
        let query = app.textFields["stockOrder.symbolSearchSheet.searchBox"].firstMatch
        XCTAssertTrue(query.waitForExistence(timeout: 5), "Missing order symbol search field")
        query.tap()
        query.typeText("09988")
        waitFor("stockOrder.symbolSearchSheet.result.09988").tap()
        XCTAssertEqual(waitFor("stockOrder.debug.status.symbol").label, "09988")

        performHorizontalDrag(fromX: 0.01, toX: 0.82)
        XCTAssertFalse(app.otherElements["stockOrder.demo"].firstMatch.exists)
        XCTAssertTrue(waitFor("stockDetail.scroll.root").exists)
        waitForCommittedInstrument("us:NVDA")
        // Re-entering also verifies the underlying deck remains on-screen.
        swipeCurrentScrollCardToOrder(app, fromX: 0.86, toX: 0.14)
        assertStockOrderPrefill(symbol: "NVDA", name: "英伟达", price: "142.61")
        waitFor("stockOrder.navbar.back").tap()
        waitForCommittedInstrument("us:NVDA")
    }

    func testStockDetailScrollLeftSwipeFromAnywhereTracksFinger() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")
        waitFor("stockDetail.bottomActionBar.scroll").tap()
        waitForCommittedInstrument("us:NVDA")

        // The chart owns its own gestures; StockDetailChartUITests covers
        // that exception. Test multiple non-chart card positions here.
        let origins: [(String, CGFloat, CGFloat, ScrollCardTestArea)] = [
            ("center quote", 0.60, 0.20, .quote),
            ("left quote", 0.28, 0.04, .quote),
            ("header", 0.62, 0.20, .navbar),
            ("right quote", 0.72, 0.30, .quote)
        ]
        for (region, startX, endX, area) in origins {
            let start = currentScrollCardPoint(app, windowX: startX, area: area)
            let end = start.withOffset(CGVector(dx: (endX - startX) * app.windows.firstMatch.frame.width, dy: 0))
            start.press(forDuration: 0.01, thenDragTo: end, withVelocity: 160, thenHoldForDuration: 0.1)
            XCTAssertTrue(waitFor("stockOrder.demo").exists, "Entry failed from \(region)")
            XCTAssertEqual(waitFor("stockOrder.debug.status.symbol").label, "NVDA")
            let samples = app.staticTexts["stockDetail.scroll.orderTransition.renderedDragSamples"].firstMatch
            let span = app.staticTexts["stockDetail.scroll.orderTransition.renderedDragSpan"].firstMatch
            XCTAssertTrue(samples.waitForExistence(timeout: 3))
            XCTAssertGreaterThan(Int(samples.label) ?? 0, 1, "No intermediate rendered frames from \(region)")
            XCTAssertGreaterThan(Double(span.label) ?? 0, 0.05, "Page did not move with the finger from \(region)")
            waitFor("stockOrder.navbar.back").tap()
            waitForCommittedInstrument("us:NVDA")
        }
    }

    func testStockDetailScrollShortLeftSwipeCommitsWithoutDistanceThreshold() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")

        waitFor("stockDetail.bottomActionBar.scroll").tap()
        _ = waitFor("stockDetail.scroll.root")

        // The drag is intentionally only a few percent of the viewport. The
        // gesture still needs enough movement to lock to the horizontal axis,
        // but entry itself must not require a commit-distance threshold.
        swipeCurrentScrollCardToOrder(app, fromX: 0.86, toX: 0.82)

        assertStockOrderPrefill(
            symbol: "NVDA",
            name: "英伟达",
            price: "142.61"
        )
        // UIKit correctly hides the presenting page from accessibility while
        // the order route is on top. Verify the preserved Scroll after
        // dismissal instead of requiring both routes in the accessible tree.
        waitFor("stockOrder.navbar.back").tap()
        XCTAssertTrue(waitFor("stockDetail.scroll.root").exists)
        waitForCommittedInstrument("us:NVDA")
    }

    func testStockDetailScrollOrderConfirmationBlocksExternalReturnSwipe() throws {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")

        waitFor("stockDetail.bottomActionBar.scroll").tap()
        _ = waitFor("stockDetail.scroll.root")
        swipeCurrentScrollCardToOrder(app, fromX: 0.86, toX: 0.50)
        assertStockOrderPrefill(
            symbol: "NVDA",
            name: "英伟达",
            price: "142.61"
        )

        waitFor("stockOrder.tradeActionBar.buy").tap()
        XCTAssertTrue(waitFor("stockOrder.confirmationSheet").exists)

        performHorizontalDrag(fromX: 0.01, toX: 0.82)
        XCTAssertTrue(
            waitFor("stockOrder.confirmationSheet").exists,
            "The confirmation card must block the Scroll-hosted order return swipe"
        )

        waitFor("stockOrder.confirmationSheet.button.cancel").tap()
        XCTAssertTrue(waitFor("stockOrder.demo").exists)

        performHorizontalDrag(fromX: 0.01, toX: 0.82)
        XCTAssertTrue(waitFor("stockDetail.scroll.root").exists)
        waitForCommittedInstrument("us:NVDA")
    }

    func testStockDetailScrollAdjacentCardTapExitsToTappedInstrument() throws {
        enterWatchlist()

        let firstRow = waitFor("watchlist.row.us:NVDA")
        XCTAssertTrue(firstRow.isHittable)
        firstRow.tap()

        XCTAssertTrue(waitFor("stockDetail.page").exists)
        waitFor("stockDetail.bottomActionBar.scroll").tap()

        let scrollRoot = waitFor("stockDetail.scroll.root")
        let nextCard = waitFor("stockDetail.scroll.card.next")
        let appFrame = app.windows.firstMatch.frame
        XCTAssertTrue(nextCard.frame.intersects(appFrame), "The next-card peek should be visible")

        nextCard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap()
        waitForParentCommittedInstrument("us:AAPL")
        waitForDisappearance(scrollRoot)
        XCTAssertTrue(waitFor("stockDetail.page").exists)
        XCTAssertTrue(
            waitFor("stockDetail.navbar.title").label.contains("AAPL"),
            "Tapping the next Scroll card should exit to that instrument"
        )

        performHorizontalDrag(fromX: 0.01, toX: 0.82)
        XCTAssertTrue(waitFor("watchlist.root").exists)
    }

    func testStockDetailScrollQuoteExpansionIsSharedPersistedAndIndependent() throws {
        enterWatchlist()

        let firstRow = waitFor("watchlist.row.us:NVDA")
        XCTAssertTrue(firstRow.isHittable)
        firstRow.tap()

        XCTAssertTrue(waitFor("stockDetail.page").exists)
        waitFor("stockDetail.bottomActionBar.scroll").tap()

        let scrollRoot = waitFor("stockDetail.scroll.root")
        XCTAssertFalse(
            scrollRoot.descendants(matching: .any)
                .matching(identifier: "stockDetail.page.headerTabs")
                .firstMatch
                .exists,
            "Scroll should not render the DetailPage tab bar"
        )
        let expansionButtons = scrollRoot
            .descendants(matching: .button)
            .matching(identifier: "stockDetail.quoteData.expand")
        XCTAssertGreaterThanOrEqual(
            expansionButtons.count,
            1,
            "Scroll should expose the current card's QuoteData expansion control"
        )

        let expansion = expansionButtons.firstMatch
        XCTAssertTrue(expansion.waitForExistence(timeout: 5))
        XCTAssertEqual(
            expansion.value as? String,
            "已展开",
            "Scroll QuoteData should be expanded by default"
        )
        expansion.tap()
        XCTAssertTrue(waitFor("stockDetail.scroll.root").exists)

        for index in 0..<expansionButtons.count {
            XCTAssertEqual(
                expansionButtons.element(boundBy: index).value as? String,
                "已收起",
                "All visible Scroll cards should share the collapsed state"
            )
        }

        expansion.tap()
        for index in 0..<expansionButtons.count {
            XCTAssertEqual(
                expansionButtons.element(boundBy: index).value as? String,
                "已展开",
                "All visible Scroll cards should share the expanded state"
            )
        }

        waitFor("stockDetail.scroll.symbol.us:AAPL").tap()
        waitForCommittedInstrument("us:AAPL")
        XCTAssertEqual(
            expansionButtons.firstMatch.value as? String,
            "已展开",
            "Changing instruments must preserve the shared Scroll expansion state"
        )

        waitFor("stockDetail.scroll.close").tap()
        waitForDisappearance(scrollRoot)
        let detailExpansion = app.buttons["stockDetail.quoteData.expand"].firstMatch
        XCTAssertTrue(detailExpansion.waitForExistence(timeout: 5))
        XCTAssertEqual(
            detailExpansion.value as? String,
            "已收起",
            "Scroll expansion must not expand the underlying DetailPage"
        )

        waitFor("stockDetail.bottomActionBar.scroll").tap()
        let reopenedScroll = waitFor("stockDetail.scroll.root")
        let reopenedCurrentCard = reopenedScroll
            .descendants(matching: .any)
            .matching(identifier: "stockDetail.scroll.card.current")
            .firstMatch
        XCTAssertTrue(reopenedCurrentCard.waitForExistence(timeout: 5))
        let reopenedExpansion = reopenedCurrentCard
            .descendants(matching: .button)
            .matching(identifier: "stockDetail.quoteData.expand")
            .firstMatch
        XCTAssertTrue(reopenedExpansion.waitForExistence(timeout: 5))
        XCTAssertEqual(
            reopenedExpansion.value as? String,
            "已展开",
            "Scroll expansion should be restored from local storage"
        )

        reopenedExpansion.tap()
        XCTAssertEqual(reopenedExpansion.value as? String, "已收起")
    }

    func testWatchlistInAppNotificationMatchesViewport() throws {
        enterWatchlist()

        waitFor("watchlist.debug.open").tap()
        let notificationToggle = app.switches["watchlist.debug.inAppNotification"]
        XCTAssertTrue(notificationToggle.waitForExistence(timeout: 8))
        notificationToggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()

        let debugPanel = waitFor("watchlist.debug.panel")
        let sheetGrabber = app.buttons["Sheet Grabber"]
        XCTAssertTrue(sheetGrabber.waitForExistence(timeout: 5), "Missing sheet grabber")
        sheetGrabber.swipeDown()
        waitForDisappearance(debugPanel)

        let banner = waitFor("inAppNotification.tradeBanner")
        assertInAppNotificationFrame(banner)
    }

    func testWatchlistSelectionGlassTracksHorizontalPaging() throws {
        enterWatchlist()

        let allTab = waitFor("watchlist.tab.全部")
        let hongKongTab = waitFor("watchlist.tab.港股")
        XCTAssertTrue(allTab.isSelected)

        app.swipeLeft()

        let selectionExpectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "selected == true"),
            object: hongKongTab
        )
        XCTAssertEqual(
            XCTWaiter.wait(for: [selectionExpectation], timeout: 5),
            .completed,
            "The selected HeaderTab should follow horizontal paging"
        )
        XCTAssertFalse(allTab.isSelected)
        XCTAssertTrue(hongKongTab.isSelected)
    }

    func testTradeInAppNotificationRepeatsAndStops() throws {
        enterTrade()

        let debugButton = waitFor("trade.debug.open")
        debugButton.tap()
        toggleDebugSwitch("trade.debug.inAppNotification")
        dismissDebugPanel()
        XCTAssertEqual(
            waitFor("trade.debug.status.inAppNotification").label,
            "INAPP_ENABLED"
        )

        let banner = waitFor("inAppNotification.tradeBanner")
        assertInAppNotificationFrame(banner)

        sleep(4)
        XCTAssertTrue(banner.exists, "Banner should remain visible for five seconds")
        XCTAssertTrue(
            waitUntilDisappears(banner, timeout: 8),
            "Banner should exit before the next repeated notification"
        )
        XCTAssertTrue(
            banner.waitForExistence(timeout: 3),
            "Banner should reappear one second after its exit animation"
        )
        XCTAssertTrue(
            waitUntilDisappears(banner, timeout: 8),
            "The repeated banner should eventually leave the viewport"
        )

        openTradeDebugPanelWhileNotificationsRepeat()
        toggleDebugSwitch("trade.debug.inAppNotification")
        dismissDebugPanel()
        XCTAssertEqual(
            waitFor("trade.debug.status.inAppNotification").label,
            "INAPP_DISABLED"
        )

        XCTAssertTrue(
            waitUntilDisappears(banner, timeout: 3),
            "Disabling the simulation should dismiss the current banner"
        )
        sleep(2)
        XCTAssertFalse(banner.exists, "Banner must not restart after the toggle is disabled")
    }

    func testTradeInAppNotificationTouchResetsCountdownAndSwipeUpDismisses() throws {
        enterTrade()

        waitFor("trade.debug.open").tap()
        toggleDebugSwitch("trade.debug.inAppNotification")
        dismissDebugPanel()

        let banner = waitFor("inAppNotification.tradeBanner")
        sleep(4)
        banner.press(forDuration: 1)

        sleep(4)
        XCTAssertTrue(
            banner.exists,
            "Touching the banner should restart its five-second dismissal countdown"
        )

        banner.swipeUp()
        if !waitUntilDisappears(banner, timeout: 1) {
            let start = banner.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
            let end = banner.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1))
            start.press(
                forDuration: 0.1,
                thenDragTo: end,
                withVelocity: .fast,
                thenHoldForDuration: 0
            )
        }
        XCTAssertTrue(
            waitUntilDisappears(banner, timeout: 3),
            "Swiping the banner up should dismiss it"
        )
        XCTAssertTrue(
            banner.waitForExistence(timeout: 3),
            "A manually dismissed banner should continue the enabled simulation cycle"
        )
    }

    func testTradeMultipleInAppNotificationsReplaceCurrentBanner() throws {
        enterTrade()

        waitFor("trade.debug.open").tap()
        toggleDebugSwitch("trade.debug.inAppNotification")
        toggleDebugSwitch("trade.debug.inAppNotificationMultiple")
        dismissDebugPanel()

        XCTAssertEqual(
            waitFor("trade.debug.status.inAppNotificationMultiple").label,
            "INAPP_MULTIPLE_ENABLED"
        )

        let firstMessage = waitFor("inAppNotification.tradeBanner").label
        sleep(3)

        let replacementBanner = waitFor("inAppNotification.tradeBanner")
        XCTAssertNotEqual(
            replacementBanner.label,
            firstMessage,
            "A new simulated message should replace the currently displayed banner"
        )
        assertInAppNotificationFrame(replacementBanner)
    }

    func testMarketColorPreferenceIsSharedAndPersistsAcrossLaunches() throws {
        let control = app.descendants(matching: .any)["debug.marketColors"].firstMatch
        enterWatchlist()
        waitFor("watchlist.debug.open").tap()
        XCTAssertTrue(control.waitForExistence(timeout: 8))
        guard let original = selectedMarketColor() else { return }
        let changed = !original
        // Restore the existing preference, including when a later assertion fails.
        addTeardownBlock { [app] in
            guard let app else { return }
            if app.state != .runningForeground { app.launch() }
            let control = app.descendants(matching: .any)["debug.marketColors"].firstMatch
            if !control.exists {
                let back = app.descendants(matching: .any)["stockDetail.navbar.back"].firstMatch
                if back.exists && back.isHittable { back.tap() }
                let tab = app.descendants(matching: .any)["mainTab.tab1"].firstMatch
                if tab.waitForExistence(timeout: 5) { tab.tap() }
                let open = app.descendants(matching: .any)["watchlist.debug.open"].firstMatch
                if open.waitForExistence(timeout: 5) { open.tap() }
            }
            if control.waitForExistence(timeout: 5) {
                let option = app.buttons[original ? "debug.marketColors.greenUp" : "debug.marketColors.redUp"].firstMatch
                if option.exists && !option.isSelected { option.tap() }
            }
        }

        dismissWatchlistDebugPanel()
        waitFor("watchlist.tab.港股").tap()
        assertWatchlistMarketColors(reversed: original)
        waitFor("watchlist.debug.open").tap()
        XCTAssertTrue(control.waitForExistence(timeout: 8))
        selectMarketColor(reversed: changed)
        dismissWatchlistDebugPanel()
        assertWatchlistMarketColors(reversed: changed)

        enterTrade()
        waitFor("trade.debug.open").tap()
        XCTAssertTrue(control.waitForExistence(timeout: 8))
        assertMarketColorSelected(reversed: changed)
        selectMarketColor(reversed: original)
        waitFor("trade.debug.close").tap()

        selectMainTab("mainTab.tab3")
        waitFor("market.debug.open").tap()
        XCTAssertTrue(control.waitForExistence(timeout: 8))
        assertMarketColorSelected(reversed: original)
        selectMarketColor(reversed: changed)
        waitFor("market.debug.close").tap()

        selectMainTab("mainTab.tab5")
        waitFor("news.debug.open").tap()
        XCTAssertTrue(control.waitForExistence(timeout: 8))
        assertMarketColorSelected(reversed: changed)
        waitFor("news.debug.close").tap()

        app.terminate()
        app.launch()
        enterWatchlist()
        waitFor("watchlist.debug.open").tap()
        XCTAssertTrue(control.waitForExistence(timeout: 8))
        assertMarketColorSelected(reversed: changed)
    }

    private func selectedMarketColor() -> Bool? {
        let redUp = app.buttons["debug.marketColors.redUp"].firstMatch
        let greenUp = app.buttons["debug.marketColors.greenUp"].firstMatch
        guard redUp.waitForExistence(timeout: 8), greenUp.waitForExistence(timeout: 8) else {
            XCTFail("Market color options are missing")
            return nil
        }
        XCTAssertTrue(app.staticTexts["涨跌色"].exists)
        XCTAssertEqual(redUp.label, "红涨绿跌")
        XCTAssertEqual(greenUp.label, "绿涨红跌")
        guard redUp.isSelected != greenUp.isSelected else {
            XCTFail("Exactly one market color option should be selected")
            return nil
        }
        return greenUp.isSelected
    }

    private func assertMarketColorSelected(reversed: Bool) {
        let selected = app.buttons[reversed ? "debug.marketColors.greenUp" : "debug.marketColors.redUp"].firstMatch
        let other = app.buttons[reversed ? "debug.marketColors.redUp" : "debug.marketColors.greenUp"].firstMatch
        XCTAssertTrue(selected.waitForExistence(timeout: 8))
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "selected == true"), object: selected)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 5), .completed)
        XCTAssertFalse(other.isSelected, "Only one market color option should be selected")
    }

    private func selectMarketColor(reversed: Bool) {
        let option = app.buttons[reversed ? "debug.marketColors.greenUp" : "debug.marketColors.redUp"].firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 8))
        option.tap()
        assertMarketColorSelected(reversed: reversed)
    }

    private func dismissWatchlistDebugPanel() {
        let panel = waitFor("watchlist.debug.panel")
        waitFor("watchlist.debug.close").tap()
        let dismissed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: panel)
        XCTAssertEqual(XCTWaiter.wait(for: [dismissed], timeout: 5), .completed, "Watchlist debug sheet did not dismiss")
    }

    func testModalDestructiveColorDoesNotFollowMarketPreference() throws {
        enterWatchlist()
        waitFor("watchlist.debug.open").tap()
        let control = app.descendants(matching: .any)["debug.marketColors"].firstMatch
        XCTAssertTrue(control.waitForExistence(timeout: 8))
        guard let original = selectedMarketColor() else { return }
        addTeardownBlock { [app] in
            guard let app else { return }
            let presented = app.descendants(matching: .any)["modal.presented"].firstMatch
            if presented.exists {
                let cancel = presented.buttons["取消"].firstMatch
                if cancel.exists { cancel.tap() }
            }
            if app.navigationBars["新弹窗组件"].exists {
                let back = app.navigationBars.buttons.firstMatch
                if back.exists && back.isHittable { back.tap() }
            }
            let control = app.descendants(matching: .any)["debug.marketColors"].firstMatch
            if !control.exists {
                let back = app.descendants(matching: .any)["stockDetail.navbar.back"].firstMatch
                if back.exists && back.isHittable { back.tap() }
                let tab = app.descendants(matching: .any)["mainTab.tab1"].firstMatch
                if tab.waitForExistence(timeout: 5) { tab.tap() }
                let open = app.descendants(matching: .any)["watchlist.debug.open"].firstMatch
                if open.waitForExistence(timeout: 5) { open.tap() }
            }
            if control.waitForExistence(timeout: 5) {
                let option = app.buttons[original ? "debug.marketColors.greenUp" : "debug.marketColors.redUp"].firstMatch
                if option.exists && !option.isSelected { option.tap() }
            }
        }
        dismissWatchlistDebugPanel()
        assertModalDestructiveIsRed()
        returnFromModalDemo()

        enterWatchlist()
        waitFor("watchlist.debug.open").tap()
        XCTAssertTrue(control.waitForExistence(timeout: 8))
        selectMarketColor(reversed: !original)
        dismissWatchlistDebugPanel()
        assertModalDestructiveIsRed()
    }

    private func assertModalDestructiveIsRed() {
        enterModalDemo()
        let modal = showModalExample("button-12-danger")
        let button = modal.buttons["删除"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 8))
        assertSolidColorPixels(button, colors: [(254, 74, 74)], minimum: 5)
        attachModal(modal, name: "centered-modal-horizontal-red")
    }

    private func returnFromModalDemo() {
        let modal = waitFor("modal.presented")
        modal.buttons["取消"].firstMatch.tap()
        waitForDisappearance(modal)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(waitFor("compare.componentLibrary").exists)
    }

    func testCenteredModalButtonVariants() {
        enterModalDemo()

        let pair = showModalExample("button-12")
        let confirm = pair.buttons["确定"].firstMatch
        let cancel = pair.buttons["取消"].firstMatch
        XCTAssertEqual(confirm.frame.height, 44, accuracy: 1)
        XCTAssertEqual(confirm.frame.width, cancel.frame.width, accuracy: 1)
        XCTAssertEqual(confirm.frame.midY, cancel.frame.midY, accuracy: 1)
        XCTAssertEqual(confirm.frame.minX - cancel.frame.maxX, 12, accuracy: 1)
        assertSolidColorPixels(confirm, colors: [(25, 110, 255)], minimum: 100)
        assertSolidColorPixels(cancel, colors: [(239, 239, 239), (34, 34, 34)], minimum: 100)
        attachModal(pair, name: "centered-modal-horizontal-default")
        confirm.press(forDuration: 3)
        waitForDisappearance(pair)

        let disabledBlue = showModalExample("button-12-disabled")
        let disabledConfirm = disabledBlue.buttons["确定"].firstMatch
        XCTAssertTrue(disabledConfirm.exists)
        XCTAssertFalse(disabledConfirm.isEnabled)
        disabledConfirm.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(disabledBlue.exists, "Tapping the disabled action must keep the modal open")
        attachModal(disabledBlue, name: "centered-modal-disabled-blue")
        disabledBlue.buttons["取消"].firstMatch.tap()
        waitForDisappearance(disabledBlue)

        let emphasized = showModalExample("button-21-danger")
        let emphasizedAction = emphasized.buttons["删除"].firstMatch
        let emphasizedCancel = emphasized.buttons["取消"].firstMatch
        XCTAssertLessThan(emphasizedAction.frame.maxY, emphasizedCancel.frame.minY)
        assertSolidColorPixels(emphasizedAction, colors: [(25, 110, 255)], minimum: 5)
        attachModal(emphasized, name: "centered-modal-vertical-blue")
        emphasizedCancel.tap()
        waitForDisappearance(emphasized)

        let disabledBlack = showModalExample("button-31-disabled")
        let disabledBlackAction = disabledBlack.buttons["确定"].firstMatch
        XCTAssertTrue(disabledBlackAction.exists)
        XCTAssertFalse(disabledBlackAction.isEnabled)
        attachModal(disabledBlack, name: "centered-modal-disabled-black")
        disabledBlack.buttons["取消"].firstMatch.tap()
        waitForDisappearance(disabledBlack)
    }

    func testModalTransparentAndOutlineDisabledStates() {
        enterModalDemo()

        let normalModal = showModalExample("button-12-danger")
        let normal = normalModal.buttons["删除"].firstMatch
        XCTAssertTrue(normal.isEnabled)
        let normalImage = normal.screenshot().image
        attachModal(normalModal, name: "modal-transparent-normal")
        // Hold long enough for the simulator recording to capture the real pressed state.
        normal.press(forDuration: 3)
        waitForDisappearance(normalModal)

        let disabledModal = showModalExample("button-12-transparent-disabled")
        let disabled = disabledModal.buttons["删除"].firstMatch
        XCTAssertFalse(disabled.isEnabled)
        let disabledImage = disabled.screenshot().image
        attachModal(disabledModal, name: "modal-transparent-disabled")
        assertTransparentDisabledPixels(normal: normalImage, disabled: disabledImage)
        disabled.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(disabledModal.exists, "Disabled transparent action must not dismiss")
        disabledModal.buttons["取消"].firstMatch.tap()
        waitForDisappearance(disabledModal)

        let outline = showModalExample("button-12-outline")
        XCTAssertTrue(outline.buttons["取消"].firstMatch.isEnabled)
        let disabledOutline = outline.buttons["确定"].firstMatch
        XCTAssertFalse(disabledOutline.isEnabled)
        attachModal(outline, name: "modal-outline-normal-and-disabled")
        disabledOutline.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(outline.exists, "Disabled outline action must not dismiss")
        outline.buttons["取消"].firstMatch.press(forDuration: 3)
        waitForDisappearance(outline)
    }

    private func assertTransparentDisabledPixels(normal: UIImage, disabled: UIImage) {
        func rgba(_ image: UIImage) -> (Int, Int, [UInt8])? {
            guard let cg = image.cgImage else { return nil }
            let width = cg.width, height = cg.height
            var data = [UInt8](repeating: 0, count: width * height * 4)
            let success = data.withUnsafeMutableBytes { bytes -> Bool in
                guard let context = CGContext(data: bytes.baseAddress, width: width, height: height,
                    bitsPerComponent: 8, bytesPerRow: width * 4,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)
                else { return false }
                context.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
                return true
            }
            return success ? (width, height, data) : nil
        }
        guard let (width, height, a) = rgba(normal), let (w, h, b) = rgba(disabled), width == w, height == h else {
            XCTFail("Button screenshots could not be compared")
            return
        }
        // This point is inside the fill but away from the text and rounded corners.
        let sample = ((height / 2) * width + width / 4) * 4
        for channel in 0..<3 {
            XCTAssertEqual(Int(a[sample + channel]), Int(b[sample + channel]), accuracy: 2,
                           "Disabled transparent background must remain unchanged")
        }
        // Compare total distance from the same background in the central text region.
        var normalInk = 0, disabledInk = 0
        for y in height / 4..<height * 3 / 4 {
            for x in width * 2 / 5..<width * 3 / 5 {
                let i = (y * width + x) * 4
                for channel in 0..<3 {
                    normalInk += abs(Int(a[i + channel]) - Int(a[sample + channel]))
                    disabledInk += abs(Int(b[i + channel]) - Int(b[sample + channel]))
                }
            }
        }
        XCTAssertGreaterThan(normalInk, 1000, "Expected visible normal text")
        XCTAssertEqual(Double(disabledInk) / Double(normalInk), 0.5, accuracy: 0.1,
                       "Disabled transparent text should have half opacity")
    }

    func testCenteredModalScrollableContentAndSlots() {
        enterModalDemo()

        for (id, heightLimit) in [("limit-320", CGFloat(424)), ("limit-320-phone", CGFloat(536))] {
            let modal = showModalExample(id)
            attachModal(modal, name: "centered-modal-\(id)")
            let content = modal.scrollViews["modal.content.scroll"].firstMatch
            XCTAssertTrue(content.exists)
            let title = modal.staticTexts["标题"].firstMatch
            let message = content.staticTexts.firstMatch
            let cancel = modal.buttons["取消"].firstMatch
            XCTAssertTrue(title.exists)
            XCTAssertTrue(message.exists)
            XCTAssertTrue(cancel.exists)
            // The modal accessibility container spans the cover, so the scroll
            // viewport gives the actual card width.
            XCTAssertEqual(content.frame.width, 320, accuracy: 1, id)
            XCTAssertEqual(title.frame.minX, message.frame.minX, accuracy: 1,
                           "Title and body must share a leading edge in \(id)")
            XCTAssertLessThanOrEqual(cancel.frame.maxY - title.frame.minY + 30, heightLimit + 1)
            if id == "limit-320-phone" {
                XCTAssertTrue(modal.buttons.matching(NSPredicate(format: "label CONTAINS %@", "香港: +852")).firstMatch.exists)
                XCTAssertTrue(modal.buttons.matching(NSPredicate(format: "label CONTAINS %@", "大陆: 400")).firstMatch.exists)
            }
            let initialMessageY = message.frame.minY
            let initialCancelY = cancel.frame.midY
            content.swipeUp()
            XCTAssertLessThan(message.frame.minY, initialMessageY - 10, "Body should scroll in \(id)")
            XCTAssertEqual(cancel.frame.midY, initialCancelY, accuracy: 1, "Action area must stay fixed in \(id)")
            cancel.tap()
            waitForDisappearance(modal)
        }

        let checkbox = showModalExample("check-off")
        let toggle = checkbox.buttons["不再显示此消息"].firstMatch
        XCTAssertEqual(toggle.value as? String, "未勾选")
        attachModal(checkbox, name: "centered-modal-checkbox-off")
        toggle.tap()
        XCTAssertEqual(toggle.value as? String, "已勾选")
        attachModal(checkbox, name: "centered-modal-checkbox-on")
        checkbox.buttons["取消"].firstMatch.tap()
        waitForDisappearance(checkbox)

        let password = showModalExample("slot-password")
        XCTAssertTrue(password.staticTexts["输入交易密码以解锁交易"].exists)
        XCTAssertTrue(password.staticTexts["忘记密码"].exists)
        attachModal(password, name: "centered-modal-password-slot")
        password.buttons["取消"].firstMatch.tap()
        waitForDisappearance(password)
    }

    private func enterModalDemo() {
        enterComponentLibrary()
        waitFor("compare.modalDemo").tap()
    }

    private func showModalExample(_ id: String) -> XCUIElement {
        let entry = app.buttons["modal.show.\(id)"].firstMatch
        let gallery = app.scrollViews["modal.gallery"].firstMatch
        XCTAssertTrue(gallery.waitForExistence(timeout: 8))
        for _ in 0..<30 where !entry.isHittable { gallery.swipeUp() }
        XCTAssertTrue(entry.isHittable, "Modal example \(id) was not reachable")
        entry.tap()
        return waitFor("modal.presented")
    }

    private func attachModal(_ modal: XCUIElement, name: String) {
        let attachment = XCTAttachment(screenshot: modal.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testStockDetailPriceArrowFollowsMarketColors() throws {
        assertStockDetailPriceArrowFollowsMarketColors(symbol: "AAPL", rises: true)
    }

    func testStockDetailFallingPriceArrowFollowsMarketColors() throws {
        assertStockDetailPriceArrowFollowsMarketColors(symbol: "TSLA", rises: false)
    }

    private func assertStockDetailPriceArrowFollowsMarketColors(symbol: String, rises: Bool) {
        enterWatchlist()
        tapWatchlistRow("watchlist.row.us:NVDA")
        waitFor("stockDetail.bottomActionBar.scroll").tap()
        let scrollRoot = waitFor("stockDetail.scroll.root")
        waitFor("stockDetail.scroll.symbol.us:AAPL").tap()
        waitForCommittedInstrument("us:AAPL")
        waitForParentCommittedInstrument("us:AAPL")
        if symbol == "TSLA" {
            swipeCurrentScrollCardUp(app)
            waitForCommittedInstrument("us:TSLA")
            waitForParentCommittedInstrument("us:TSLA")
        }
        tapCurrentScrollCardNavbar(app)
        waitForDisappearance(scrollRoot)
        XCTAssertTrue(waitFor("stockDetail.navbar.title").label.contains(symbol))

        waitFor("stockDetail.navbar.debug").tap()
        guard let original = selectedMarketColor() else { return }
        addTeardownBlock { [app] in
            guard let app else { return }
            let control = app.descendants(matching: .any)["debug.marketColors"].firstMatch
            if !control.exists {
                let debug = app.descendants(matching: .any)["stockDetail.navbar.debug"].firstMatch
                if debug.waitForExistence(timeout: 5), debug.isHittable { debug.tap() }
            }
            if control.waitForExistence(timeout: 5) {
                let option = app.buttons[original ? "debug.marketColors.greenUp" : "debug.marketColors.redUp"].firstMatch
                if option.exists && !option.isSelected { option.tap() }
            }
        }

        for reversed in [false, true] {
            selectMarketColor(reversed: reversed)
            dismissStockDetailDebugPanel()
            let expected: [(Int, Int, Int)] = rises != reversed
                ? [(254, 74, 74), (245, 61, 61)]
                : [(0, 186, 138), (5, 167, 125)]
            let arrow = waitFor("stockDetail.price.arrow")
            let price = waitFor("stockDetail.price.value")
            XCTAssertTrue(arrow.isHittable)
            XCTAssertTrue(price.isHittable)
            // Separate screenshots prevent the adjacent price from masking an incorrectly tinted arrow.
            assertSolidColorPixels(arrow, colors: expected, minimum: 2)
            assertSolidColorPixels(price, colors: expected, minimum: 5)
            waitFor("stockDetail.navbar.debug").tap()
        }
    }

    func testHongKongOrderBooksFollowMarketColors() throws {
        enterWatchlist()
        waitFor("watchlist.tab.港股").tap()
        tapWatchlistRow("watchlist.row.hk:09988")
        waitFor("stockDetail.navbar.debug").tap()
        guard let original = selectedMarketColor() else { return }
        addTeardownBlock { [app] in
            guard let app else { return }
            let control = app.descendants(matching: .any)["debug.marketColors"].firstMatch
            if !control.exists {
                let debug = app.descendants(matching: .any)["stockDetail.navbar.debug"].firstMatch
                let scroll = app.scrollViews["stockDetail.page.quotePage"].firstMatch
                if scroll.exists {
                    for _ in 0..<10 where !debug.isHittable { scroll.swipeDown() }
                }
                if debug.waitForExistence(timeout: 5), debug.isHittable { debug.tap() }
            }
            if control.waitForExistence(timeout: 5) {
                let option = app.buttons[original ? "debug.marketColors.greenUp" : "debug.marketColors.redUp"].firstMatch
                if option.exists && !option.isSelected { option.tap() }
            }
        }

        for reversed in [false, true] {
            selectMarketColor(reversed: reversed)
            dismissStockDetailDebugPanel()
            let scroll = app.scrollViews["stockDetail.page.quotePage"].firstMatch
            XCTAssertTrue(scroll.waitForExistence(timeout: 8))
            for identifier in ["stockDetail.orderBook.distribution", "stockDetail.orderBook.levels", "stockDetail.brokerOrderBook.levels"] {
                let element = app.descendants(matching: .any)[identifier].firstMatch
                for _ in 0..<12 where !element.isHittable { scroll.swipeUp() }
                XCTAssertTrue(element.isHittable, "Order book section is not visible: \(identifier)")
                assertRedGreenPixels(element, firstRegion: .left, firstIsRed: !reversed, minimum: 5)
            }
            for _ in 0..<10 { scroll.swipeDown() }
            waitFor("stockDetail.navbar.debug").tap()
        }
    }

    func testCapitalDistributionReversesRingAndFlowLabels() throws {
        enterWatchlist()
        waitFor("watchlist.tab.港股").tap()
        tapWatchlistRow("watchlist.row.hk:09988")
        waitFor("stockDetail.navbar.debug").tap()
        let control = app.descendants(matching: .any)["debug.marketColors"].firstMatch
        XCTAssertTrue(control.waitForExistence(timeout: 8))
        guard let original = selectedMarketColor() else { return }
        addTeardownBlock { [app] in
            guard let app else { return }
            let control = app.descendants(matching: .any)["debug.marketColors"].firstMatch
            if !control.exists {
                let debug = app.descendants(matching: .any)["stockDetail.navbar.debug"].firstMatch
                let scroll = app.scrollViews["stockDetail.page.quotePage"].firstMatch
                if scroll.exists {
                    for _ in 0..<10 where !debug.isHittable { scroll.swipeDown() }
                }
                if debug.waitForExistence(timeout: 5), debug.isHittable { debug.tap() }
            }
            if control.waitForExistence(timeout: 5) {
                let option = app.buttons[original ? "debug.marketColors.greenUp" : "debug.marketColors.redUp"].firstMatch
                if option.exists && !option.isSelected { option.tap() }
            }
        }
        dismissStockDetailDebugPanel()
        showCapitalDistribution()
        assertCapitalDistributionColors(reversed: original)

        let scroll = app.scrollViews["stockDetail.page.quotePage"].firstMatch
        for _ in 0..<10 { scroll.swipeDown() }
        waitFor("stockDetail.navbar.debug").tap()
        XCTAssertTrue(control.waitForExistence(timeout: 8))
        selectMarketColor(reversed: !original)
        dismissStockDetailDebugPanel()
        showCapitalDistribution()
        assertCapitalDistributionColors(reversed: !original)
    }

    private func showCapitalDistribution() {
        let scroll = app.scrollViews["stockDetail.page.quotePage"].firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: 8))
        let ring = app.descendants(matching: .any)["stockDetail.capitalDistribution.ring"].firstMatch
        let totals = app.descendants(matching: .any)["stockDetail.capitalDistribution.totals"].firstMatch
        for _ in 0..<12 where !ring.isHittable || !totals.isHittable { scroll.swipeUp() }
        XCTAssertTrue(ring.isHittable, "Capital distribution ring is not visible")
        XCTAssertTrue(totals.isHittable, "Capital distribution totals are not visible")
    }

    private func assertCapitalDistributionColors(reversed: Bool) {
        let ring = waitFor("stockDetail.capitalDistribution.ring")
        let totals = waitFor("stockDetail.capitalDistribution.totals")
        // The ring's inflow occupies the top half; outflow occupies the bottom.
        assertRedGreenPixels(ring, firstRegion: .top, firstIsRed: !reversed, minimum: 100)
        // Totals show inflow on the left and outflow on the right.
        assertRedGreenPixels(totals, firstRegion: .left, firstIsRed: !reversed, minimum: 5)
    }

    private enum ColorRegion { case top, left }

    private func assertRedGreenPixels(_ element: XCUIElement, firstRegion: ColorRegion, firstIsRed: Bool, minimum: Int) {
        guard let image = element.screenshot().image.cgImage else {
            XCTFail("Could not decode screenshot for \(element.identifier)")
            return
        }
        let width = image.width, height = image.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let rendered = pixels.withUnsafeMutableBytes { bytes -> Bool in
            guard let context = CGContext(
                data: bytes.baseAddress, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        XCTAssertTrue(rendered)
        var counts = [0, 0]
        for y in 0..<height {
            for x in 0..<width {
                let i = (y * width + x) * 4
                let r = Int(pixels[i]), g = Int(pixels[i + 1]), b = Int(pixels[i + 2])
                let first = firstRegion == .top ? y < height / 2 : x < width / 2
                let isRed = first ? firstIsRed : !firstIsRed
                if isRed ? (r > g + 40 && r > b + 40) : (g > r + 40 && g > b + 10) {
                    counts[first ? 0 : 1] += 1
                }
            }
        }
        XCTAssertGreaterThan(counts[0], minimum, "Missing expected first-region color in \(element.identifier)")
        XCTAssertGreaterThan(counts[1], minimum, "Missing expected second-region color in \(element.identifier)")
    }

    private func assertWatchlistMarketColors(reversed: Bool) {
        // The HK fixtures are regular-session tiles, so their solid backgrounds
        // provide many pixels in the actual asset color (not antialiased text).
        let up = waitFor("watchlist.row.hk:09988")
        let down = waitFor("watchlist.row.hk:00700")
        XCTAssertTrue(up.isHittable)
        XCTAssertTrue(down.isHittable)
        assertTileColor(up, red: !reversed)
        assertTileColor(down, red: reversed)
    }

    private func assertTileColor(_ element: XCUIElement, red: Bool) {
        // Asset catalog variants for light and dark appearance, in sRGB.
        let expected: [(Int, Int, Int)] = red
            ? [(254, 74, 74), (245, 61, 61)]
            : [(0, 186, 138), (5, 167, 125)]
        assertSolidColorPixels(element, colors: expected, minimum: 100)
    }

    private func assertSolidColorPixels(_ element: XCUIElement, colors: [(Int, Int, Int)], minimum: Int) {
        let image = element.screenshot().image
        guard let cgImage = image.cgImage else {
            XCTFail("Could not decode screenshot for \(element.identifier)")
            return
        }
        let width = cgImage.width, height = cgImage.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
        let rendered = pixels.withUnsafeMutableBytes { bytes -> Bool in
            guard let context = CGContext(
                data: bytes.baseAddress, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: width * 4, space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
            ) else { return false }
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        XCTAssertTrue(rendered)
        var matches = 0
        for offset in stride(from: 0, to: pixels.count, by: 4) {
            let rgb = (Int(pixels[offset]), Int(pixels[offset + 1]), Int(pixels[offset + 2]))
            if colors.contains(where: { abs(rgb.0 - $0.0) <= 8 && abs(rgb.1 - $0.1) <= 8 && abs(rgb.2 - $0.2) <= 8 }) {
                matches += 1
            }
        }
        XCTAssertGreaterThan(matches, minimum, "Expected color pixels in \(element.identifier); found \(matches)")
    }

    private func enterWatchlist() {
        selectMainTab("mainTab.tab1")
        XCTAssertTrue(waitFor("watchlist.root").exists)
    }

    private func enterTrade() {
        selectMainTab("mainTab.tab2")
        XCTAssertTrue(waitFor("trade.root").exists)
    }

    private func enterComponentLibrary() {
        selectMainTab("mainTab.tab6")
        XCTAssertTrue(waitFor("compare.componentLibrary").exists)
    }

    private func selectMainTab(_ identifier: String) {
        waitFor(identifier).tap()
    }

    private func tapWatchlistRow(_ identifier: String) {
        let row = waitFor(identifier)
        let watchlistScroll = app.scrollViews.firstMatch

        for _ in 0..<6 where !row.isHittable {
            watchlistScroll.swipeUp()
        }

        XCTAssertTrue(row.isHittable, "Watchlist row should be hittable: \(identifier)")
        row.tap()
    }

    private func performHorizontalDrag(
        fromX: CGFloat,
        toX: CGFloat,
        y: CGFloat = 0.5
    ) {
        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 3), "Missing application window")

        let start = window.coordinate(
            withNormalizedOffset: CGVector(dx: fromX, dy: y)
        )
        let end = window.coordinate(
            withNormalizedOffset: CGVector(dx: toX, dy: y)
        )
        // A short drag must settle before release; a fast flick can legitimately
        // complete UIKit's interactive pop even below the distance threshold.
        let isCancellation = fromX < 0.05 && abs(toX - fromX) < 0.25
        start.press(
            forDuration: 0.01,
            thenDragTo: end,
            withVelocity: isCancellation ? .slow : .default,
            thenHoldForDuration: isCancellation ? 0.5 : 0
        )
    }

    private func assertStockOrderPrefill(
        symbol: String,
        name: String,
        price: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(waitFor("stockOrder.demo").exists, file: file, line: line)
        XCTAssertEqual(
            waitFor("stockOrder.debug.status.symbol").label,
            symbol,
            file: file,
            line: line
        )
        XCTAssertEqual(
            waitFor("stockOrder.debug.status.name").label,
            name,
            file: file,
            line: line
        )
        XCTAssertEqual(
            waitFor("stockOrder.debug.status.price").label,
            price,
            file: file,
            line: line
        )
    }

    private func selectStockDetailLanguage(_ language: String) {
        let option = app.buttons[language].firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 5), "Missing language option: \(language)")
        option.tap()
        _ = waitFor("stockDetail.debug.sheet", timeout: 5)
    }

    private func dismissStockDetailDebugPanel() {
        let sheet = waitFor("stockDetail.debug.sheet")
        waitFor("stockDetail.debug.done").tap()
        waitForDisappearance(sheet)
    }

    private func dismissDebugPanel() {
        let close = app.descendants(matching: .any)["trade.debug.close"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 5), "Missing debug close button")
        close.tap()
        _ = waitFor("trade.root", timeout: 5)
    }

    private func openTradeDebugPanelWhileNotificationsRepeat() {
        // The next notification can cover Debug between an existence check
        // and XCTest's event delivery. Dismiss it and verify presentation.
        for _ in 0..<4 {
            if visibleElement("trade.debug.close") != nil {
                return
            }

            if let banner = onScreenElement("inAppNotification.tradeBanner") {
                dismissOnScreenNotification(banner)
                XCTAssertTrue(
                    waitUntilDisappears(banner, timeout: 2),
                    "Notification banner should dismiss before opening Debug"
                )
                continue
            }

            waitForHittable("trade.debug.open", timeout: 2).tap()
            if waitForVisibleElement("trade.debug.close", timeout: 2) != nil {
                return
            }
        }

        XCTFail("Trade debug panel did not open")
    }

    private func dismissOnScreenNotification(_ banner: XCUIElement) {
        let window = app.windows.firstMatch
        let windowFrame = window.frame
        let bannerFrame = banner.frame
        let start = window.coordinate(
            withNormalizedOffset: CGVector(
                dx: bannerFrame.midX / windowFrame.width,
                dy: bannerFrame.midY / windowFrame.height
            )
        )
        let end = window.coordinate(
            withNormalizedOffset: CGVector(
                dx: bannerFrame.midX / windowFrame.width,
                dy: max(0.02, (bannerFrame.minY - 80) / windowFrame.height)
            )
        )

        // Use a window coordinate because the banner can be temporarily
        // marked accessibility-hidden while its UIKit pan recognizer remains
        // interactive above the navigation bar.
        start.press(
            forDuration: 0.05,
            thenDragTo: end,
            withVelocity: .slow,
            thenHoldForDuration: 0.1
        )
    }

    private func toggleDebugSwitch(_ identifier: String) {
        let toggle = app.switches[identifier].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 8), "Missing debug switch: \(identifier)")
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
    }

    private func waitForSwitchValue(
        _ toggle: XCUIElement,
        expected: String,
        timeout: TimeInterval = 5
    ) {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", expected),
            object: toggle
        )
        XCTAssertEqual(
            XCTWaiter.wait(for: [expectation], timeout: timeout),
            .completed,
            "Switch did not update to value \(expected)"
        )
    }

    private func openDebugAndSelectLanguage(_ language: String) {
        waitFor("trade.debug.open").tap()
        XCTAssertTrue(waitFor("demo.language.picker").exists)
        let option = app.buttons[language].firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 5), "Missing language option: \(language)")
        option.tap()
        dismissDebugPanel()
    }

    private func waitForDisappearance(
        _ element: XCUIElement,
        timeout: TimeInterval = 3,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let predicate = NSPredicate(format: "exists == false")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        let result = XCTWaiter.wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(result, .completed, "Element did not disappear", file: file, line: line)
    }

    private func waitUntilDisappears(
        _ element: XCUIElement,
        timeout: TimeInterval
    ) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if !element.exists {
                return true
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        return !element.exists
    }

    @discardableResult
    private func waitFor(_ identifier: String, timeout: TimeInterval = 8) -> XCUIElement {
        let element = app.descendants(matching: .any)[identifier].firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "Missing element: \(identifier)")
        return element
    }

    @discardableResult
    private func waitFor(
        _ identifier: String,
        label: String,
        timeout: TimeInterval = 8
    ) -> XCUIElement {
        let element = waitFor(identifier, timeout: timeout)
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label == %@", label),
            object: element
        )
        XCTAssertEqual(
            XCTWaiter.wait(for: [expectation], timeout: timeout),
            .completed,
            "Element \(identifier) did not update to label \(label)"
        )
        return element
    }

    private func waitForButton(_ label: String, timeout: TimeInterval = 8) -> XCUIElement {
        let button = app.buttons[label].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: timeout), "Missing button: \(label)")
        return button
    }

    private func waitForCommittedInstrument(
        _ expectedID: String,
        timeout: TimeInterval = 2,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let status = waitFor("stockDetail.scroll.committedInstrument", timeout: timeout)
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label == %@", expectedID),
            object: status
        )
        let result = XCTWaiter.wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(
            result,
            .completed,
            "Scroll selection was not committed to the parent detail page: \(expectedID)",
            file: file,
            line: line
        )
    }

    private func waitForParentCommittedInstrument(
        _ expectedID: String,
        timeout: TimeInterval = 2,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let status = waitFor("stockDetail.committedInstrument", timeout: timeout)
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label == %@", expectedID),
            object: status
        )
        let result = XCTWaiter.wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(
            result,
            .completed,
            "Presenting DetailPage did not commit the Scroll exit instrument: \(expectedID)",
            file: file,
            line: line
        )
    }

    private func assertWidth(of element: XCUIElement, equals expected: CGFloat, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(element.frame.width, expected, accuracy: 1, file: file, line: line)
    }

    private func assertInAppNotificationFrame(
        _ banner: XCUIElement,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let navigationBar = app.navigationBars.firstMatch
        XCTAssertTrue(
            navigationBar.waitForExistence(timeout: 5),
            "Missing navigation bar",
            file: file,
            line: line
        )
        let settleDeadline = Date().addingTimeInterval(2)
        while banner.exists,
              Date() < settleDeadline,
              abs(banner.frame.minY - navigationBar.frame.minY) > 1 {
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        }
        XCTAssertEqual(banner.frame.minX, 10, accuracy: 1, file: file, line: line)
        XCTAssertEqual(
            banner.frame.width,
            expectedViewportWidth - 20,
            accuracy: 1,
            file: file,
            line: line
        )
        XCTAssertEqual(banner.frame.height, 90, accuracy: 1, file: file, line: line)
        XCTAssertEqual(
            banner.frame.minY,
            navigationBar.frame.minY,
            accuracy: 1,
            "Banner must begin at the top safe-area edge and overlap the navigation bar",
            file: file,
            line: line
        )
        XCTAssertGreaterThan(
            banner.frame.maxY,
            navigationBar.frame.maxY,
            "Banner must extend over the navigation bar layer",
            file: file,
            line: line
        )
    }

    private var expectedViewportWidth: CGFloat {
        if let value = ProcessInfo.processInfo.environment["TRADE_EXPECTED_VIEWPORT_WIDTH"],
           let width = Double(value) {
            return CGFloat(width)
        }

        let deviceName = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? ""
        return deviceName.localizedCaseInsensitiveContains("Max") ? 440 : 402
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func visibleElement(_ identifier: String) -> XCUIElement? {
        let candidates = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier == %@", identifier)
        )

        return candidates.allElementsBoundByIndex.first {
            $0.exists && $0.isHittable && !$0.frame.isEmpty
        }
    }

    private func waitForVisibleElement(
        _ identifier: String,
        timeout: TimeInterval
    ) -> XCUIElement? {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if let element = visibleElement(identifier) {
                return element
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        return visibleElement(identifier)
    }

    private func onScreenElement(_ identifier: String) -> XCUIElement? {
        let candidates = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier == %@", identifier)
        )
        let screenFrame = app.windows.firstMatch.frame

        return candidates.allElementsBoundByIndex.first {
            let frame = $0.frame
            return $0.exists
                && !frame.isEmpty
                && frame.intersects(screenFrame)
        }
    }

    @discardableResult
    private func waitForHittable(
        _ identifier: String,
        timeout: TimeInterval = 8
    ) -> XCUIElement {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if let element = visibleElement(identifier) {
                return element
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }

        XCTFail("Missing hittable element: \(identifier)")
        return element(identifier)
    }
}

final class NavigationBackSwipeHarnessUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait

        app = XCUIApplication()
        app.launchArguments = ["-UITesting", "-BackSwipeHarness"]
        app.launchEnvironment["UITEST_MODE"] = "1"
        app.launch()
    }

    func testEdgePolicyCompletesNativeBackSwipe() throws {
        openDestination(.edge)

        performHorizontalDrag(fromX: 0.01, toX: 0.82)

        XCTAssertTrue(waitFor("backSwipeHarness.root").exists)
    }

    func testUIKitBaselineCompletesNativeBackSwipe() throws {
        let link = app.buttons["Native"].firstMatch
        XCTAssertTrue(link.waitForExistence(timeout: 5), "Missing native harness link")
        link.tap()
        XCTAssertTrue(waitFor("backSwipeHarness.destination.native").exists)

        performHorizontalDrag(fromX: 0.2, toX: 0.98)

        XCTAssertTrue(waitFor("backSwipeHarness.root").exists)
    }

    func testEdgePolicyCancelsShortBackSwipe() throws {
        openDestination(.edge)

        performHorizontalDrag(fromX: 0.01, toX: 0.18)

        XCTAssertTrue(
            waitFor("backSwipeHarness.destination.edge").waitForExistence(timeout: 3),
            "A short edge drag must leave the navigation route active"
        )
    }

    func testSystemPolicyCompletesContentAreaBackSwipe() throws {
        openDestination(.system)

        performHorizontalDrag(fromX: 0.2, toX: 0.98)

        XCTAssertTrue(waitFor("backSwipeHarness.root").exists)
    }

    func testSystemPolicyFallsBackToEdgeWithCustomNavigationBar() throws {
        openDestination(.systemHidden)

        performHorizontalDrag(fromX: 0.01, toX: 0.82)

        XCTAssertTrue(waitFor("backSwipeHarness.root").exists)
    }

    func testDisabledPolicyRejectsBackSwipes() throws {
        openDestination(.disabled)

        performHorizontalDrag(fromX: 0.01, toX: 0.82)
        XCTAssertTrue(waitFor("backSwipeHarness.destination.disabled").exists)

        performHorizontalDrag(fromX: 0.5, toX: 0.96)
        XCTAssertTrue(waitFor("backSwipeHarness.destination.disabled").exists)

        let backButton = app.buttons["Back"].firstMatch
        XCTAssertTrue(backButton.waitForExistence(timeout: 5), "Missing custom back button")
        backButton.tap()
        XCTAssertTrue(waitFor("backSwipeHarness.root").exists)
    }

    private enum Destination: String {
        case edge
        case system
        case systemHidden
        case disabled

        var displayName: String {
            switch self {
            case .systemHidden:
                "System custom"
            default:
                rawValue.capitalized
            }
        }
    }

    private func openDestination(_ destination: Destination) {
        let link = app.buttons[destination.displayName].firstMatch
        XCTAssertTrue(
            link.waitForExistence(timeout: 5),
            "Missing harness link: \(destination.rawValue)"
        )
        link.tap()
        XCTAssertTrue(
            waitFor("backSwipeHarness.destination.\(destination.rawValue)").exists,
            "Expected harness destination: \(destination.rawValue)"
        )
    }

    private func performHorizontalDrag(
        fromX: CGFloat,
        toX: CGFloat,
        y: CGFloat = 0.5
    ) {
        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 3), "Missing application window")

        let start = window.coordinate(withNormalizedOffset: CGVector(dx: fromX, dy: y))
        let end = window.coordinate(withNormalizedOffset: CGVector(dx: toX, dy: y))
        start.press(forDuration: 0.01, thenDragTo: end)
    }

    @discardableResult
    private func waitFor(_ identifier: String, timeout: TimeInterval = 5) -> XCUIElement {
        let element = app.descendants(matching: .any)[identifier].firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "Missing element: \(identifier)")
        return element
    }
}

// Scroll cards and the presenting page expose repeated IDs. Scope every
// gesture to the current card and keep its start above the chart's period bar.
enum ScrollCardTestArea { case navbar, quote }

func currentScrollCardPoint(_ app: XCUIApplication, windowX: CGFloat, area: ScrollCardTestArea) -> XCUICoordinate {
    let card = app.descendants(matching: .any)["stockDetail.scroll.card.current"].firstMatch
    XCTAssertTrue(card.waitForExistence(timeout: 8), "Missing current Scroll card")
    let identifier = area == .navbar ? "stockDetail.navbar" : "stockDetail.quoteData.header"
    let region = card.descendants(matching: .any)[identifier].firstMatch
    let period = card.descendants(matching: .any)["stockDetail.chart.period.intraday"].firstMatch
    XCTAssertTrue(region.waitForExistence(timeout: 8), "Missing current card region: \(identifier)")
    XCTAssertTrue(period.waitForExistence(timeout: 8), "Missing current card chart period bar")
    let window = app.windows.firstMatch
    XCTAssertTrue(window.waitForExistence(timeout: 3))
    let point = CGPoint(x: window.frame.minX + window.frame.width * windowX, y: region.frame.midY)
    XCTAssertTrue(card.frame.contains(point), "Gesture must begin inside the current card")
    XCTAssertLessThan(point.y, period.frame.minY, "Gesture must begin above the chart")
    return window.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0)).withOffset(
        CGVector(dx: point.x - window.frame.minX, dy: point.y - window.frame.minY)
    )
}

func tapCurrentScrollCardNavbar(_ app: XCUIApplication) {
    currentScrollCardPoint(app, windowX: 0.5, area: .navbar).tap()
}

func swipeCurrentScrollCardUp(_ app: XCUIApplication) {
    let start = currentScrollCardPoint(app, windowX: 0.5, area: .quote)
    start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -200)))
}

func swipeCurrentScrollCardToOrder(_ app: XCUIApplication, fromX: CGFloat, toX: CGFloat) {
    let start = currentScrollCardPoint(app, windowX: fromX, area: .navbar)
    let end = start.withOffset(CGVector(dx: (toX - fromX) * app.windows.firstMatch.frame.width, dy: 0))
    start.press(forDuration: 0.01, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0)
}
