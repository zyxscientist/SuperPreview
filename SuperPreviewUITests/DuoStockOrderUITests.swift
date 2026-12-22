import XCTest

/// Tests without a layout override use the simulator's current display.
/// Preview tests render a scaled canvas without moving the physical hinge.
final class DuoStockOrderUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        let environment = ProcessInfo.processInfo.environment
        if let device = environment["SIMULATOR_DEVICE_NAME"] {
            try XCTSkipUnless(
                device.contains("Duo") || environment["SIMULATOR_MODEL_IDENTIFIER"] == "iPhone19,4",
                "This suite uses the iPhone Duo trading interface"
            )
        }
        app = XCUIApplication()
        app.launchArguments += [
            "-UITesting",
            "-compare.demo.interfaceLanguage", "zh-Hans",
            "-tradeAggregation.duo.selectedSubAssetCard", "stocks",
            "-tradeAggregation.subAssetCard.stock.isExpanded", "NO",
            "-UIPreferredContentSizeCategory", "UICTContentSizeCategoryL"
        ]
        app.launchEnvironment["UITEST_MODE"] = "1"
        app.launchEnvironment["UITEST_RESET_HIGH_FREQUENCY_TRADING"] = "1"
    }

    override func tearDown() {
        if (testRun?.failureCount ?? 0) > 0, let app {
            capture("failure")
            let tree = XCTAttachment(string: app.debugDescription)
            tree.name = "failure-hierarchy"
            tree.lifetime = .keepAlways
            add(tree)
        }
        app?.terminate()
        app = nil
        super.tearDown()
    }

    func testStocksQuickMenuOpensOrderAndBackReturnsToTrade() {
        app.launch()
        waitFor("duo.paneControls")
        waitFor("mainTab.tab2").tap()
        let menu = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier IN %@", ["trade.quickMenu", "trade.quickMenu.pinned"])
        ).firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 8))
        let trade = menu.buttons["交易"].firstMatch
        XCTAssertTrue(trade.waitForExistence(timeout: 5))
        if !trade.isHittable {
            waitFor("trade.scroll").swipeUp(velocity: .slow)
        }
        trade.tap()

        waitFor("duo.order")
        waitFor("stockOrder.duo.form")
        let window = app.windows.firstMatch.frame
        if window.width < 550 || window.width > window.height {
            assertRailPlacement(in: window, landscape: window.width > window.height)
        }
        XCTAssertTrue(waitFor("duo.order.settings").isHittable)
        XCTAssertTrue(waitFor("duo.order.refresh").isHittable)
        XCTAssertTrue(waitFor("stockOrder.tradeActionBar.buy").isHittable)
        XCTAssertTrue(waitFor("stockOrder.tradeActionBar.sell").isHittable)
        capture("quick-menu-order")

        waitFor("duo.order.back").tap()
        assertGone("duo.order")
        XCTAssertTrue(trade.waitForExistence(timeout: 5))
        XCTAssertTrue(waitFor("mainTab.tab2").isHittable)
    }

    func testSearchAndEditThenCancelBuyAndConfirmSell() throws {
        launchOrder()
        let ordersTab = waitFor("stockOrder.ordersAndPositions.tab.todayOrders")
        let count = try XCTUnwrap(Int(ordersTab.value as? String ?? ""))
        selectSymbol("09988")
        waitFor("stockOrder.priceInput.increase").tap()
        waitFor("stockOrder.quantityInput.increase").tap()
        XCTAssertEqual(waitFor("stockOrder.priceInput.field").value as? String, "82.160")
        XCTAssertEqual(waitFor("stockOrder.quantityInput.field").value as? String, "200")
        capture("edited-order")

        waitFor("stockOrder.priceInput.field").tap()
        waitFor("stockOrder.tradeActionBar.buy").tap()
        waitFor("stockOrder.confirmationSheet")
        capture("buy-confirmation")
        waitFor("stockOrder.confirmationSheet.button.cancel").tap()
        assertGone("stockOrder.confirmationSheet")
        XCTAssertFalse(element("stockOrder.duo.keyboard.done").exists)
        XCTAssertEqual(waitFor("stockOrder.priceInput.field").value as? String, "82.160")
        XCTAssertEqual(ordersTab.value as? String, String(count))

        waitFor("stockOrder.tradeActionBar.sell").tap()
        waitFor("stockOrder.confirmationSheet.button.confirm").tap()
        assertGone("stockOrder.confirmationSheet")
        XCTAssertEqual(ordersTab.value as? String, String(count + 1))
        let row = waitFor("stockOrder.todayOrder.summary")
        let summary = row.label
        for value in ["卖出", "09988", "82.160", "200"] {
            XCTAssertTrue(summary.contains(value), "Missing \(value) in \(summary)")
        }
        if !row.isHittable {
            waitFor("duo.order.scroll").swipeUp(velocity: .slow)
        }
        capture("submitted-sell")
    }

    func testSearchSheetPlacementAndDismissalKeepDraft() {
        openSearchOverDraft()
        let window = app.windows.firstMatch.frame
        let folded = window.width < 550
        let innerPortrait = !folded && window.height > window.width
        let panel = settledFrame("stockOrder.symbolSearchSheet", edge: \.minY,
                                 expected: window.minY + (innerPortrait ? 84 : 8))
        capture(folded ? "search-outer" : "search-inner")
        if folded {
            XCTAssertEqual(panel.minX, window.minX, accuracy: 2)
            XCTAssertEqual(window.maxX - panel.maxX, 84, accuracy: 2)
            waitFor("duo.order.back").tap()
        } else {
            XCTAssertEqual(panel.width, 653, accuracy: 2)
            XCTAssertEqual(panel.midX, window.midX, accuracy: 2)
            let mask = waitFor("stockOrder.duo.search.dimming")
            XCTAssertEqual(mask.frame.minY, window.minY, accuracy: 2)
            // Tap the exposed backdrop above or beside the panel.
            let outside = innerPortrait ? CGVector(dx: 0.5, dy: 0.05) : CGVector(dx: 0.06, dy: 0.2)
            mask.coordinate(withNormalizedOffset: outside).tap()
        }
        assertSearchClosedWithDraft()

        waitFor("stockOrder.symbolInput.selectedSymbol").tap()
        waitFor("stockOrder.symbolSearchSheet.cancel").tap()
        assertSearchClosedWithDraft()
    }

    func testSearchHandleReboundsThenDismissesKeepingDraft() {
        openSearchOverDraft()
        let field = waitFor("stockOrder.symbolSearchSheet.searchBox")
        field.tap()
        field.typeText("00700")
        waitFor("stockOrder.symbolSearchSheet.result.00700")
        let handle = waitFor("stockOrder.duo.search.handle")
        let initialY = handle.frame.minY
        dragHandle(handle, by: 36)
        _ = settledFrame("stockOrder.duo.search.handle", edge: \.minY, expected: initialY)
        XCTAssertEqual(field.value as? String, "00700")
        capture("search-rebound")
        dragHandle(handle, by: 240)
        assertSearchClosedWithDraft()
    }

    func testFoldedSheetsLeaveTheStatusRailClear() {
        launchOrder(layout: "folded")
        let window = app.windows.firstMatch.frame
        assertRailPlacement(in: window, landscape: false, scale: min(window.width / 466, window.height / 678))
        checkSinglePaneSheets(folded: true)
    }

    func testPortraitSheetsKeepTheTopNavigationClear() {
        launchOrder(layout: "portrait")
        checkSinglePaneSheets(folded: false)
    }

    private func checkSinglePaneSheets(folded: Bool) {
        let ticket = waitFor("stockOrder.tradeActionBar.geometry").frame
        let scale = ticket.width / (folded ? 382 : 669)
        let top = app.windows.firstMatch.frame.midY - scale * (folded ? 678 : 951) / 2
        let sheetTop = top + (folded ? 8 : 84) * scale
        openSymbolSearch()
        let panel = settledFrame("stockOrder.symbolSearchSheet", edge: \.minY, expected: sheetTop)
        XCTAssertEqual(panel.width, (folded ? 382 : 653) * scale, accuracy: 2)
        XCTAssertEqual(panel.midX, ticket.midX, accuracy: 2)
        capture(folded ? "folded-search" : "portrait-search")
        waitFor(folded ? "duo.order.back" : "stockOrder.symbolSearchSheet.cancel").tap()
        assertGone("stockOrder.symbolSearchSheet")
        waitFor("stockOrder.duo.coupon").tap()
        let coupon = settledFrame("stockOrder.duo.couponSheet", edge: \.minY, expected: sheetTop)
        XCTAssertEqual(coupon.width, ticket.width - 16 * scale, accuracy: 2)
        XCTAssertEqual(coupon.midX, ticket.midX, accuracy: 2)
        capture(folded ? "folded-coupon" : "portrait-coupon")
        waitFor("stockOrder.duo.couponSheet.none").tap()
        assertGone("stockOrder.duo.couponSheet")
    }

    func testCouponDragResizesThenDismisses() {
        launchOrder()
        waitFor("stockOrder.duo.coupon").tap()
        let id = "stockOrder.duo.couponSheet"
        let top: CGFloat = app.windows.firstMatch.frame.width > 550 && app.windows.firstMatch.frame.height > 800 ? 84 : 8
        let full = settledFrame(id, edge: \.minY, expected: top)
        let handle = waitFor(id + ".handle")
        dragHandle(handle, by: 140)
        let compact = settledFrame(id, edge: \.height, expected: 366)
        XCTAssertEqual(compact.maxY, full.maxY, accuracy: 2)
        dragHandle(handle, by: -130)
        _ = settledFrame(id, edge: \.minY, expected: full.minY)
        waitFor(id + ".option.1")
        dragHandle(handle, by: 140)
        _ = settledFrame(id, edge: \.height, expected: 366)
        dragHandle(handle, by: 160)
        assertGone(id)
        XCTAssertTrue(waitFor("stockOrder.duo.coupon").isHittable)
    }

    private func dragHandle(_ handle: XCUIElement, by distance: CGFloat) {
        let start = handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let end = start.withOffset(CGVector(dx: 0, dy: distance))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: 320, thenHoldForDuration: 0.15)
    }

    private func openSearchOverDraft() {
        launchOrder()
        openSymbolSearch()
        // Use the same recent symbol on both displays, including landscape
        // where the order starts with TSLA preselected.
        waitFor("stockOrder.symbolSearchSheet.result.09988").tap()
        waitFor("stockOrder.priceInput.increase").tap()
        waitFor("stockOrder.quantityInput.increase").tap()
        waitFor("stockOrder.symbolInput.selectedSymbol").tap()
    }

    private func assertSearchClosedWithDraft() {
        XCTAssertTrue(waitFor("stockOrder.symbolInput.selectedSymbol").isHittable)
        XCTAssertFalse(element("stockOrder.symbolSearchSheet").exists)
        XCTAssertEqual(waitFor("stockOrder.priceInput.field").value as? String, "82.160")
        XCTAssertEqual(waitFor("stockOrder.quantityInput.field").value as? String, "200")
    }

    func testOrderTypeAndCouponSelectionsReachConfirmation() {
        launchOrder()
        selectSymbol("09988")
        // The underlying controls are hidden from accessibility while a sheet is up.
        let ticket = waitFor("stockOrder.tradeActionBar.geometry").frame
        waitFor("stockOrder.orderTypeInput.selection").tap()
        assertActionCards("stockOrder.orderTypeActionSheet", over: ticket)
        capture("order-types")
        waitFor("stockOrder.orderTypeActionSheet.option.limit").tap()
        assertGone("stockOrder.orderTypeActionSheet")
        XCTAssertEqual(waitFor("stockOrder.orderTypeInput.selection").label, "类型: 限价单")

        waitFor("stockOrder.duo.coupon").tap()
        assertSheetPlacement("stockOrder.duo.couponSheet", over: ticket)
        waitFor("stockOrder.duo.couponSheet.details.1").tap()
        capture("coupon-details")
        waitFor("stockOrder.duo.couponSheet.option.1").tap()
        assertGone("stockOrder.duo.couponSheet")
        waitFor("stockOrder.tradeActionBar.buy").tap()
        waitFor("stockOrder.confirmationSheet.row.coupon")
        assertSheetPlacement("stockOrder.confirmationSheet", over: ticket)
        capture("coupon-confirmation")
        waitFor("stockOrder.confirmationSheet.button.cancel").tap()
        assertGone("stockOrder.confirmationSheet")

        waitFor("stockOrder.duo.coupon").tap()
        // All coupons have the same value. Reopening must restore the actual
        // card that was checked, even after collapsing to the one-card sheet.
        let second = waitFor("stockOrder.duo.couponSheet.option.1")
        XCTAssertTrue(second.isSelected)
        waitFor("stockOrder.duo.couponSheet.handle").tap()
        assertGone("stockOrder.duo.couponSheet.option.0")
        assertSheetPlacement("stockOrder.duo.couponSheet", over: ticket)
        XCTAssertTrue(second.isSelected)
        capture("coupon-compact")
        waitFor("stockOrder.duo.couponSheet.none").tap()
        assertGone("stockOrder.duo.couponSheet")
        waitFor("stockOrder.tradeActionBar.buy").tap()
        waitFor("stockOrder.confirmationSheet")
        XCTAssertFalse(element("stockOrder.confirmationSheet.row.coupon").exists)
        waitFor("stockOrder.confirmationSheet.button.cancel").tap()
        assertGone("stockOrder.confirmationSheet")
    }

    private func assertActionCards(_ id: String, over ticket: CGRect, file: StaticString = #filePath, line: UInt = #line) {
        // iOS extends the AX hit frame of the bottom button to the screen edge.
        // The 56 pt cancel row starts 24 + 56 pt above the bottom.
        let row = settledFrame(id + ".cancel", edge: \.minY, expected: app.windows.firstMatch.frame.maxY - 80,
                               file: file, line: line)
        XCTAssertEqual(row.midX, ticket.midX, accuracy: 2, id, file: file, line: line)
        let limit: CGFloat = ticket.width > 550 ? 653 : 366
        XCTAssertEqual(row.width, min(limit, ticket.width - 16), accuracy: 2, id, file: file, line: line)
    }

    private func assertSheetPlacement(
        _ id: String,
        over ticket: CGRect,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let frame = settledFrame(id, edge: \.maxY, expected: app.windows.firstMatch.frame.maxY,
                                 file: file, line: line)
        XCTAssertEqual(frame.midX, ticket.midX, accuracy: 2, id, file: file, line: line)
    }

    // A sheet is in the accessibility tree as soon as its entrance begins.
    // Wait for the actual edge to arrive before testing the final placement.
    private func settledFrame(
        _ id: String, edge: KeyPath<CGRect, CGFloat>, expected: CGFloat,
        file: StaticString = #filePath, line: UInt = #line
    ) -> CGRect {
        let sheet = waitFor(id, file: file, line: line)
        let settled = NSPredicate { object, _ in
            guard let element = object as? XCUIElement else { return false }
            return abs(element.frame[keyPath: edge] - expected) <= 2
        }
        if !settled.evaluate(with: sheet) {
            let check = XCTNSPredicateExpectation(predicate: settled, object: sheet)
            _ = XCTWaiter.wait(for: [check], timeout: 3)
        }
        let frame = sheet.frame
        XCTAssertEqual(frame[keyPath: edge], expected, accuracy: 2, id, file: file, line: line)
        return frame
    }

    func testEffectPeriodSelectionSurvivesCancelAndSettingsDrag() {
        launchOrder()
        let period = "stockOrder.effectPeriodInput.selection"
        let ticket = waitFor("stockOrder.tradeActionBar.geometry").frame
        let selection = waitFor(period)
        XCTAssertEqual(selection.label, "有效期: 当日有效")
        selection.tap()
        waitFor("stockOrder.duo.sheet.dimming")
        assertActionCards("stockOrder.effectPeriodActionSheet", over: ticket)
        capture("effect-period")
        waitFor("stockOrder.effectPeriodActionSheet.option.untilCancelled").tap()
        assertGone("stockOrder.duo.sheet.dimming")
        XCTAssertEqual(waitFor(period).label, "有效期: 撤单前有效")

        waitFor(period).tap()
        waitFor("stockOrder.effectPeriodActionSheet.cancel").tap()
        assertGone("stockOrder.duo.sheet.dimming")
        XCTAssertEqual(waitFor(period).label, "有效期: 撤单前有效")

        setHighFrequency(true, dismissByDrag: true)
        setHighFrequency(false)
        XCTAssertEqual(waitFor(period).label, "有效期: 撤单前有效")
    }

    func testAuctionMarketUsesMarketPriceThroughConfirmation() {
        launchOrder()
        selectSymbol("09988")
        waitFor("stockOrder.orderTypeInput.selection").tap()
        waitFor("stockOrder.orderTypeActionSheet.option.auctionMarket").tap()
        assertGone("stockOrder.orderTypeActionSheet")
        XCTAssertFalse(element("stockOrder.priceInput.field").exists)
        waitFor("stockOrder.tradeActionBar.buy").tap()
        XCTAssertEqual(waitFor("stockOrder.confirmationSheet.estimatedAmount").label, "按市价")
        XCTAssertEqual(waitFor("stockOrder.confirmationSheet.row.price").value as? String, "市价")
        waitFor("stockOrder.confirmationSheet.button.cancel").tap()
        assertGone("stockOrder.confirmationSheet")
    }

    func testHistoryAndAmendExistingOrder() {
        launchOrder()
        waitFor("stockOrder.ordersAndPositions.history").tap()
        waitFor("stockOrder.duo.history")
        capture("order-history")
        waitFor("duo.order.back").tap()
        assertGone("stockOrder.duo.history")

        let summary = openAmendment("stockOrder.duo.order.stock-order-demo-pending")
        let symbol = amendmentElement("stockOrder.symbolInput.selectedSymbol")
        XCTAssertFalse(amendmentElement("stockOrder.tradeActionBar.sell").exists)
        XCTAssertFalse(amendmentElement("stockOrder.duo.coupon").exists)
        if amendmentElement("duo.order.divider").exists {
            XCTAssertFalse(amendmentElement("stockOrder.orderBook").exists)
            XCTAssertFalse(amendmentElement("stockOrder.orderTypeInput.selection").exists)
            XCTAssertEqual(symbol.label, "NVDA")
            XCTAssertEqual(symbol.frame.midY, 114, accuracy: 2)
            XCTAssertEqual(amendmentElement("stockOrder.priceInput.field").frame.midY, 166, accuracy: 2)
            symbol.tap()
            symbol.doubleTap()
            XCTAssertFalse(element("stockOrder.symbolSearchSheet").exists)
            XCTAssertEqual(symbol.label, "NVDA")
        }
        amendmentElement("stockOrder.priceInput.increase").tap()
        XCTAssertEqual(amendmentElement("stockOrder.priceInput.field").value as? String, "131.71")
        capture("amending-order")
        amendmentElement("stockOrder.tradeActionBar.buy").tap()
        waitFor("stockOrder.confirmationSheet.button.confirm").tap()
        assertGone("stockOrder.confirmationSheet")
        assertGone("duo.order.amend")
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        XCTAssertTrue(summary.label.contains("131.71"), summary.label)
    }

    func testPortraitAmendmentKeepsQuoteBookAndOrderType() {
        launchOrder(layout: "portrait")
        openAmendment("stockOrder.duo.order.stock-order-demo-pending")
        let symbol = amendmentElement("stockOrder.symbolInput.selectedSymbol")
        XCTAssertTrue(symbol.label.contains("NVDA"))
        XCTAssertTrue(amendmentElement("stockOrder.orderBook").exists)
        XCTAssertTrue(amendmentElement("stockOrder.orderTypeInput.selection").isHittable)
        XCTAssertTrue(amendmentElement("stockOrder.tradeActionBar.buy").isHittable)
        XCTAssertFalse(amendmentElement("stockOrder.tradeActionBar.sell").exists)
        capture("amending-portrait")
        amendmentElement("duo.order.back").tap()
        assertGone("duo.order.amend")
    }

    func testLandscapeSellAmendmentKeepsTypeAndOnlySellAction() {
        launchOrder(layout: "landscape")
        openAmendment("stockOrder.duo.order.stock-order-demo-submitted")
        XCTAssertEqual(amendmentElement("stockOrder.symbolInput.selectedSymbol").label, "NVDA")
        XCTAssertTrue(amendmentElement("stockOrder.orderTypeInput.selection").isHittable)
        XCTAssertEqual(amendmentElement("stockOrder.priceInput.field").value as? String, "131.74")
        XCTAssertTrue(amendmentElement("stockOrder.tradeActionBar.sell").isHittable)
        XCTAssertFalse(amendmentElement("stockOrder.tradeActionBar.buy").exists)
        capture("amending-sell")
        amendmentElement("duo.order.back").tap()
        assertGone("duo.order.amend")
        XCTAssertTrue(waitFor("stockOrder.tradeActionBar.buy").isHittable)
    }

    func testClosingAmendmentReturnsToHighFrequencyOrdersAndKeepsDraft() {
        launchOrder()
        selectSymbol("09988")
        waitFor("stockOrder.quantityInput.increase").tap()
        setHighFrequency(true)
        switchSection("orders", showing: "stockOrder.duo.orders")
        let pending = openAmendment("todayOrders.order.stock-order-demo-pending")
        amendmentElement("stockOrder.priceInput.increase").tap()
        XCTAssertEqual(amendmentElement("stockOrder.priceInput.field").value as? String, "131.71")
        amendmentElement("duo.order.back").tap()
        assertGone("duo.order.amend")
        XCTAssertTrue(waitFor("stockOrder.advancedTrading.section.orders").isSelected)
        XCTAssertTrue(pending.waitForExistence(timeout: 5))
        XCTAssertTrue(pending.label.contains("131.70"), pending.label)
        switchSection("trade", showing: "stockOrder.duo.form")
        XCTAssertEqual(waitFor("stockOrder.symbolInput.selectedSymbol").label, "09988")
        XCTAssertEqual(waitFor("stockOrder.quantityInput.field").value as? String, "200")
        setHighFrequency(false)
    }

    // The presenter stays mounted behind the full-screen amendment.
    private func amendmentElement(_ id: String) -> XCUIElement {
        element("duo.order.amend").descendants(matching: .any)[id].firstMatch
    }

    @discardableResult
    private func openAmendment(_ rowID: String) -> XCUIElement {
        let order = waitFor(rowID)
        let summary = order.buttons["stockOrder.todayOrder.summary"].firstMatch
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        let scroll = element("duo.order.scroll")
        if scroll.exists && summary.frame.maxY > scroll.frame.maxY - 160 {
            scroll.swipeUp(velocity: .slow)
        }
        summary.tap()
        let amend = order.buttons["stockOrder.todayOrder.action.amend"].firstMatch
        XCTAssertTrue(amend.wait(for: \.isHittable, toEqual: true, timeout: 5))
        amend.tap()
        waitFor("duo.order.amend")
        return summary
    }

    private func assertRailPlacement(in window: CGRect, landscape: Bool, scale: CGFloat = 1) {
        let back = waitFor("duo.order.back").frame
        let settings = waitFor("duo.order.settings").frame
        let refresh = waitFor("duo.order.refresh").frame
        let canvasHeight = (landscape ? 669 : 678) * scale
        let top = window.midY - canvasHeight / 2
        let statusBottom = top + (landscape ? 98 : 150) * scale
        XCTAssertEqual(back.midY - 24 * scale - statusBottom, 16 * scale, accuracy: 2)
        XCTAssertEqual(settings.midY - back.midY, 60 * scale, accuracy: 2)
        XCTAssertEqual(refresh.midY - settings.midY, 52 * scale, accuracy: 2)
        XCTAssertEqual(settings.midX, back.midX, accuracy: 1)
        XCTAssertEqual(refresh.midX, back.midX, accuracy: 1)
    }

    func testLandscapeLayoutPreviewPlacesOrderBesideQuote() {
        launchOrder(layout: "landscape")
        let window = app.windows.firstMatch.frame
        assertRailPlacement(in: window, landscape: true, scale: min(window.width / 951, window.height / 669))
        let divider = waitFor("duo.order.divider").frame
        let form = waitFor("stockOrder.duo.form").frame
        let buy = waitFor("stockOrder.tradeActionBar.buy").frame
        let sell = waitFor("stockOrder.tradeActionBar.sell").frame
        XCTAssertGreaterThan(form.midX, divider.midX)
        XCTAssertGreaterThan(buy.minX, divider.midX)
        XCTAssertLessThan(buy.maxX, sell.minX)
        XCTAssertEqual(buy.midY, sell.midY, accuracy: 1)
        capture("preview-landscape")
        let handle = waitFor("duo.order.divider")
        let start = handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
        let end = start.withOffset(CGVector(dx: -30, dy: 0))
        start.press(forDuration: 0.12, thenDragTo: end)
        XCTAssertLessThan(handle.frame.midX, divider.midX - 8)
        let resized = waitFor("stockOrder.duo.form").frame
        XCTAssertLessThan(resized.minX, form.minX - 8)
        // The AX form can include the adjacent 84 pt rail. The action bar's
        // geometry is the exact width available to the resized ticket.
        let ticket = waitFor("stockOrder.tradeActionBar.geometry").frame
        waitFor("stockOrder.orderTypeInput.selection").tap()
        let options = waitFor("stockOrder.orderTypeActionSheet").frame
        XCTAssertEqual(options.midX, ticket.midX, accuracy: 2)
        waitFor("stockOrder.orderTypeActionSheet.cancel").tap()
        assertGone("stockOrder.orderTypeActionSheet")
        handle.doubleTap()
        XCTAssertEqual(handle.frame.midX, divider.midX, accuracy: 1)
    }

    func testHingePreviewKeepsContentClearOfFold() {
        launchOrder(layout: "hinge")
        XCTAssertFalse(element("duo.order.divider").exists)
        let quote = waitFor("stockOrder.duo.quote").frame
        let ticket = waitFor("stockOrder.duo.form").frame
        XCTAssertGreaterThan(ticket.minX - quote.maxX, 10)
        XCTAssertTrue(waitFor("stockOrder.tradeActionBar.buy").isHittable)
        capture("preview-hinge")
    }

    func testPortraitLayoutPreviewUsesTopNavigation() {
        launchOrder(layout: "portrait")
        XCTAssertFalse(element("duo.order.divider").exists)
        let back = waitFor("duo.order.back").frame
        let settings = waitFor("duo.order.settings").frame
        let refresh = waitFor("duo.order.refresh").frame
        XCTAssertLessThan(back.maxX, settings.minX)
        XCTAssertEqual(back.midY, refresh.midY, accuracy: 1)
        XCTAssertLessThan(back.maxY, waitFor("stockOrder.duo.form").frame.minY)
        capture("preview-portrait")
    }

    func testHighFrequencySectionsKeepOrderAndRestoreNormalActions() {
        launchOrder()
        selectSymbol("09988")
        waitFor("stockOrder.quantityInput.increase").tap()
        setHighFrequency(true)
        XCTAssertTrue(waitFor("stockOrder.advancedTrading.section.trade").isSelected)
        capture("high-frequency-trade")

        if !element("stockOrder.duo.quote").exists {
            switchSection("market", showing: "stockOrder.duo.quote")
            waitFor("stockDetail.quoteData")
            capture("high-frequency-market")
            waitFor("duo.order.search").tap()
            chooseSearchResult("TSLA")
            XCTAssertTrue(waitFor("stockDetail.navbar.title").label.contains("TSLA"))
        }
        switchSection("orders", showing: "stockOrder.duo.orders")
        waitFor("todayOrders.order.stock-order-demo-pending")
        capture("high-frequency-orders")
        switchSection("positions", showing: "stockOrder.duo.positions")
        waitFor("trade.categoryTab.stocks")
        capture("high-frequency-positions")
        switchSection("trade", showing: "stockOrder.duo.form")
        XCTAssertEqual(waitFor("stockOrder.quantityInput.field").value as? String, "200")
        XCTAssertEqual(waitFor("stockOrder.symbolInput.selectedSymbol").label, "09988")

        let buy = waitFor("stockOrder.tradeActionBar.buy")
        let sell = waitFor("stockOrder.tradeActionBar.sell")
        XCTAssertLessThan(buy.frame.maxY, waitFor("stockOrder.advancedTrading.toolbar").frame.minY)
        XCTAssertTrue(buy.isHittable)
        XCTAssertTrue(sell.isHittable)
        buy.tap()
        waitFor("stockOrder.confirmationSheet")
        waitFor("stockOrder.confirmationSheet.button.cancel").tap()
        assertGone("stockOrder.confirmationSheet")

        setHighFrequency(false)
        XCTAssertTrue(buy.isHittable)
        XCTAssertTrue(sell.isHittable)
        XCTAssertEqual(waitFor("stockOrder.quantityInput.field").value as? String, "200")
        capture("restored-normal-trade")
    }

    func testHighFrequencyLandscapePreviewKeepsQuoteAndOmitsMarketTab() {
        launchOrder(layout: "landscape")
        setHighFrequency(true)
        XCTAssertFalse(element("stockOrder.advancedTrading.section.market").exists)
        let quote = waitFor("stockOrder.duo.quote")
        let initialWidth = quote.frame.width
        for (section, page) in [
            ("orders", "stockOrder.duo.orders"),
            ("positions", "stockOrder.duo.positions"),
            ("trade", "stockOrder.duo.form")
        ] {
            switchSection(section, showing: page)
            XCTAssertEqual(quote.frame.width, initialWidth, accuracy: 1)
            XCTAssertLessThan(quote.frame.maxX, waitFor("stockOrder.advancedTrading.section.trade").frame.minX)
            capture("preview-high-frequency-landscape-\(section)")
        }
        setHighFrequency(false)
    }

    func testHighFrequencyToolbarHidesDuringScrollAndReturnsAfterIdle() {
        launchOrder()
        setHighFrequency(true)
        let toolbarID = "stockOrder.advancedTrading.toolbar"
        let initialY = waitFor(toolbarID).frame.midY
        let scroll = waitFor("duo.order.scroll")
        let start = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.65))
        let end = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.28))
        // Release at rest so deceleration doesn't affect the one-second delay.
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: 350, thenHoldForDuration: 0.15)
        capture("high-frequency-scroll")
        // The switcher is removed and recreated. Query each state separately
        // so the element resolved before the drag cannot supply a stale frame.
        XCTAssertTrue(
            element(toolbarID).waitForNonExistence(timeout: 0.55),
            "The hidden switcher remained in the accessibility tree"
        )
        let restored = element(toolbarID)
        XCTAssertTrue(restored.waitForExistence(timeout: 3), "Switcher did not return after scrolling")
        let trade = element("stockOrder.advancedTrading.section.trade")
        XCTAssertTrue(trade.wait(for: \.isHittable, toEqual: true, timeout: 2))
        XCTAssertEqual(restored.frame.midY, initialY, accuracy: 1)
        capture("high-frequency-idle")
        setHighFrequency(false)
    }

    private func setHighFrequency(_ enabled: Bool, dismissByDrag: Bool = false) {
        waitFor("duo.order.settings").tap()
        let toggle = waitFor("stockOrder.debug.highFrequencyTrading")
        let expected = enabled ? "1" : "0"
        if toggle.value as? String != expected {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        }
        XCTAssertEqual(toggle.value as? String, expected)
        if dismissByDrag {
            capture("settings-before-drag")
            dragHandle(waitFor("stockOrder.duo.settings.handle"), by: 240)
        } else {
            waitFor("stockOrder.debug.close").tap()
        }
        assertGone("stockOrder.debug.panel")
        if enabled {
            waitFor("stockOrder.advancedTrading.toolbar")
        } else {
            assertGone("stockOrder.advancedTrading.toolbar")
        }
    }

    private func switchSection(_ section: String, showing page: String) {
        let button = waitFor("stockOrder.advancedTrading.section.\(section)")
        button.tap()
        waitFor(page)
        XCTAssertTrue(button.isSelected, "Expected the \(section) section")
    }

    private func launchOrder(layout: String? = nil) {
        app.launchArguments += ["-DuoInitialTab", "2", "-DuoStockOrder"]
        if let layout {
            app.launchArguments += ["-DuoStockOrderLayout", layout]
        }
        app.launch()
        waitFor("duo.order")
        waitFor("stockOrder.duo.form")
    }

    private func selectSymbol(_ symbol: String) {
        openSymbolSearch()
        chooseSearchResult(symbol)
        waitFor("stockOrder.symbolInput.selectedSymbol")
    }

    private func openSymbolSearch() {
        let selected = element("stockOrder.symbolInput.selectedSymbol")
        if selected.exists {
            selected.tap()
        } else {
            waitFor("stockOrder.symbolInput.emptyField").tap()
        }
    }

    private func chooseSearchResult(_ symbol: String) {
        let query = app.textFields["stockOrder.symbolSearchSheet.searchBox"].firstMatch
        XCTAssertTrue(query.waitForExistence(timeout: 5))
        query.tap()
        query.typeText(symbol)
        let result = waitFor("stockOrder.symbolSearchSheet.result.\(symbol)")
        capture("symbol-search-\(symbol)")
        result.tap()
        assertGone("stockOrder.symbolSearchSheet")
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    @discardableResult
    private func waitFor(
        _ id: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIElement {
        let result = element(id)
        XCTAssertTrue(result.exists || result.waitForExistence(timeout: 8), "Missing \(id)", file: file, line: line)
        return result
    }

    private func assertGone(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element(id).waitForNonExistence(timeout: 5), "Still showing \(id)", file: file, line: line)
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
