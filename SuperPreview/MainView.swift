//
//  MainView.swift
//  SuperPreview
//
//  Created by PeterZ on 2020/9/28.
//  Copyright © 2020 PeterZ. All rights reserved.
//

import SwiftUI

struct MainView: View {
    
    @State var selectedTab: AppTab = .tab1
    @State var marketOpen = true
    @StateObject private var demoLanguageStore = DemoLanguageStore()
    @StateObject private var demoAppearanceStore = DemoAppearanceStore()
    @AppStorage(MarketColor.storageKey) private var marketColorReversed = false
    @State private var isShowingWatchlistDebugPanel = false
    @State private var isShowingTradeDebugPanel = false
    @State private var isShowingMarketDebugPanel = false
    @State private var isShowingNewsDebugPanel = false
    @State private var isShowingDuoTradeDebugPanel = false
    @State private var isToastDemoEnabled = false
    @State private var duoPosture: DuoPosture?
    @State private var duoOrder: DuoOrderEntry?
    @StateObject private var duoLedger = DuoStockLedger()
    private let isPreview = PreviewRuntime.isRunning || PreviewRuntime.isUITesting
    private let toastPresenter: ToastPresenter?

    init(toastPresenter: ToastPresenter? = nil) {
        self.toastPresenter = toastPresenter
        #if DEBUG
        if let initialTab = PreviewRuntime.duoInitialTab {
            _selectedTab = State(initialValue: initialTab)
        }
        #endif
    }
    
    @ViewBuilder
    var body: some View {
        #if DEBUG
        if PreviewRuntime.isDuoProbe {
            DuoGeometryProbeView()
        } else if PreviewRuntime.isBackSwipeHarnessTesting {
            NavigationBackSwipeHarnessView()
        } else {
            mainContent
        }
        #else
        mainContent
        #endif
    }

    private var mainContent: some View {
        ZStack {
            DuoPostureReader(posture: $duoPosture)

            if let duoPosture {
                duoContent(posture: duoPosture)
            } else {
                NavigationView {
                    if #available(iOS 14.0, *) {
                ZStack {
                    tabLayer(.tab1) {
                        WatchlistRedesignDemoView(
                            showsMainTabBar: false,
                            showsNavigationBarTitle: false,
                            debugPresentation: $isShowingWatchlistDebugPanel
                        )
                    }
                    tabLayer(.tab2) {
                        TradeAggregationDemoView(
                            showsMainTabBar: false,
                            showsNavigationBarTitle: false,
                            debugPresentation: $isShowingTradeDebugPanel
                        )
                    }
                    tabLayer(.tab3) {
                        MarketView(
                            debugPresentation: $isShowingMarketDebugPanel,
                            isActive: selectedTab == .tab3
                        )
                    }
                    tabLayer(.tab4) {
                        WealthView()
                    }
                    tabLayer(.tab5) {
                        NewsDemoView()
                    }
                    tabLayer(.tab6) {
                        CompareView()
                    }
                }
                .mainTabBar(selectedTab: $selectedTab)
                .background(NavigationBackSwipeInstaller(defaultPolicy: .edge))
                // iOS 26 的系统 UITabBar 会自动使用 Liquid Glass。
                // 旧系统继续保留原有的 TabBar 背景兼容设置。
                .onAppear {
                    guard !isPreview else { return }
                    if #available(iOS 26.0, *) {
                        // Do not override the system-provided Liquid Glass appearance.
                    } else if #available(iOS 15.0, *) {
                        let appearance = UITabBarAppearance()
                        UITabBar.appearance().scrollEdgeAppearance = appearance
                    }
                }
                
                .navigationBarColor(backgroundColor: UIColor(SwiftUI.Color("color-base1")), titleColor: UIColor(SwiftUI.Color("color-text1")))
                .navigationBarTitle(
                    navigationBarTitle(
                        selectedTab: self.selectedTab,
                        language: demoLanguageStore.language
                    ),
                    displayMode: .inline
                )
                .modifier(
                    MainViewToolbarModifier(
                        selectedTab: selectedTab,
                        language: demoLanguageStore.language,
                        watchlistDebugPresentation: $isShowingWatchlistDebugPanel,
                        tradeDebugPresentation: $isShowingTradeDebugPanel,
                        marketDebugPresentation: $isShowingMarketDebugPanel,
                        newsDebugPresentation: $isShowingNewsDebugPanel
                    )
                )
            } else {
                // Fallback on earlier versions
            }
        }
                .navigationViewStyle(StackNavigationViewStyle())
            }
        }
        // Inject above the content so every NavigationLink destination gets
        // the same language store as the source page.
        .environmentObject(demoLanguageStore)
        .environmentObject(demoAppearanceStore)
        .environment(\.demoLanguage, demoLanguageStore.language)
        .environment(\.marketColorReversed, marketColorReversed)
        .overlay {
            if !isPreview {
                LaunchScreen()
            }
        }
        .sheet(isPresented: $isShowingNewsDebugPanel) {
            NewsDebugPanel(language: demoLanguageBinding)
                .environment(\.demoLanguage, demoLanguageStore.language)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $isShowingDuoTradeDebugPanel) {
            DuoTradeDebugPanelHost()
                .environmentObject(demoLanguageStore)
                .environmentObject(demoAppearanceStore)
                .environment(\.demoLanguage, demoLanguageStore.language)
                .presentationDragIndicator(.visible)
        }
        .environment(\.toastDemoIsEnabled, toastPresenter == nil ? nil : $isToastDemoEnabled)
        .environment(\.toastPresenter, toastPresenter)
        .onChange(of: toastDemoMessage) { _, message in
            toastPresenter?.setDemoMessage(message)
        }
    }

    private func duoContent(posture: DuoPosture) -> some View {
        NavigationStack {
            duoTabs(posture: posture)
                .toolbar(.hidden, for: .navigationBar)
                .background(NavigationBackSwipeInstaller(defaultPolicy: .edge))
                .navigationDestination(item: $duoOrder) { entry in
                    DuoStockOrderView(entry: entry, ledger: duoLedger)
                        .toolbar(.hidden, for: .navigationBar)
                }
        }
        .environment(\.duoPosture, posture)
        #if DEBUG
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("-DuoStockOrder") {
                duoOrder = .trade(nil)
            }
        }
        #endif
    }

    private func duoTabs(posture: DuoPosture) -> some View {
        ZStack {
            tabLayer(.tab1) {
                WatchlistRedesignDemoView(
                    showsMainTabBar: false,
                    showsNavigationBarTitle: false,
                    debugPresentation: $isShowingWatchlistDebugPanel
                )
            }
            tabLayer(.tab2) {
                TradeAggregationDuoView(
                    posture: posture,
                    onTrade: { duoOrder = .trade(nil) },
                    onTodayOrders: { duoOrder = .orders },
                    onStockOrder: { duoOrder = .trade(.init(holding: $0)) }
                )
            }
            tabLayer(.tab3) {
                MarketView(
                    debugPresentation: $isShowingMarketDebugPanel,
                    isActive: selectedTab == .tab3
                )
            }
            tabLayer(.tab4) {
                WealthView()
            }
            tabLayer(.tab5) {
                NewsDemoView()
            }
            tabLayer(.tab6) {
                CompareView()
            }
        }
        // The pane controls belong to the window, not to any single tab, so
        // they sit above every tab layer. They also extend into the trailing
        // safe area, which is the strip the system reserves for them.
        .overlay(alignment: .trailing) {
            DuoPaneControls(
                selectedTab: $selectedTab,
                debugAction: { isShowingDuoTradeDebugPanel = true }
            )
            .ignoresSafeArea(.container, edges: .trailing)
        }
        .background(Color("color-base1").ignoresSafeArea())
    }

    private var toastDemoMessage: String? {
        isToastDemoEnabled ? demoLanguageStore.language.text(.toastOrderSubmitted) : nil
    }

    @ViewBuilder
    private func tabLayer<Content: View>(
        _ tab: AppTab,
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .opacity(selectedTab == tab ? 1 : 0)
            .allowsHitTesting(selectedTab == tab)
            .accessibilityHidden(selectedTab != tab)
            .zIndex(selectedTab == tab ? 1 : 0)
    }

    func navigationBarTitle(selectedTab: AppTab, language: DemoLanguage) -> String {
        switch selectedTab {
        case .tab1: return language.text(.watchlist)
        case .tab2: return language.text(.trade)
        case .tab3: return language.text(.markets)
        case .tab4: return language.text(.wealth)
        case .tab5: return language.text(.news)
        case .tab6: return language.text(.me)
        }
    }

    private var demoLanguageBinding: Binding<DemoLanguage> {
        Binding(
            get: { demoLanguageStore.language },
            set: { demoLanguageStore.language = $0 }
        )
    }
}

private struct MainViewToolbarModifier: ViewModifier {
    let selectedTab: AppTab
    let language: DemoLanguage
    @Binding var watchlistDebugPresentation: Bool
    @Binding var tradeDebugPresentation: Bool
    @Binding var marketDebugPresentation: Bool
    @Binding var newsDebugPresentation: Bool

    func body(content: Content) -> some View {
        // Keep the content (including UITabBar and all tab pages) at the same
        // structural identity when only the trailing toolbar item changes.
        content.toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                if selectedTab == .tab1
                    || selectedTab == .tab2
                    || selectedTab == .tab3
                    || selectedTab == .tab5 {
                    debugButton(
                        identifier: debugIdentifier,
                        action: {
                            if selectedTab == .tab1 {
                                watchlistDebugPresentation = true
                            } else if selectedTab == .tab2 {
                                tradeDebugPresentation = true
                            } else if selectedTab == .tab3 {
                                marketDebugPresentation = true
                            } else {
                                newsDebugPresentation = true
                            }
                        }
                    )
                } else {
                    Button(action: {}) {
                        Image("NewsDemoNavSearch36")
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 36, height: 36)
                            .foregroundStyle(Color("color-text1"))
                    }
                }
            }
        }
    }

    private var debugIdentifier: String {
        switch selectedTab {
        case .tab1: return "watchlist.debug.open"
        case .tab2: return "trade.debug.open"
        case .tab3: return "market.debug.open"
        case .tab5: return "news.debug.open"
        default: return "main.debug.open"
        }
    }

    private func debugButton(
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(language.text(.debug))
                .modifier(CustomFontModifier(size: 13, font: .medium, lineHeight: 16))
                .foregroundColor(Color("color-text1"))
        }
        .accessibilityIdentifier(identifier)
    }
}

struct MainViewPreviews: PreviewProvider {
    static var previews: some View {
            MainView()
    }
}

// 实现改变特定角圆角的方法

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape( RoundedCorner(radius: radius, corners: corners) )
    }
}

struct RoundedCorner: Shape {

    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}
