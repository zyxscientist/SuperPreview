//
//  TabBarContentView.swift
//  TabBar
//
//  Created by Sun on 2026/4/21.
//

import UIKit

// MARK: - TabBarContentView

/// TabBar 的核心内容视图，负责所有 tab 项的布局、渲染和手势处理。
///
/// 视图层级结构：
/// ```
/// TabBarContentView
/// └── GlassBackgroundContainerView（毛玻璃背景容器）
///     └── containerView
///         └── LiquidLensView（选中指示器容器）
///             ├── contentView → 各 TabBarItemContentView（未选中态）
///             └── selectedContentView → 各 TabBarItemContentView（选中态）
/// ```
@MainActor
final class TabBarContentView: UIView, UIGestureRecognizerDelegate {
    /// 内部 item 数据，包含 `GlassTabBarItem` 数据模型和交互闭包。
    struct Item {
        let tabBarItem: GlassTabBarItem
        /// 选中回调，参数表示是否为长按展开松手触发。
        let action: (Bool) -> Void
        /// 双击回调。为 nil 时不启用双击检测。
        let doubleTapAction: (() -> Void)?
        /// 长按上下文菜单回调。
        let contextAction: ((UILongPressGestureRecognizer, ContextExtractedContentContainingView) -> Void)?

        var id: AnyHashable {
            AnyHashable(tabBarItem.id)
        }
    }

    /// 更新参数，包含主题、选中索引和布局方向。
    struct Params: Equatable {
        var theme: TabBarStyle
        var selectedIndex: Int?
        var isVertical: Bool = false
        /// 纵向长按展开中：item 恢复横向样式（图标 + 下方标题）纵向排列。
        var isExpanded: Bool = false
    }

    private let backgroundContainer: GlassBackgroundContainerView
    private let liquidLensView: LiquidLensView
    private let containerView: UIView

    private var itemContentViews: [AnyHashable: TabBarItemContentView] = [:]
    private var selectedItemContentViews: [AnyHashable: TabBarItemContentView] = [:]

    private var tabSelectionRecognizer: TabSelectionRecognizer?

    private(set) var items: [Item] = []
    private var params: Params?
    /// 上次全量 update 的内容尺寸，跟手轻量路径复用，避免每帧重排 item。
    private var lastTabsSize: CGSize = .zero

    var onNeedsUpdate: ((ViewTransition) -> Void)?
    var onExpandedChange: ((Bool) -> Void)?
    /// 手指还按在栏上跟手拖动。
    var isTrackingSelection: Bool { selectionGestureState != nil }
    /// 按下的格子，松手切页时用。
    private var pressedItemId: AnyHashable?

    /// 拖拽手势状态：起始轴坐标、当前轴坐标、item 沿轴长度、当前悬停 item id。
    private var selectionGestureState: (startOffset: CGFloat, currentOffset: CGFloat, itemLength: CGFloat, itemId: AnyHashable)?
    /// 双击等待期间临时覆盖的选中 item id。
    private var overrideSelectedItemId: AnyHashable?
    /// 双击检测的 pending 状态。
    private var pendingDoubleTap: (id: AnyHashable, token: UUID)?
    private nonisolated(unsafe) var pendingDoubleTapTimer: Foundation.Timer?

    override init(frame: CGRect) {
        backgroundContainer = GlassBackgroundContainerView()
        liquidLensView = LiquidLensView()
        containerView = UIView()

        super.init(frame: frame)

        // 强制 compact size class，确保 TabBar 在所有设备上使用紧凑布局
        if #available(iOS 17.0, *) {
            traitOverrides.verticalSizeClass = .compact
            traitOverrides.horizontalSizeClass = .compact
        }

        addSubview(backgroundContainer)
        backgroundContainer.contentView.addSubview(containerView)
        containerView.addSubview(liquidLensView)

        let tabRecognizer = TabSelectionRecognizer(target: self, action: #selector(onTabSelectionGesture(_:)))
        tabSelectionRecognizer = tabRecognizer
        containerView.addGestureRecognizer(tabRecognizer)

        let contextGesture = UILongPressGestureRecognizer(target: self, action: #selector(onContextGesture(_:)))
        contextGesture.minimumPressDuration = 0.3
        contextGesture.delegate = self
        containerView.addGestureRecognizer(contextGesture)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        pendingDoubleTapTimer?.invalidate()
    }

    func deferSelection(to scrollRecognizer: UIGestureRecognizer) {
        tabSelectionRecognizer?.require(toFail: scrollRecognizer)
    }

    /// 长按在纵向布局下展开栏体；横向按住用于抬起透镜，不能被 0.3s 长按打断。
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard gestureRecognizer is UILongPressGestureRecognizer else {
            return super.gestureRecognizerShouldBegin(gestureRecognizer)
        }
        return params?.isVertical == true
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        guard params?.isVertical == true else { return false }
        return (gestureRecognizer is UILongPressGestureRecognizer && otherGestureRecognizer === tabSelectionRecognizer)
            || (otherGestureRecognizer is UILongPressGestureRecognizer && gestureRecognizer === tabSelectionRecognizer)
    }

    // MARK: - 更新入口

    func update(items: [Item], params: Params, availableSize: CGSize, transition: ViewTransition) -> CGSize {
        let maxWidth = params.theme.maxBarWidth
        let constrainedSize = CGSize(
            width: params.isVertical ? availableSize.width : min(maxWidth, availableSize.width),
            height: availableSize.height
        )

        cleanupPendingStateIfNeeded(newItems: items)
        if self.params?.isVertical != params.isVertical {
            tabSelectionRecognizer?.state = .cancelled
            selectionGestureState = nil
        }

        let previousParams = self.params
        self.items = items
        self.params = params

        switch params.theme.appearance {
        case .automatic:
            overrideUserInterfaceStyle = .unspecified
        case .light:
            overrideUserInterfaceStyle = .light
        case .dark:
            overrideUserInterfaceStyle = .dark
        }
        let isDark = params.theme.resolvedIsDark(for: traitCollection)

        let innerInset = params.theme.innerInset
        let itemHeight = params.isVertical && !params.isExpanded ? TabBarView.verticalItemHeight : params.theme.itemHeight

        let (itemWidths, totalItemsWidth) = calculateItemWidths(
            items: items,
            style: params.theme,
            availableItemsWidth: max(0.0, constrainedSize.width - innerInset * 2.0)
        )

        let contentWidth = innerInset * 2.0 + totalItemsWidth
        let tabsSize = params.isVertical
            ? CGSize(width: constrainedSize.width, height: itemHeight * CGFloat(items.count) + TabBarView.verticalEndInset * 2.0)
            : CGSize(width: min(constrainedSize.width, contentWidth), height: itemHeight + innerInset * 2.0)
        lastTabsSize = tabsSize

        let selectionFrame = layoutItemViews(
            items: items,
            itemWidths: itemWidths,
            tabsSize: tabsSize,
            innerInset: innerInset,
            itemHeight: itemHeight,
            previousParams: previousParams,
            params: params,
            transition: transition
        )

        let tabsFrame = CGRect(origin: .zero, size: tabsSize)
        transition.setFrame(view: containerView, frame: tabsFrame)
        transition.setFrame(view: liquidLensView, frame: tabsFrame)

        let lensSelection = calculateLensSelection(
            selectionFrame: selectionFrame,
            tabsSize: tabsSize,
            innerInset: innerInset
        )
        let verticalLens = verticalLensMetrics(
            length: lensSelection.length,
            barWidth: tabsSize.width,
            isExpanded: params.isExpanded
        )
        // 跟手用 immediate；单击抬起滑动用 spring。单击过程中保持抬起，才有液态玻璃。
        let isLensLifted = selectionGestureState != nil || liquidLensView.isTapSliding
        let lensTransition: ViewTransition = selectionGestureState != nil ? .immediate : transition
        liquidLensView.update(
            size: tabsSize,
            cornerRadius: min(tabsSize.width, tabsSize.height) * 0.5,
            selectionOrigin: params.isVertical
                ? CGPoint(x: verticalLens.originX, y: lensSelection.offset)
                : CGPoint(x: lensSelection.offset, y: 0.0),
            selectionSize: params.isVertical
                ? verticalLens.size
                : CGSize(width: lensSelection.length, height: tabsSize.height),
            inset: innerInset,
            liftedInset: 6.0,
            isDark: isDark,
            isLifted: isLensLifted,
            frosted: params.isVertical && params.isExpanded,
            transition: transition,
            lensTransition: lensTransition
        )

        transition.setFrame(view: backgroundContainer, frame: tabsFrame)
        backgroundContainer.update(
            size: tabsSize,
            isDark: isDark,
            frosted: params.isVertical && params.isExpanded,
            transition: transition
        )

        return tabsSize
    }

    /// 长按跟手：只推透镜位置/形变，不重建 item、不重排、不刷栏体玻璃。
    private func updateTrackingLens() {
        guard let params, params.isVertical, selectionGestureState != nil, lastTabsSize.width > 0 else {
            onNeedsUpdate?(.immediate)
            return
        }
        let innerInset = params.theme.innerInset
        let isDark = params.theme.resolvedIsDark(for: traitCollection)
        let lensSelection = calculateLensSelection(
            selectionFrame: nil,
            tabsSize: lastTabsSize,
            innerInset: innerInset
        )
        let verticalLens = verticalLensMetrics(
            length: lensSelection.length,
            barWidth: lastTabsSize.width,
            isExpanded: params.isExpanded
        )
        liquidLensView.update(
            size: lastTabsSize,
            cornerRadius: min(lastTabsSize.width, lastTabsSize.height) * 0.5,
            selectionOrigin: CGPoint(x: verticalLens.originX, y: lensSelection.offset),
            selectionSize: verticalLens.size,
            inset: innerInset,
            liftedInset: 6.0,
            isDark: isDark,
            isLifted: true,
            frosted: params.isExpanded,
            transition: .immediate,
            lensTransition: .immediate
        )
    }

    // MARK: - 布局计算

    private func cancelPendingDoubleTap() {
        pendingDoubleTapTimer?.invalidate()
        pendingDoubleTapTimer = nil
        pendingDoubleTap = nil
    }

    private func cleanupPendingStateIfNeeded(newItems: [Item]) {
        let newIds = Set(newItems.map(\.id))
        let oldIds = Set(items.map(\.id))
        guard newIds != oldIds else { return }

        cancelPendingDoubleTap()
        overrideSelectedItemId = nil
        selectionGestureState = nil
    }

    private func calculateItemWidths(
        items: [Item],
        style: TabBarStyle,
        availableItemsWidth: CGFloat
    ) -> (widths: [CGFloat], totalWidth: CGFloat) {
        guard !items.isEmpty else { return ([], 0.0) }

        var unboundWidths: [CGFloat] = []
        var unboundSum: CGFloat = 0.0
        for item in items {
            let width = TabBarItemContentView.measureWidth(item: item.tabBarItem, style: style)
            unboundWidths.append(width)
            unboundSum += width
        }

        let equalWidth = floorToScreenPixels(availableItemsWidth / CGFloat(items.count), in: traitCollection)
        if unboundWidths.allSatisfy({ $0 <= equalWidth }) {
            let widths = Array(repeating: equalWidth, count: items.count)
            return (widths, equalWidth * CGFloat(items.count))
        } else {
            let norm = unboundSum > 0.0 ? (availableItemsWidth / unboundSum) : 0.0
            var widths: [CGFloat] = []
            var total: CGFloat = 0.0
            for width in unboundWidths {
                let scaled = floorToScreenPixels(width * norm, in: traitCollection)
                widths.append(scaled)
                total += scaled
            }
            return (widths, total)
        }
    }

    private func layoutItemViews(
        items: [Item],
        itemWidths: [CGFloat],
        tabsSize: CGSize,
        innerInset: CGFloat,
        itemHeight: CGFloat,
        previousParams: Params?,
        params: Params,
        transition: ViewTransition
    ) -> CGRect? {
        var validIds = Set<AnyHashable>()
        var selectionFrame: CGRect?
        let isRTL = !params.isVertical && effectiveUserInterfaceLayoutDirection == .rightToLeft
        var cursor: CGFloat = params.isVertical
            ? TabBarView.verticalEndInset
            : (isRTL ? (tabsSize.width - innerInset) : innerInset)

        for (index, item) in items.enumerated() {
            validIds.insert(item.id)
            let sideInset = params.isVertical ? TabBarView.verticalSideInset : innerInset
            let itemSize = CGSize(
                width: params.isVertical ? max(0.0, tabsSize.width - sideInset * 2.0) : itemWidths[index],
                height: itemHeight
            )

            let isNew: Bool
            let itemView: TabBarItemContentView
            if let existing = itemContentViews[item.id] {
                itemView = existing
                isNew = false
            } else {
                let created = TabBarItemContentView()
                created.isUserInteractionEnabled = false
                itemContentViews[item.id] = created
                liquidLensView.contentView.addSubview(created)
                itemView = created
                isNew = true
            }

            let selectedView: TabBarItemContentView
            if let existing = selectedItemContentViews[item.id] {
                selectedView = existing
            } else {
                let created = TabBarItemContentView()
                created.isUserInteractionEnabled = false
                selectedItemContentViews[item.id] = created
                liquidLensView.selectedContentView.addSubview(created)
                selectedView = created
            }

            let isItemSelected: Bool
            if let override = overrideSelectedItemId {
                isItemSelected = override == item.id
            } else {
                isItemSelected = params.selectedIndex == index
            }

            let itemTransition: ViewTransition = isNew ? .immediate : transition

            var displayItem = item.tabBarItem
            // 纵向收起只留图标；长按展开再显示标题。
            if params.isVertical, !params.isExpanded {
                displayItem.title = ""
            }
            itemView.update(item: displayItem, theme: params.theme, isSelected: false, availableSize: itemSize, transition: itemTransition)
            selectedView.update(item: displayItem, theme: params.theme, isSelected: true, availableSize: itemSize, transition: itemTransition)

            itemView.isAccessibilityElement = true
            itemView.accessibilityIdentifier = item.tabBarItem.accessibilityIdentifier
            itemView.accessibilityLabel = item.tabBarItem.title.isEmpty ? item.tabBarItem.id : item.tabBarItem.title
            itemView.accessibilityValue = item.tabBarItem.badgeValue
            itemView.accessibilityTraits = isItemSelected ? [.button, .selected] : [.button]
            itemView.onAccessibilityActivate = { item.action(false) }
            selectedView.accessibilityElementsHidden = true

            let itemOrigin: CGPoint
            if params.isVertical {
                itemOrigin = CGPoint(x: TabBarView.verticalSideInset, y: cursor)
                cursor += itemSize.height
            } else if isRTL {
                cursor -= itemSize.width
                itemOrigin = CGPoint(x: cursor, y: floor((tabsSize.height - itemSize.height) * 0.5))
            } else {
                itemOrigin = CGPoint(x: cursor, y: floor((tabsSize.height - itemSize.height) * 0.5))
                cursor += itemSize.width
            }

            let itemFrame = CGRect(origin: itemOrigin, size: itemSize)
            if isItemSelected {
                selectionFrame = itemFrame
            }

            itemTransition.setFrame(view: itemView, frame: itemFrame)
            itemTransition.setPosition(view: selectedView, position: CGPoint(x: itemFrame.midX, y: itemFrame.midY))
            itemTransition.setBounds(view: selectedView, bounds: CGRect(origin: .zero, size: itemFrame.size))
            itemTransition.setScale(view: selectedView, scale: selectionGestureState != nil ? 1.15 : 1.0)

            if let prev = previousParams, prev.selectedIndex != index, isItemSelected {
                itemView.playSelectionAnimation()
                selectedView.playSelectionAnimation()
            }
        }

        for id in Array(itemContentViews.keys) where !validIds.contains(id) {
            itemContentViews.removeValue(forKey: id)?.removeFromSuperview()
            selectedItemContentViews.removeValue(forKey: id)?.removeFromSuperview()
        }

        return selectionFrame
    }

    /// 长按展开后，选中玻璃相对栏体左右各探出的距离。
    private static let expandedLensOverflow: CGFloat = 4

    /// 纵向选中底色 base 高：当前格子高 + endInset×2。
    /// 配合 offset = item.minY - endInset，收起/展开中心都与图标对齐。
    private static func verticalLensHeight(itemHeight: CGFloat) -> CGFloat {
        itemHeight + TabBarView.verticalEndInset * 2.0
    }

    /// 纵向透镜宽与 originX；高度统一用 `calculateLensSelection` 的 length。
    private func verticalLensMetrics(
        length: CGFloat,
        barWidth: CGFloat,
        isExpanded: Bool
    ) -> (originX: CGFloat, size: CGSize) {
        if isExpanded {
            return (
                -Self.expandedLensOverflow,
                CGSize(width: barWidth + Self.expandedLensOverflow * 2.0, height: length)
            )
        }
        return (0, CGSize(width: barWidth, height: length))
    }

    private func calculateLensSelection(
        selectionFrame: CGRect?,
        tabsSize: CGSize,
        innerInset: CGFloat
    ) -> (offset: CGFloat, length: CGFloat) {
        let isVertical = params?.isVertical == true
        var result: (offset: CGFloat, length: CGFloat)
        if let gesture = selectionGestureState {
            let length = isVertical
                ? Self.verticalLensHeight(itemHeight: gesture.itemLength)
                : gesture.itemLength + innerInset * 2.0
            result = (gesture.currentOffset, length)
        } else if let selectionFrame {
            if isVertical {
                result = (
                    selectionFrame.minY - TabBarView.verticalEndInset,
                    Self.verticalLensHeight(itemHeight: selectionFrame.height)
                )
            } else {
                result = (
                    selectionFrame.minX - innerInset,
                    selectionFrame.width + innerInset * 2.0
                )
            }
        } else {
            result = (0.0, params?.theme.itemHeight ?? TabBarView.defaultItemHeight)
        }
        let totalLength = isVertical ? tabsSize.height : tabsSize.width
        result.offset = max(0.0, min(result.offset, totalLength - result.length))
        return result
    }

    // MARK: - 手势处理

    @objc private func onContextGesture(_ recognizer: UILongPressGestureRecognizer) {
        if params?.isVertical == true {
            handleVerticalExpansion(recognizer)
            return
        }
        guard case .began = recognizer.state else { return }
        let point = recognizer.location(in: containerView)
        guard let itemId = itemId(at: point),
              let item = items.first(where: { $0.id == itemId }),
              item.contextAction != nil
        else { return }

        tabSelectionRecognizer?.state = .cancelled
        selectionGestureState = nil
        onNeedsUpdate?(.spring(duration: 0.4))

        guard let itemView = itemContentViews[itemId] else { return }
        item.contextAction?(recognizer, itemView.contextContainerView)
    }

    private func handleVerticalExpansion(_ recognizer: UILongPressGestureRecognizer) {
        let itemHeight = params?.theme.itemHeight ?? TabBarView.defaultItemHeight
        switch recognizer.state {
        case .began:
            tabSelectionRecognizer?.state = .cancelled
            let point = recognizer.location(in: containerView)
            guard let itemId = itemId(at: point),
                  let index = items.firstIndex(where: { $0.id == itemId })
            else { return }
            // 用展开后的格子位置预计算，避免仍按收起 frame 导致中心偏移。
            let lensY = CGFloat(index) * itemHeight
            selectionGestureState = (lensY, lensY, itemHeight, itemId)
            onExpandedChange?(true)
        case .changed:
            let point = recognizer.location(in: containerView)
            guard let itemId = itemId(at: point) else { return }
            let lensY = point.y - itemHeight * 0.5 - TabBarView.verticalEndInset
            selectionGestureState = (lensY, lensY, itemHeight, itemId)
            updateTrackingLens()
        case .ended:
            let itemId = selectionGestureState?.itemId
            selectionGestureState = nil
            if let index = items.firstIndex(where: { $0.id == itemId }), index != params?.selectedIndex {
                items[index].action(true)
            }
            onExpandedChange?(false)
        case .cancelled, .failed:
            selectionGestureState = nil
            onExpandedChange?(false)
        default:
            break
        }
    }

    @objc private func onTabSelectionGesture(_ recognizer: TabSelectionRecognizer) {
        guard !items.isEmpty, params?.isExpanded != true else { return }
        let innerInset = params?.theme.innerInset ?? TabBarView.defaultInnerInset
        switch recognizer.state {
        case .began:
            // 只记住点中的格子。单击动画在松手后一条路径播完，避免按下/松手两套动画互相冲。
            if let itemId = itemId(at: recognizer.location(in: self)) {
                if let pending = pendingDoubleTap, pending.id != itemId {
                    cancelPendingDoubleTap()
                }
                pressedItemId = itemId
            }
        case .changed:
            let translation = recognizer.translation(in: self)
            guard hypot(translation.x, translation.y) >= 8 else { return }
            if selectionGestureState == nil, let itemId = pressedItemId, let itemView = itemContentViews[itemId] {
                let vertical = params?.isVertical == true
                let startOffset: CGFloat = vertical
                    ? itemView.frame.minY - TabBarView.verticalEndInset
                    : itemView.frame.minX - innerInset
                selectionGestureState = (
                    startOffset,
                    startOffset,
                    vertical ? itemView.bounds.height : itemView.bounds.width,
                    itemId
                )
            }
            guard var state = selectionGestureState else { return }
            state.currentOffset = state.startOffset + (params?.isVertical == true ? translation.y : translation.x)
            if let itemId = itemId(at: recognizer.location(in: self)) {
                state.itemId = itemId
            }
            selectionGestureState = state
            onNeedsUpdate?(.immediate)
        case .ended, .cancelled:
            let targetId = pressedItemId ?? selectionGestureState?.itemId
            let wasDragging = selectionGestureState != nil
            let origin = liquidLensView.presentedLensCenter()
            pressedItemId = nil
            selectionGestureState = nil
            if case .ended = recognizer.state, let targetId {
                guard let item = items.first(where: { $0.id == targetId }) else {
                    if wasDragging {
                        onNeedsUpdate?(.spring(duration: 0.4))
                    }
                    return
                }

                var handledDoubleTap = false
                if let pending = pendingDoubleTap {
                    cancelPendingDoubleTap()
                    if pending.id == targetId {
                        handledDoubleTap = true
                        item.doubleTapAction?()
                    }
                }

                if !handledDoubleTap {
                    if item.doubleTapAction != nil {
                        let token = UUID()
                        let timer = Foundation.Timer(timeInterval: 0.18, repeats: false) { [weak self] _ in
                            MainActor.assumeIsolated {
                                guard let self, self.pendingDoubleTap?.token == token else { return }
                                self.cancelPendingDoubleTap()
                                self.overrideSelectedItemId = nil
                                self.onNeedsUpdate?(.spring(duration: 0.4))
                            }
                        }
                        RunLoop.main.add(timer, forMode: .common)
                        overrideSelectedItemId = targetId
                        item.action(false)
                        pendingDoubleTap = (targetId, token)
                        pendingDoubleTapTimer = timer
                    } else {
                        overrideSelectedItemId = nil
                        item.action(false)
                    }
                }

                if wasDragging {
                    onNeedsUpdate?(.spring(duration: 0.4))
                } else {
                    // 单击一条路径：抬起 + 滑动 + 延时落下。重选也走这里，不单独拦截。
                    DispatchQueue.main.async { [weak self] in
                        guard let self else { return }
                        let slide = ViewTransition.spring(duration: 0.2)
                        self.liquidLensView.beginTapSlide(from: origin)
                        self.onNeedsUpdate?(slide)
                        self.liquidLensView.endTapSlide(after: 0.2, transition: slide)
                    }
                }
            } else if wasDragging {
                onNeedsUpdate?(.spring(duration: 0.4))
            }
        default:
            break
        }
    }

    private func itemId(at point: CGPoint) -> AnyHashable? {
        var closest: (AnyHashable, CGFloat)?
        let isVertical = params?.isVertical == true
        for (id, view) in itemContentViews {
            if view.frame.contains(point) { return id }
            let dist = isVertical ? abs(point.y - view.center.y) : abs(point.x - view.center.x)
            if closest == nil || dist < closest!.1 {
                closest = (id, dist)
            }
        }
        return closest?.0
    }
}
