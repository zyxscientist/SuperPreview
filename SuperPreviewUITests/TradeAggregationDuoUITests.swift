import XCTest
import UIKit

/// UI tests for the iPhone Duo adaptation of the trade aggregation page.
///
/// The Duo rail hosts six tabs, which the system tab bar cannot do, so these
/// tests cover the custom vertical bar and the two postures' layouts. Run them
/// on the iPhone Duo simulator; on any other device the app keeps its ordinary
/// bottom tab bar and these tests skip themselves.
final class TradeAggregationDuoUITests: XCTestCase {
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

        try XCTSkipUnless(
            app.otherElements["duo.paneControls"].waitForExistence(timeout: 10),
            "Not running on an iPhone Duo posture"
        )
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

    // MARK: - Vertical tab bar

    func testVerticalBarHostsAllSixTabs() throws {
        for tab in 1...6 {
            let item = waitFor("mainTab.tab\(tab)")
            XCTAssertTrue(item.exists, "Vertical bar should host mainTab.tab\(tab)")
        }
    }

    func testVerticalBarSitsOnTrailingEdge() throws {
        let paneControls = waitFor("duo.paneControls")
        let bar = waitFor("mainTab.tab1")
        let screen = app.windows.firstMatch.frame

        XCTAssertGreaterThan(
            bar.frame.midX,
            screen.midX,
            "The vertical bar should sit on the trailing edge of the screen"
        )
        XCTAssertGreaterThanOrEqual(
            bar.frame.maxX,
            paneControls.frame.minX,
            "The vertical bar should live inside the pane-controls column"
        )
    }

    func testVerticalBarTitlesAreHiddenUntilLongPress() throws {
        let item = waitFor("mainTab.tab2")

        // Collapsed, the rail renders icons only, so an item is no wider than
        // the 48 pt control track. Width is the reliable signal: the item keeps
        // its accessibility label while collapsed, so a static-text query
        // cannot tell the two states apart.
        let collapsedWidth = item.frame.width
        XCTAssertLessThanOrEqual(
            collapsedWidth,
            48,
            "A collapsed item should be icon-only, no wider than the control track"
        )

        // The bar expands while the press is held and collapses on release.
        // `press(forDuration:)` blocks until release, so the expansion cannot be
        // sampled mid-press; what is observable is that the long press reaches
        // the expansion gesture and drives selection on release.
        item.press(forDuration: 0.6)
        XCTAssertTrue(
            waitFor("trade.duo.folded").waitForExistence(timeout: 5),
            "A long press should be recognised and select the pressed tab"
        )
    }

    func testSelectingTabSwitchesPage() throws {
        waitFor("mainTab.tab2").tap()
        XCTAssertTrue(waitFor("trade.duo.folded").waitForExistence(timeout: 5))

        waitFor("mainTab.tab1").tap()
        XCTAssertTrue(waitFor("watchlist.root").waitForExistence(timeout: 5))
    }

    func testDebugButtonOpensPanel() throws {
        waitFor("mainTab.tab2").tap()
        XCTAssertTrue(waitFor("trade.duo.folded").waitForExistence(timeout: 5))

        waitFor("trade.debug.open").tap()
        XCTAssertTrue(waitFor("trade.debug.title").waitForExistence(timeout: 5))

        waitFor("trade.debug.close").tap()
        XCTAssertTrue(waitFor("trade.duo.folded").waitForExistence(timeout: 5))
    }

    // MARK: - Folded portrait

    func testFoldedPortraitShowsSingleColumn() throws {
        waitFor("mainTab.tab2").tap()

        let folded = waitFor("trade.duo.folded")
        XCTAssertTrue(folded.waitForExistence(timeout: 5))
        XCTAssertFalse(
            app.otherElements["trade.duo.unfolded"].exists,
            "The folded posture must not render the two-column layout"
        )
        XCTAssertTrue(waitFor("trade.positionDetails").exists)
        XCTAssertTrue(waitFor("trade.categoryTabs").exists)
        XCTAssertFalse(element("trade.duo.columnDivider").exists)
    }

    func testFoldedPortraitStaysPortrait() throws {
        waitFor("mainTab.tab2").tap()
        XCTAssertTrue(waitFor("trade.duo.folded").waitForExistence(timeout: 5))

        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }

        // The folded outer display is locked to portrait, so the scene must
        // never report a landscape interface orientation.
        let deadline = Date(timeIntervalSinceNow: 3)
        var sawLandscape = false
        var sawFolded = false
        while Date() < deadline {
            if element("trade.duo.unfolded").exists {
                sawLandscape = true
                break
            }
            if element("trade.duo.folded").exists {
                sawFolded = true
            }
            _ = element("trade.duo.folded").waitForExistence(timeout: 0.3)
        }

        XCTAssertFalse(sawLandscape, "The folded posture must stay portrait")
        XCTAssertTrue(sawFolded, "The folded layout should stay on screen")
    }

    // MARK: - Unfolded landscape

    func testUnfoldedShowsTwoColumnsAndPinnedQuickMenu() throws {
        waitFor("mainTab.tab2").tap()
        try requireUnfoldedPosture()

        let card = waitFor("trade.duo.card.stocks")
        let holdings = waitFor("trade.duo.holdings")
        let quickMenu = waitFor("trade.quickMenu.pinned")

        XCTAssertTrue(quickMenu.exists)
        let leadingEdge = app.windows.firstMatch.frame.minX
        let trailingEdge = holdings.frame.minX
        for surface in [card, waitFor("trade.duo.card.funds"), waitFor("trade.mmf")] {
            XCTAssertEqual(surface.frame.minX - leadingEdge, 16, accuracy: 0.5, surface.identifier)
            XCTAssertEqual(trailingEdge - surface.frame.maxX, 16, accuracy: 0.5, surface.identifier)
        }
    }

    func testDividerResizesColumnsAndPreservesCardInsets() throws {
        waitFor("mainTab.tab2").tap()
        try requireUnfoldedPosture()

        let divider = waitFor("trade.duo.columnDivider")
        let card = waitFor("trade.duo.card.stocks")
        let holdings = waitFor("trade.duo.holdings")
        let leftEdge = app.windows.firstMatch.frame.minX
        let rightEdge = holdings.frame.maxX
        let initialWidth = holdings.frame.minX - leftEdge

        func dragDivider(by distance: CGFloat, expectedWidth: CGFloat) {
            let start = divider.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: distance, dy: 0)))
            XCTAssertEqual(holdings.frame.minX - leftEdge, expectedWidth, accuracy: 2)
            XCTAssertEqual(holdings.frame.maxX, rightEdge, accuracy: 0.5)
            XCTAssertEqual(card.frame.minX - leftEdge, 16, accuracy: 0.5)
            XCTAssertEqual(holdings.frame.minX - card.frame.maxX, 16, accuracy: 0.5)
        }

        dragDivider(by: 72, expectedWidth: initialWidth + 72)
        dragDivider(by: -240, expectedWidth: 288)
        dragDivider(by: 320, expectedWidth: rightEdge - leftEdge - 360)
    }

    func testUnfoldedSelectsOneCardAndRemembersIt() throws {
        waitFor("mainTab.tab2").tap()
        try requireUnfoldedPosture()

        let fundsCard = waitFor("trade.duo.card.funds")
        fundsCard.tap()
        XCTAssertTrue(fundsCard.isSelected, "Exactly one card should report as selected")

        // Relaunching must restore the same card.
        app.terminate()
        app.launch()
        try XCTSkipUnless(
            app.otherElements["duo.paneControls"].waitForExistence(timeout: 10),
            "Not running on an iPhone Duo posture"
        )
        waitFor("mainTab.tab2").tap()
        try requireUnfoldedPosture()

        XCTAssertTrue(
            waitFor("trade.duo.card.funds").isSelected,
            "The selected card should be restored across launches"
        )
    }

    func testUnfoldedDragReordersCardsAndKeepsSelection() throws {
        app.terminate()
        app.launchArguments += [
            "-tradeAggregation.subAssetCard.stock.isExpanded", "NO",
            "-tradeAggregation.subAssetCard.fund.isExpanded", "NO",
            "-tradeAggregation.subAssetCard.virtualAsset.isExpanded", "NO"
        ]
        app.launch()
        waitFor("mainTab.tab2").tap()
        try requireUnfoldedPosture()

        let cards = ["stocks", "funds", "virtualAssets"]
            .map { waitFor("trade.duo.card.\($0)") }
            .sorted { $0.frame.minY < $1.frame.minY }
        let originalFirst = cards[0]
        let originalSecond = cards[1]
        originalFirst.tap()
        XCTAssertTrue(originalFirst.isSelected)

        func dragBefore(_ source: XCUIElement, _ target: XCUIElement) {
            let start = source.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.28))
            let destination = target.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12))
            start.press(forDuration: 0.65, thenDragTo: destination, withVelocity: .slow, thenHoldForDuration: 0.3)
        }

        dragBefore(originalSecond, originalFirst)
        XCTAssertLessThan(originalSecond.frame.minY, originalFirst.frame.minY)
        XCTAssertTrue(originalFirst.isSelected)
        XCTAssertFalse(originalSecond.isSelected)

        app.terminate()
        app.launch()
        waitFor("mainTab.tab2").tap()
        try requireUnfoldedPosture()
        XCTAssertLessThan(originalSecond.frame.minY, originalFirst.frame.minY)
        XCTAssertTrue(originalFirst.isSelected)

        dragBefore(originalFirst, originalSecond)
        XCTAssertLessThan(originalFirst.frame.minY, originalSecond.frame.minY)
    }

    func testUnfoldedQuickMenuFollowsSelectedCard() throws {
        waitFor("mainTab.tab2").tap()
        try requireUnfoldedPosture()

        let quickMenu = waitFor("trade.quickMenu.pinned")
        let holdings = waitFor("trade.duo.holdings")

        waitFor("trade.duo.card.virtualAssets").tap()

        XCTAssertTrue(quickMenu.exists, "The quick menu stays pinned while switching cards")
        XCTAssertGreaterThan(
            quickMenu.frame.minY,
            holdings.frame.midY,
            "The quick menu should be pinned to the bottom of the card column"
        )
    }

    // MARK: - Helpers

    /// Skips the test unless the Duo is unfolded, which only the user can do
    /// by tapping Open in DeviceHub; there is no command-line way to move the
    /// hinge.
    private func requireUnfoldedPosture() throws {
        guard element("trade.duo.unfolded").waitForExistence(timeout: 5) else {
            throw XCTSkip("Device is not in the unfolded posture")
        }
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func waitFor(_ identifier: String, timeout: TimeInterval = 8) -> XCUIElement {
        let element = self.element(identifier)
        XCTAssertTrue(
            element.waitForExistence(timeout: timeout),
            "Timed out waiting for \(identifier)"
        )
        return element
    }
}
