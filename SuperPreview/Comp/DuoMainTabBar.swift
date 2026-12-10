//
//  DuoMainTabBar.swift
//  SuperPreview
//
//  组件名称：Duo 侧边 Pane controls
//  简介：承载调试按钮与六个一级入口的纵向导航栏。
//        导航栏本体复用前端团队的 `TabBarView`，见 `DuoVerticalTabBarHost.swift`。
//  用于：iPhone Duo 侧边 Pane controls 区域。
//

import SwiftUI

/// The vertical strip iOS reserves on the trailing edge of a Duo screen.
///
/// The system renders its own status bar at the top of this strip. This view
/// fills the rest with the debug button and the six-item tab bar. The bar is
/// the frontend team's `TabBarView`, so its Liquid Glass capsule, selection
/// lens and long-press expansion match the shipping app.
struct DuoPaneControls: View {
    @Binding var selectedTab: AppTab
    let debugAction: () -> Void
    @Environment(\.demoLanguage) private var language

    init(
        selectedTab: Binding<AppTab>,
        debugAction: @escaping () -> Void = {}
    ) {
        self._selectedTab = selectedTab
        self.debugAction = debugAction
    }

    var body: some View {
        DuoVerticalTabBarHost(
            selectedTab: $selectedTab,
            debugTitle: language.text(.debug),
            debugAction: debugAction
        )
        .frame(
            minWidth: DuoPosture.paneControlsWidth,
            maxWidth: DuoPosture.paneControlsWidth,
            minHeight: 0,
            maxHeight: .infinity,
            alignment: .bottom
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("duo.paneControls")
    }
}

struct DuoMainTabBar_Previews: PreviewProvider {
    struct Preview: View {
        @State private var selectedTab: AppTab = .tab2

        var body: some View {
            HStack {
                Spacer()
                DuoPaneControls(selectedTab: $selectedTab)
                    .padding(.trailing, 24)
            }
            .frame(width: 466, height: 678)
            .background(Color("color-base1"))
        }
    }

    static var previews: some View {
        Preview()
            .environment(\.demoLanguage, .simplifiedChinese)
            .previewDisplayName("Duo Pane Controls · 折叠")
    }
}
