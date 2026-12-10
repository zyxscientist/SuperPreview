//
//  DuoVerticalTabBarHost.swift
//  SuperPreview
//
//  组件名称：Duo 纵向主导航栏宿主
//  简介：把 YFFinancial 前端团队的 `TabBarView`（纵向液态玻璃栏）接入 SwiftUI，
//        并按系统真实的纵向轨道（`UIView.LayoutRegion.bar(onEdge:)`）定位。
//  用于：iPhone Duo 侧边 Pane controls 区域的六个一级入口。
//

import SwiftUI
import UIKit

/// Hosts the shared UIKit `TabBarView` as a vertical rail on iPhone Duo.
///
/// The bar itself is the frontend team's implementation, so its Liquid Glass
/// capsule, selection lens, long-press expansion and spring motion all behave
/// exactly like the shipping app. This host only supplies the items, mirrors
/// the selection, and places the bar on the rail the system reserves for it.
struct DuoVerticalTabBarHost: UIViewRepresentable {
    @Binding var selectedTab: AppTab
    let debugTitle: String
    let debugAction: () -> Void
    @Environment(\.demoLanguage) private var language

    init(
        selectedTab: Binding<AppTab>,
        debugTitle: String,
        debugAction: @escaping () -> Void = {}
    ) {
        self._selectedTab = selectedTab
        self.debugTitle = debugTitle
        self.debugAction = debugAction
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> DuoVerticalRailContainerView {
        let container = DuoVerticalRailContainerView()
        context.coordinator.attach(to: container)
        return container
    }

    func updateUIView(_ container: DuoVerticalRailContainerView, context: Context) {
        context.coordinator.parent = self
        container.onDebugTap = debugAction
        container.setDebugTitle(debugTitle)
        context.coordinator.sync()
    }

    final class Coordinator: NSObject, TabBarViewDelegate {
        var parent: DuoVerticalTabBarHost
        private weak var container: DuoVerticalRailContainerView?

        init(parent: DuoVerticalTabBarHost) {
            self.parent = parent
        }

        func attach(to container: DuoVerticalRailContainerView) {
            self.container = container
            container.tabBar.delegate = self
            sync()
        }

        func sync() {
            guard let container else { return }
            let language = parent.language
            let items = AppTab.allCases.enumerated().map { index, tab in
                GlassTabBarItem(
                    id: "superpreview-tab-\(index)",
                    title: tab.title(language: language),
                    image: UIImage(named: tab.inactiveImageName)?.withRenderingMode(.alwaysOriginal),
                    selectedImage: UIImage(named: tab.activeImageName)?.withRenderingMode(.alwaysOriginal),
                    accessibilityIdentifier: "mainTab.tab\(tab.rawValue + 1)"
                )
            }
            container.tabBar.setItems(items, selectedIndex: parent.selectedTab.rawValue)
            container.tabBar.setSelectedIndex(parent.selectedTab.rawValue, animated: false)
            container.applyStyle(isDark: container.traitCollection.userInterfaceStyle == .dark)
            container.setNeedsLayout()
        }

        func tabBarView(_ tabBarView: TabBarView, didSelect item: GlassTabBarItem, at index: Int) {
            select(index)
        }

        func tabBarView(_ tabBarView: TabBarView, didReselect item: GlassTabBarItem, at index: Int) {
            select(index)
        }

        private func select(_ index: Int) {
            guard let tab = AppTab(rawValue: index), parent.selectedTab != tab else { return }
            parent.selectedTab = tab
        }
    }
}

/// Positions the debug button and `TabBarView` on the rail the system reserves
/// for vertical bars.
///
/// `UIView.LayoutRegion.bar(onEdge:)` reports where the system places its own
/// vertical bar, so the app bar sits on the same track instead of a hard-coded
/// inset. The bar is pinned to the rail's bottom edge, matching the shipping
/// app, and widens around the rail's center line while expanded.
final class DuoVerticalRailContainerView: UIView {
    let tabBar = TabBarView(style: .automatic)

    /// Matches the shipping app: the bar uses the same 48 pt rail extent.
    private static let railExtent = TabBarView.verticalBarExtent
    /// The debug button is a glass circle on the rail, below the system's
    /// status indicators.
    private static let debugButtonExtent: CGFloat = 48

    private let debugButton = UIButton(type: .custom)
    private var debugEffectView: UIView?
    private var lockedExpandedFrame: CGRect?
    private var railTraitRegistration: (any UITraitChangeRegistration)?

    /// Invoked when the debug button is tapped.
    var onDebugTap: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = true

        tabBar.isVertical = true
        tabBar.onExpandedChange = { [weak self] in
            // The bar lays out and starts its size spring right after this
            // callback, so the model frame has to land here, not later.
            self?.layoutBarFrame()
        }
        addSubview(tabBar)

        configureDebugButton()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        if let railTraitRegistration {
            MainActor.assumeIsolated {
                unregisterForTraitChanges(railTraitRegistration)
            }
        }
    }

    // MARK: - Debug button

    private func configureDebugButton() {
        debugButton.addTarget(self, action: #selector(handleDebugTap), for: .touchUpInside)
        debugButton.accessibilityIdentifier = "trade.debug.open"
        debugButton.titleLabel?.font = UIFont(name: "PlusJakartaSans-Medium", size: 13)
            ?? .systemFont(ofSize: 13, weight: .medium)
        debugButton.titleLabel?.adjustsFontSizeToFitWidth = true
        debugButton.titleLabel?.minimumScaleFactor = 0.7
        debugButton.setTitleColor(UIColor(named: "color-text1") ?? .label, for: .normal)

        if #available(iOS 26.0, *) {
            let effect = UIGlassEffect(style: .regular)
            effect.isInteractive = true
            let effectView = UIVisualEffectView(effect: effect)
            effectView.isUserInteractionEnabled = false
            effectView.layer.cornerRadius = Self.debugButtonExtent * 0.5
            debugEffectView = effectView
            debugButton.insertSubview(effectView, at: 0)
        } else {
            let effectView = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterial))
            effectView.isUserInteractionEnabled = false
            effectView.layer.cornerRadius = Self.debugButtonExtent * 0.5
            effectView.clipsToBounds = true
            debugEffectView = effectView
            debugButton.insertSubview(effectView, at: 0)
        }

        addSubview(debugButton)
    }

    func setDebugTitle(_ title: String) {
        guard debugButton.title(for: .normal) != title else { return }
        debugButton.setTitle(title, for: .normal)
        debugButton.accessibilityLabel = title
    }

    @objc private func handleDebugTap() {
        onDebugTap?()
    }

    // MARK: - Style

    func applyStyle(isDark: Bool) {
        var style = isDark ? TabBarStyle.dark : TabBarStyle.default
        style.titleFont = UIFont(name: "PlusJakartaSans-SemiBold", size: 10)
            ?? .systemFont(ofSize: 10, weight: .semibold)
        style.textColor = UIColor(named: "color-text-60") ?? .secondaryLabel
        style.selectedTextColor = UIColor(named: "color-blue1") ?? .systemBlue
        style.innerInset = TabBarView.defaultInnerInset
        tabBar.style = style
    }

    // MARK: - Layout

    override func didMoveToWindow() {
        super.didMoveToWindow()
        registerRailTraitChanges()
        setNeedsLayout()
    }

    /// Re-reads the rail whenever the traits that decide its edge change.
    private func registerRailTraitChanges() {
        guard railTraitRegistration == nil else { return }
        if #available(iOS 27.1, *) {
            railTraitRegistration = registerForTraitChanges(
                UITraitCollection.systemTraitsAffectingVerticalBarEdge
            ) { (self: Self, _: UITraitCollection) in
                self.setNeedsLayout()
            }
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layoutBarFrame()
    }

    private func layoutBarFrame() {
        guard bounds.width > 0, bounds.height > 0 else { return }
        // A scale spring is running; writing the frame would cancel it.
        guard !tabBar.isPlayingSizeSpring else { return }

        // The rail is where the system places its own vertical bar, directly
        // below the status indicators it renders in this strip. The debug
        // button takes the top of that rail and the tab bar its bottom, which
        // is how the design distributes the two groups along the column.
        let rail = verticalBarRail
        let columnMidX = rail?.midX ?? bounds.maxX - Self.railExtent * 0.5
        let columnTop = rail?.minY ?? bounds.minY
        let columnBottom = rail?.maxY ?? bounds.maxY
        let columnWidth = rail?.width ?? Self.railExtent

        debugButton.frame = CGRect(
            x: columnMidX - Self.debugButtonExtent * 0.5,
            y: columnTop,
            width: Self.debugButtonExtent,
            height: Self.debugButtonExtent
        )
        debugEffectView?.frame = debugButton.bounds

        // Keep the bar clear of the debug button on short rails.
        let availableHeight = max(0, columnBottom - debugButton.frame.maxY)

        if tabBar.isExpanded {
            if lockedExpandedFrame == nil {
                let height = min(tabBar.verticalContentHeight, availableHeight)
                let width = min(tabBar.expandedVerticalWidth, bounds.width)
                guard height > 0, width > 0 else { return }
                let x = min(
                    max(columnMidX - width * 0.5, bounds.minX),
                    bounds.maxX - width
                )
                lockedExpandedFrame = CGRect(
                    x: x,
                    y: columnBottom - height,
                    width: width,
                    height: height
                )
                tabBar.frame = lockedExpandedFrame ?? .zero
            }
        } else {
            lockedExpandedFrame = nil
            let height = min(tabBar.verticalContentHeight, availableHeight)
            let width = columnWidth
            guard height > 0, width > 0 else { return }
            let x = min(
                max(columnMidX - width * 0.5, bounds.minX),
                bounds.maxX - width
            )
            tabBar.frame = CGRect(x: x, y: columnBottom - height, width: width, height: height)
        }
    }

    /// The system vertical-bar rail expressed in this view's coordinates.
    ///
    /// Returns `nil` on devices and orientations where the system never places
    /// a vertical bar, so callers can fall back to a trailing-edge column.
    private var verticalBarRail: CGRect? {
        if #available(iOS 27.1, *), traitCollection.verticalBarEdge != .unspecified,
           let window {
            let edge: NSDirectionalRectEdge = traitCollection.verticalBarEdge == .leading
                ? .leading
                : .trailing
            let windowRail = window
                .layoutGuide(for: .bar(onEdge: edge, extent: Self.railExtent))
                .layoutFrame
            guard !windowRail.isEmpty else { return nil }
            let rail = convert(windowRail, from: window)
            guard rail.midX >= bounds.minX, rail.midX <= bounds.maxX else { return nil }
            return rail
        }
        return nil
    }
}

private struct DuoVerticalTabBarHost_Previews: PreviewProvider {
    struct Preview: View {
        @State private var selectedTab: AppTab = .tab2

        var body: some View {
            ZStack(alignment: .trailing) {
                Color("color-base1")
                DuoVerticalTabBarHost(selectedTab: $selectedTab, debugTitle: "调试")
            }
            .frame(width: 466, height: 678)
            .environment(\.demoLanguage, .simplifiedChinese)
        }
    }

    static var previews: some View {
        Preview()
            .previewDisplayName("Duo 纵向栏 · 折叠")
    }
}
