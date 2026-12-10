//
//  TabBarItemContentView.swift
//  TabBar
//
//  Created by Sun on 2026/12/4.
//

import UIKit

/// 单个 tab 项的内容视图，负责图标（`UIImage` 或可插拔 `TabBarIconView`）、标题和角标的渲染。
///
/// 每个 tab 同时存在两个实例：一个用于未选中态（放在 `LiquidLensView.contentView` 中），
/// 一个用于选中态（放在 `LiquidLensView.selectedContentView` 中）。
/// 两者通过遮罩机制自动切换显示区域。
@MainActor
final class TabBarItemContentView: UIView {
    var onAccessibilityActivate: (() -> Void)?

    override func accessibilityActivate() -> Bool {
        guard let onAccessibilityActivate else { return false }
        onAccessibilityActivate()
        return true
    }

    /// 上下文菜单的容器视图，长按时提取此视图用于预览。
    let contextContainerView = ContextExtractedContentContainingView()

    private var imageIconView: UIImageView?
    private var customIconView: (any TabBarIconView)?
    private var currentCustomIconId: String?
    private let titleLabel = UILabel()
    private var badgeView: TextBadgeView?

    override init(frame: CGRect) {
        super.init(frame: frame)
        addSubview(contextContainerView)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// 测量 item 的自然宽度（不受容器约束）。
    ///
    /// 无标题时返回固定 48pt，有标题时根据标题字体宽度 + 左右 padding（10pt × 2）计算。
    static func measureWidth(item: GlassTabBarItem, style: TabBarStyle = .default) -> CGFloat {
        let title = item.title
        guard !title.isEmpty else { return 48.0 }
        let attrs: [NSAttributedString.Key: Any] = [.font: style.titleFont]
        let titleSize = (title as NSString).boundingRect(
            with: CGSize(width: 200.0, height: 100.0),
            options: .usesLineFragmentOrigin,
            attributes: attrs,
            context: nil
        ).size
        return ceil(titleSize.width) + 10.0 * 2.0
    }

    /// 更新 item 内容（图标、标题、角标）。
    func update(
        item: GlassTabBarItem,
        theme: TabBarStyle,
        isSelected: Bool,
        availableSize: CGSize,
        transition: ViewTransition
    ) {
        let hasTitle = !item.title.isEmpty

        let iconFrame: CGRect
        if let customIcon = item.customIcon {
            iconFrame = updateCustomIcon(
                customIcon,
                theme: theme,
                isSelected: isSelected,
                hasTitle: hasTitle,
                availableSize: availableSize,
                transition: transition
            )
        } else {
            iconFrame = updateImageIcon(
                item: item,
                theme: theme,
                isSelected: isSelected,
                hasTitle: hasTitle,
                availableSize: availableSize,
                transition: transition
            )
        }

        updateTitle(
            item: item,
            theme: theme,
            isSelected: isSelected,
            hasTitle: hasTitle,
            availableSize: availableSize,
            iconFrame: iconFrame,
            transition: transition
        )
        updateBadge(item: item, theme: theme, availableSize: availableSize, transition: transition)

        contextContainerView.frame = CGRect(origin: .zero, size: availableSize)
        contextContainerView.contentView.frame = CGRect(origin: .zero, size: availableSize)
    }

    /// 播放选中动画（交由自定义图标视图处理）。
    func playSelectionAnimation() {
        customIconView?.playSelectionAnimation()
    }

    // MARK: - 图标

    @discardableResult
    private func updateCustomIcon(
        _ customIcon: TabBarCustomIcon,
        theme: TabBarStyle,
        isSelected: Bool,
        hasTitle: Bool,
        availableSize: CGSize,
        transition: ViewTransition
    ) -> CGRect {
        imageIconView?.removeFromSuperview()
        imageIconView = nil

        let iconView: any TabBarIconView
        if let existing = customIconView, currentCustomIconId == customIcon.id {
            iconView = existing
        } else {
            customIconView?.removeFromSuperview()
            let created = customIcon.makeView()
            created.isUserInteractionEnabled = false
            customIconView = created
            currentCustomIconId = customIcon.id
            if let badgeView {
                contextContainerView.contentView.insertSubview(created, belowSubview: badgeView)
            } else {
                contextContainerView.contentView.addSubview(created)
            }
            iconView = created
        }

        let iconSize = customIcon.size
        iconView.update(isSelected: isSelected, style: theme, size: iconSize)

        let iconY = hasTitle ? -4.0 : floor((availableSize.height - iconSize.height) * 0.5)
        let iconFrame = CGRect(
            origin: CGPoint(x: floor((availableSize.width - iconSize.width) * 0.5), y: iconY),
            size: iconSize
        ).offsetBy(dx: customIcon.offset.x, dy: customIcon.offset.y)
        transition.setFrame(view: iconView, frame: iconFrame)
        return iconFrame
    }

    @discardableResult
    private func updateImageIcon(
        item: GlassTabBarItem,
        theme: TabBarStyle,
        isSelected: Bool,
        hasTitle: Bool,
        availableSize: CGSize,
        transition: ViewTransition
    ) -> CGRect {
        customIconView?.removeFromSuperview()
        customIconView = nil
        currentCustomIconId = nil

        let iconView: UIImageView
        if let existing = imageIconView {
            iconView = existing
        } else {
            let created = UIImageView()
            created.contentMode = .center
            imageIconView = created
            if let badgeView {
                contextContainerView.contentView.insertSubview(created, belowSubview: badgeView)
            } else {
                contextContainerView.contentView.addSubview(created)
            }
            iconView = created
        }

        let rawImage = isSelected ? (item.selectedImage ?? item.image) : item.image
        let renderedImage: UIImage? = if let rawImage {
            rawImage.renderingMode == .automatic
                ? rawImage.withRenderingMode(.alwaysTemplate)
                : rawImage
        } else {
            nil
        }

        iconView.image = renderedImage
        iconView.tintColor = isSelected ? theme.selectedIconColor : theme.iconColor

        let imgSize = renderedImage?.size ?? .zero
        let iconY = hasTitle
            ? centeredIconY(iconHeight: imgSize.height, title: item.title, font: theme.titleFont, availableSize: availableSize)
            : floor((availableSize.height - imgSize.height) * 0.5)
        let iconFrame = CGRect(
            origin: CGPoint(x: floor((availableSize.width - imgSize.width) * 0.5), y: iconY),
            size: imgSize
        )
        transition.setFrame(view: iconView, frame: iconFrame)
        return iconFrame
    }

    // MARK: - 标题

    /// 有标题时，文案顶边距图标底边的距离。
    private static let titleGap: CGFloat = 2

    /// 图标和文案作为一组，在格子里垂直居中，这样会落在椭圆透镜中间。
    private func centeredIconY(iconHeight: CGFloat, title: String, font: UIFont, availableSize: CGSize) -> CGFloat {
        let titleHeight = ceil((title as NSString).boundingRect(
            with: CGSize(width: availableSize.width, height: 100.0),
            options: .usesLineFragmentOrigin,
            attributes: [.font: font],
            context: nil
        ).height)
        let groupHeight = iconHeight + Self.titleGap + titleHeight
        return max(0.0, floor((availableSize.height - groupHeight) * 0.5))
    }

    private func updateTitle(
        item: GlassTabBarItem,
        theme: TabBarStyle,
        isSelected: Bool,
        hasTitle: Bool,
        availableSize: CGSize,
        iconFrame: CGRect,
        transition: ViewTransition
    ) {
        if hasTitle {
            let titleColor = isSelected ? theme.selectedTextColor : theme.textColor
            titleLabel.attributedText = NSAttributedString(string: item.title, attributes: [
                .font: theme.titleFont,
                .foregroundColor: titleColor,
            ])
            let titleSize = titleLabel.sizeThatFits(CGSize(width: availableSize.width, height: 100.0))
            let titleFrame = CGRect(
                origin: CGPoint(
                    x: floor((availableSize.width - titleSize.width) * 0.5),
                    y: iconFrame.maxY + Self.titleGap
                ),
                size: titleSize
            )
            if titleLabel.superview == nil {
                contextContainerView.contentView.addSubview(titleLabel)
            }
            titleLabel.frame = titleFrame
            titleLabel.isHidden = false
            transition.animateView {
                self.titleLabel.alpha = 1.0
            }
        } else if !titleLabel.isHidden {
            transition.animateView({
                self.titleLabel.alpha = 0.0
            }, completion: { [weak self] _ in
                guard let self, self.titleLabel.alpha == 0.0 else { return }
                self.titleLabel.isHidden = true
            })
        }
    }

    // MARK: - 角标

    private func updateBadge(
        item: GlassTabBarItem,
        theme: TabBarStyle,
        availableSize: CGSize,
        transition: ViewTransition
    ) {
        if let badgeText = item.badgeValue, !badgeText.isEmpty {
            let badge: TextBadgeView
            if let existing = badgeView {
                badge = existing
            } else {
                let created = TextBadgeView()
                badgeView = created
                contextContainerView.contentView.addSubview(created)
                badge = created
            }
            let badgeSize = badge.update(
                text: badgeText,
                font: theme.badgeFont,
                background: theme.badgeBackgroundColor,
                foreground: theme.badgeTextColor,
                insets: UIEdgeInsets(top: 1.0, left: 5.0, bottom: 1.0, right: 5.0),
                availableSize: CGSize(width: 100.0, height: 100.0),
                transition: transition
            )
            let contentHalfWidth: CGFloat = 25.0
            let isRTL = effectiveUserInterfaceLayoutDirection == .rightToLeft
            let badgeX = isRTL
                ? floor(availableSize.width * 0.5) - contentHalfWidth + 1.0
                : floor(availableSize.width * 0.5) + contentHalfWidth - badgeSize.width - 1.0
            let badgeFrame = CGRect(origin: CGPoint(x: badgeX, y: 5.0), size: badgeSize)
            transition.setFrame(view: badge, frame: badgeFrame)
        } else if let existing = badgeView {
            badgeView = nil
            existing.removeFromSuperview()
        }
    }
}
