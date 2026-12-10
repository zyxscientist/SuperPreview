//
//  TabBarView.swift
//  TabBar
//
//  Created by Sun on 2026/4/20.
//

import UIKit

// MARK: - TabBarViewDelegate

/// TabBar 视图的代理协议。
///
/// 提供 tab 选中、重选、双击、长按等交互事件的回调。
/// `TabBarController` 实现此协议来驱动子控制器切换。
@MainActor
public protocol TabBarViewDelegate: AnyObject {
    /// 询问是否允许选中指定 tab。
    func tabBarView(_ tabBarView: TabBarView, shouldSelect item: GlassTabBarItem, at index: Int) -> Bool
    /// 选中了一个新的 tab。
    func tabBarView(_ tabBarView: TabBarView, didSelect item: GlassTabBarItem, at index: Int)
    /// 重选了当前已选中的 tab。
    func tabBarView(_ tabBarView: TabBarView, didReselect item: GlassTabBarItem, at index: Int)
    /// 双击了某个 tab。
    func tabBarView(_ tabBarView: TabBarView, didDoubleTap item: GlassTabBarItem, at index: Int)
    /// 长按了某个 tab。iPhone Duo 纵向布局下长按用于展开显示标题，不回调此方法。
    func tabBarView(_ tabBarView: TabBarView, didLongPress item: GlassTabBarItem, at index: Int)
}

public extension TabBarViewDelegate {
    func tabBarView(_: TabBarView, shouldSelect _: GlassTabBarItem, at _: Int) -> Bool {
        true
    }

    func tabBarView(_: TabBarView, didSelect _: GlassTabBarItem, at _: Int) {}
    func tabBarView(_: TabBarView, didReselect _: GlassTabBarItem, at _: Int) {}
    func tabBarView(_: TabBarView, didDoubleTap _: GlassTabBarItem, at _: Int) {}
    func tabBarView(_: TabBarView, didLongPress _: GlassTabBarItem, at _: Int) {}
}

// MARK: - TabBarView

/// 浮动胶囊式 TabBar 视图。
///
/// 负责 TabBar 的渲染和交互，内部通过 `TabBarContentView` 管理具体的布局和动画。
/// 通常由 `TabBarController` 持有和管理，也可以独立使用。
public final class TabBarView: UIView {
    /// 默认单个 tab 项高度。
    static let defaultItemHeight: CGFloat = 56.0
    /// 选中玻璃到胶囊边缘的空隙。静止时玻璃按这个值向内收。
    static let defaultInnerInset: CGFloat = 2.0
    /// 纵向栏第一格上方、最后一格下方的间距。
    static let verticalEndInset: CGFloat = 6.0
    /// 纵向栏图标相对胶囊左右的间距。
    static let verticalSideInset: CGFloat = 2.0
    /// iPhone Duo 纵向控制轨道宽度，与系统纵向栏按钮（48pt，Device Hub 实测）一致。
    static let verticalBarExtent: CGFloat = 48.0
    /// 纵向布局单个 tab 项的高度，与轨道宽度一致，使选中指示接近正方形。
    static let verticalItemHeight: CGFloat = verticalBarExtent
    /// 长按展开后的栏宽。比轨道宽 16pt，不随文案长短变化。
    static let expandedVerticalExtent: CGFloat = verticalBarExtent + 16.0

    /// 是否按 iPhone Duo 纵向控制轨道布局。
    ///
    /// 由 `TabBarController` 根据系统纵向栏 layout guide 统一设置，避免 trait 与实际 frame 不一致。
    var isVertical = false {
        didSet {
            guard oldValue != isVertical else { return }
            isExpanded = false
            invalidateIntrinsicContentSize()
            setNeedsLayout()
        }
    }

    /// 纵向布局长按展开中：以轨道为中心整体放大并显示标题，松手后收起。
    private(set) var isExpanded = false

    /// 展开状态变化时调用，由 `TabBarController` 重新计算 frame。
    var onExpandedChange: (() -> Void)?

    /// 纵向布局时完整展示所有 item 所需的高度；展开时 item 恢复横向高度以容纳标题。
    var verticalContentHeight: CGFloat {
        CGFloat(items.count) * (isExpanded ? style.itemHeight : Self.verticalItemHeight) + Self.verticalEndInset * 2.0
    }

    /// 纵向展开后的栏宽，固定为 `expandedVerticalExtent`。
    var expandedVerticalWidth: CGFloat {
        Self.expandedVerticalExtent
    }

    /// 代理，接收交互事件。
    public weak var delegate: TabBarViewDelegate?

    /// 当前的 TabBar 项数组。设置后会触发重新布局。
    public var items: [GlassTabBarItem] = [] {
        didSet {
            invalidateIntrinsicContentSize()
            setNeedsLayout()
        }
    }

    /// 当前选中的 tab 索引。
    ///
    /// 设置时会自动 clamp 到有效范围，并在值变化时标记需要动画更新。
    public var selectedIndex: Int = 0 {
        didSet {
            let upperBound = max(0, items.count - 1)
            let clampedIndex = min(max(0, selectedIndex), upperBound)
            if clampedIndex != selectedIndex {
                selectedIndex = clampedIndex
                return
            }
            if oldValue != selectedIndex {
                if !suppressNextSelectionAnimation {
                    needsAnimatedSelectionUpdate = true
                }
                setNeedsLayout()
            }
        }
    }

    /// 主题样式。设置后会触发重新布局以更新颜色。
    public var style: TabBarStyle = .default {
        didSet {
            invalidateIntrinsicContentSize()
            setNeedsLayout()
        }
    }

    /// 是否启用交互。禁用时降低透明度并忽略触摸。
    public var isTabBarEnabled: Bool = true {
        didSet {
            isUserInteractionEnabled = isTabBarEnabled
            alpha = isTabBarEnabled ? 1.0 : 0.7
        }
    }

    /// 内容高度（胶囊高度）。
    ///
    /// 优先使用实际测量值，未测量时返回估算值（itemHeight + innerInset * 2）。
    public var contentHeight: CGFloat {
        if tabBarContentSize.height > 0.0 {
            return tabBarContentSize.height
        }
        return estimatedContentHeight
    }

    override public var intrinsicContentSize: CGSize {
        isVertical
            ? CGSize(width: Self.verticalBarExtent, height: verticalContentHeight)
            : CGSize(width: UIView.noIntrinsicMetric, height: contentHeight)
    }

    /// 核心内容视图，负责所有 tab 项的布局、渲染和手势处理。
    private let tabBarContentView = TabBarContentView()
    private let scrollView = UIScrollView()
    /// 上一次 `TabBarContentView.update()` 返回的实际尺寸。
    private var tabBarContentSize: CGSize = .zero
    /// 已经通知过父视图的固有尺寸。拖动时尺寸没变就不要再失效，否则父布局会把栏体来回摆。
    private var reportedIntrinsicSize: CGSize = .zero
    /// 是否需要在下次 layout 时使用动画更新选中状态。
    private var needsAnimatedSelectionUpdate = false
    /// 展开 / 收起的缩放回弹还在播。这段时间外框 frame 不能重写，否则弹簧会被清掉。
    private(set) var isPlayingSizeSpring = false
    /// 回弹开始时的模型 frame。锚点改在底边，结束后靠它还原。
    private var sizeSpringModelFrame: CGRect?
    private var sizeSpringID = 0
    /// 抑制本次 `selectedIndex` 赋值触发默认动画（用于 `setSelectedIndex(_:animated: false)`）。
    private var suppressNextSelectionAnimation = false

    public init(style: TabBarStyle = .default) {
        self.style = style
        super.init(frame: .zero)
        backgroundColor = .clear

        scrollView.showsVerticalScrollIndicator = false
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.clipsToBounds = false
        addSubview(scrollView)
        scrollView.addSubview(tabBarContentView)
        tabBarContentView.deferSelection(to: scrollView.panGestureRecognizer)
        // TabBarContentView 在手势交互时会主动请求更新（如拖拽切换 tab）
        tabBarContentView.onNeedsUpdate = { [weak self] transition in
            self?.performUpdate(transition: transition)
        }
        tabBarContentView.onExpandedChange = { [weak self] expanded in
            self?.setExpanded(expanded)
        }

        if #available(iOS 17.0, *) {
            registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: TabBarView, _: UITraitCollection) in
                if view.style.appearance == .automatic {
                    view.setNeedsLayout()
                }
            }
        }
    }

    override public func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if #unavailable(iOS 17.0),
           style.appearance == .automatic,
           previousTraitCollection?.userInterfaceStyle != traitCollection.userInterfaceStyle
        {
            setNeedsLayout()
        }
    }

    @available(*, unavailable)
    public required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - 公共方法

    /// 设置 TabBar 项和初始选中索引。
    public func setItems(_ items: [GlassTabBarItem], selectedIndex: Int = 0) {
        self.items = items
        self.selectedIndex = selectedIndex
        invalidateIntrinsicContentSize()
        setNeedsLayout()
    }

    /// 设置选中索引，可控制是否使用动画。
    public func setSelectedIndex(_ index: Int, animated: Bool) {
        suppressNextSelectionAnimation = !animated
        needsAnimatedSelectionUpdate = animated
        selectedIndex = index
        suppressNextSelectionAnimation = false
    }

    private func setExpanded(_ expanded: Bool) {
        guard isVertical || !expanded, isExpanded != expanded else { return }
        // 先记下当前看起来的大小。内容直接铺到新尺寸，整条栏再用缩放从旧尺寸弹过去。
        let fromSize = currentVisualSize()
        clearSizeSpringGeometry()
        isExpanded = expanded
        needsAnimatedSelectionUpdate = false
        setNeedsLayout()
        onExpandedChange?()
        layoutIfNeeded()
        playSizeSpring(from: fromSize, to: bounds.size)
    }

    // MARK: - 布局

    override public func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0.0 else { return }

        let transition: ViewTransition = needsAnimatedSelectionUpdate ? .spring(duration: 0.4) : .immediate
        performUpdate(transition: transition)
        needsAnimatedSelectionUpdate = false
    }

    /// 当前屏幕上的栏体大小。缩放回弹进行时读呈现层，否则就是 bounds。
    private func currentVisualSize() -> CGSize {
        let scaleX = (layer.presentation()?.value(forKeyPath: "transform.scale.x") as? CGFloat) ?? 1
        let scaleY = (layer.presentation()?.value(forKeyPath: "transform.scale.y") as? CGFloat) ?? 1
        return CGSize(width: bounds.width * scaleX, height: bounds.height * scaleY)
    }

    /// 去掉缩放，锚点放回中心，frame 回到模型尺寸。
    private func clearSizeSpringGeometry() {
        sizeSpringID += 1
        isPlayingSizeSpring = false
        let model = sizeSpringModelFrame
        sizeSpringModelFrame = nil
        layer.removeAnimation(forKey: "tabBarExpandScaleX")
        layer.removeAnimation(forKey: "tabBarExpandScaleY")
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        transform = .identity
        layer.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        if let model {
            bounds.size = model.size
            center = CGPoint(x: model.midX, y: model.midY)
        }
        CATransaction.commit()
        // 回弹期间跳过了外框布局。结束后再排一次，避免栏停在展开开始时的位置。
        superview?.setNeedsLayout()
    }

    /// 整条标签栏从旧尺寸缩放到新尺寸，并冲过终点再收回来。底边锚定，避免栏体上下漂。
    private func playSizeSpring(from old: CGSize, to new: CGSize) {
        guard old.width > 1, old.height > 1, new.width > 1, new.height > 1 else { return }
        let sx = min(max(old.width / new.width, 0.65), 1.45)
        let sy = min(max(old.height / new.height, 0.65), 1.45)
        guard abs(sx - 1) > 0.02 || abs(sy - 1) > 0.02 else { return }

        sizeSpringID += 1
        let springID = sizeSpringID
        let modelFrame = frame
        sizeSpringModelFrame = modelFrame
        isPlayingSizeSpring = true

        // 模型停在终点。弹簧只改呈现层，后面不能再写 transform，否则动画会被摘掉。
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.anchorPoint = CGPoint(x: 0.5, y: 1)
        layer.position = CGPoint(x: modelFrame.midX, y: modelFrame.maxY)
        layer.transform = CATransform3DIdentity
        CATransaction.commit()

        let scaleX = makeSizeSpring(keyPath: "transform.scale.x", from: sx)
        let scaleY = makeSizeSpring(keyPath: "transform.scale.y", from: sy)
        scaleY.completion = { [weak self] _ in
            guard let self, self.sizeSpringID == springID else { return }
            self.clearSizeSpringGeometry()
        }
        layer.add(scaleX, forKey: "tabBarExpandScaleX")
        layer.add(scaleY, forKey: "tabBarExpandScaleY")
    }

    private func makeSizeSpring(keyPath: String, from: CGFloat) -> CASpringAnimation {
        let animation = CASpringAnimation(keyPath: keyPath)
        animation.mass = 1
        animation.stiffness = 180
        animation.damping = 12
        animation.initialVelocity = 0
        animation.fromValue = from
        animation.toValue = 1
        let probe = CASpringAnimation(keyPath: keyPath)
        probe.mass = 1
        probe.stiffness = 180
        probe.damping = 12
        probe.fromValue = 0
        probe.toValue = 1
        animation.duration = probe.settlingDuration
        animation.timingFunction = CAMediaTimingFunction(name: .linear)
        return animation
    }

    override public func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        invalidateIntrinsicContentSize()
        setNeedsLayout()
    }

    /// 执行完整的内容更新：构建 items → 调用 TabBarContentView.update() → 更新 frame。
    ///
    /// `outerInsets` 传入 TabBarView 在父视图中的 x 偏移，
    /// 用于 LiquidLensView 的 restingBackgroundView 溢出计算，
    /// 防止 spring 回弹时露出底层背景。
    private func performUpdate(transition: ViewTransition) {
        guard bounds.width > 0.0 else { return }

        // 将 GlassTabBarItem 数据模型转换为 TabBarContentView 的内部 Item（附带交互闭包）
        // 竖栏不用双击菜单；挂上闭包会走 0.18s 双击等待，干扰单击液态。
        let contentItems: [TabBarContentView.Item] = items.enumerated().map { index, item in
            TabBarContentView.Item(
                tabBarItem: item,
                action: { [weak self] _ in
                    self?.handleSelection(at: index)
                },
                doubleTapAction: isVertical ? nil : { [weak self] in
                    guard let self, self.items.indices.contains(index) else { return }
                    self.delegate?.tabBarView(self, didDoubleTap: self.items[index], at: index)
                },
                contextAction: { [weak self] _, _ in
                    guard let self, self.items.indices.contains(index) else { return }
                    self.delegate?.tabBarView(self, didLongPress: self.items[index], at: index)
                }
            )
        }

        let params = TabBarContentView.Params(
            theme: style,
            selectedIndex: items.indices.contains(selectedIndex) ? selectedIndex : nil,
            isVertical: isVertical,
            isExpanded: isExpanded
        )

        tabBarContentSize = tabBarContentView.update(
            items: contentItems,
            params: params,
            availableSize: CGSize(width: bounds.width, height: 100.0),
            transition: transition
        )

        if tabBarContentSize.height > 0.0, tabBarContentSize != reportedIntrinsicSize {
            reportedIntrinsicSize = tabBarContentSize
            invalidateIntrinsicContentSize()
        }

        // 纵向展开 / 收起时内部容器随外框同步动画；横向保持直接设置。
        let frameTransition: ViewTransition = isVertical ? transition : .immediate
        frameTransition.setFrame(view: scrollView, frame: bounds)
        let tracking = tabBarContentView.isTrackingSelection
        scrollView.isScrollEnabled = isVertical && !isExpanded && !tracking && tabBarContentSize.height > bounds.height
        scrollView.clipsToBounds = isVertical && !isExpanded && tabBarContentSize.height > bounds.height
        scrollView.contentSize = tabBarContentSize
        // 拖动中不能把偏移拉回 0，否则栏体内容会和透镜对着跳。
        if !scrollView.isScrollEnabled, !isExpanded, !tracking, scrollView.contentOffset != .zero {
            scrollView.contentOffset = .zero
        }
        frameTransition.setFrame(view: tabBarContentView, frame: CGRect(
            x: floor((bounds.width - tabBarContentSize.width) * 0.5),
            y: isVertical ? 0 : max(0.0, bounds.height - tabBarContentSize.height),
            width: tabBarContentSize.width,
            height: tabBarContentSize.height
        ))
    }

    // MARK: - 交互处理

    /// 处理 tab 选中逻辑：shouldSelect 检查 → 重选 / 新选分发。
    private func handleSelection(at index: Int) {
        guard items.indices.contains(index) else { return }

        let item = items[index]
        let shouldSelect = delegate?.tabBarView(self, shouldSelect: item, at: index) ?? true
        guard shouldSelect else { return }

        if selectedIndex == index {
            delegate?.tabBarView(self, didReselect: item, at: index)
            return
        }

        // 选中态由控制器回写。这里先改，切页的 withoutAnimation 会把液态玻璃做没。
        delegate?.tabBarView(self, didSelect: item, at: index)
    }

    /// 估算内容高度，在首次 update 之前使用。
    private var estimatedContentHeight: CGFloat {
        style.itemHeight + style.innerInset * 2.0
    }
}
