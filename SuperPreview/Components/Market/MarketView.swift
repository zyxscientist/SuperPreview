//
//  MarketView.swift
//  SuperPreview
//
//  组件名称：市场页
//  简介：承载市场 HeaderTab、共享地球仪与指数卡片。
//  用于：主 Tab 的市场入口。
//

import Observation
import SwiftUI
import UIKit

struct MarketView: View {
    private static let marketTabs = ["港股", "美股", "沪深港通", "加密货币", "RWA"]

    private let externalDebugPresentation: Binding<Bool>?
    private let isActive: Bool
    @State private var selectedTab = "港股"
    @State private var connectDirection: MarketConnectDirection = .north
    @State private var isShowingDebugPanel = false
    @State private var isShaderOnly = false
    @State private var isHidingIndices = false
    @State private var marketGlobeOrientation = MarketGlobeOrientation()
    @State private var globeRotation: MarketGlobeRotation?
    @State private var globeExposingPages: Set<String> = ["港股"]
    @State private var globeScrollState = MarketGlobeScrollState()
    @AppStorage(MarketIndexCardSurface.storageKey) private var indexCardSurface: MarketIndexCardSurface = .liquidGlass
    @AppStorage(MarketIndexCardFrostedThickness.storageKey) private var indexCardFrostedThickness: MarketIndexCardFrostedThickness = .regular
    @EnvironmentObject private var demoLanguageStore: DemoLanguageStore
    @EnvironmentObject private var demoAppearanceStore: DemoAppearanceStore

    init(debugPresentation: Binding<Bool>? = nil, isActive: Bool = true) {
        self.externalDebugPresentation = debugPresentation
        self.isActive = isActive
    }

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                WatchlistRedesignTabs(
                    tabs: Self.marketTabs,
                    selectedTab: $selectedTab,
                    fontSize: 14,
                    isReducedLiquidGlassUsageEnabled: demoAppearanceStore.isReducedLiquidGlassUsageEnabled,
                    titleProvider: demoLanguage.marketTabTitle,
                    accessibilityPrefix: "market",
                    showsSortMenu: false,
                    leadingPadding: 16
                )

                marketContent(bottomContentClearance: geometry.safeAreaInsets.bottom + 28)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color("color-base1").ignoresSafeArea())
            .ignoresSafeArea(.container, edges: .bottom)
        }
        .accessibilityIdentifier("market.root")
        .sheet(
            isPresented: $isShowingDebugPanel,
            onDismiss: {
                externalDebugPresentation?.wrappedValue = false
            }
        ) {
            MarketDebugPanel(
                language: demoLanguageBinding,
                isReducedLiquidGlassUsageEnabled: reducedLiquidGlassUsageBinding,
                indexCardSurface: $indexCardSurface,
                indexCardFrostedThickness: $indexCardFrostedThickness,
                isShaderOnly: $isShaderOnly,
                isHidingIndices: $isHidingIndices,
                globeOrientation: { globeRotation?.value(at: Date()) ?? marketGlobeOrientation },
                selectedTab: selectedTab
            )
            .environment(\.demoLanguage, demoLanguage)
            .presentationDragIndicator(.visible)
        }
        .onChange(of: externalDebugPresentation?.wrappedValue ?? false) { _, isPresented in
            guard isPresented != isShowingDebugPanel else { return }
            isShowingDebugPanel = isPresented
        }
        .environment(\.demoLanguage, demoLanguage)
        .onChange(of: selectedTab) { _, tab in
            let current = globeRotation?.value(at: Date()) ?? marketGlobeOrientation
            if tab == "加密货币" {
                marketGlobeOrientation = current
                globeRotation = .spinning(from: current)
                return
            }
            let target: MarketGlobeOrientation
            switch tab {
            case "港股", "沪深港通": target = MarketGlobeOrientation()
            case "美股": target = .unitedStates
            default:
                marketGlobeOrientation = current
                globeRotation = nil
                return
            }
            globeRotation = MarketGlobeRotation(from: current, to: target)
            marketGlobeOrientation = target
        }
    }

    private var demoLanguage: DemoLanguage {
        demoLanguageStore.language
    }

    private var demoLanguageBinding: Binding<DemoLanguage> {
        Binding(
            get: { demoLanguageStore.language },
            set: { demoLanguageStore.language = $0 }
        )
    }

    private var reducedLiquidGlassUsageBinding: Binding<Bool> {
        Binding(
            get: { demoAppearanceStore.isReducedLiquidGlassUsageEnabled },
            set: { demoAppearanceStore.setReducedLiquidGlassUsageEnabled($0) }
        )
    }

    private func marketContent(bottomContentClearance: CGFloat) -> some View {
        GeometryReader { viewport in
            // Keep one shared Metal surface behind the pages. Pull-down only
            // translates it; scrolling and paging never recreate the renderer.
            ZStack(alignment: .top) {
                MarketGlobeView(
                    isActive: isActive && showsGlobe,
                    isCrypto: globeShowsCrypto,
                    showsBottomFade: isShaderOnly,
                    orientation: marketGlobeOrientation,
                    rotation: globeRotation
                )
                .modifier(MarketGlobePullDownOffset(
                    scrollState: globeScrollState,
                    tab: selectedTab,
                    isEnabled: !isShaderOnly && hasGlobe(for: selectedTab)
                ))
                .opacity(showsGlobe ? 1 : 0)
                .animation(nil, value: showsGlobe)
                .accessibilityHidden(!showsGlobe || !isShaderOnly)

                // The pager keeps the viewport's fixed size throughout a
                // horizontal transition. Each category owns its vertical
                // scrolling instead of resizing a shared outer ScrollView.
                TabView(selection: $selectedTab) {
                    ForEach(Self.marketTabs, id: \.self) { tab in
                        MarketScrollingPage(
                            tab: tab,
                            viewportHeight: viewport.size.height,
                            globeViewport: viewport.frame(in: .global),
                            bottomContentClearance: bottomContentClearance,
                            showsGlobe: hasGlobe(for: tab),
                            connectDirection: $connectDirection,
                            onGlobeExposureChange: { isExposed in
                                updateGlobeExposure(for: tab, isExposed: isExposed)
                            },
                            onGlobePullDownChange: { distance in
                                globeScrollState.pullDownOffsets[tab] = distance
                            }
                        ) {
                            marketPage(for: tab)
                        }
                        .tag(tab)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .frame(width: viewport.size.width, height: viewport.size.height)
                .opacity(isShaderOnly ? 0 : 1)
                .allowsHitTesting(!isShaderOnly)
                .accessibilityHidden(isShaderOnly)
                .accessibilityIdentifier("market.pages")
            }
        }
    }

    private func marketPage(for tab: String) -> some View {
        let indices = MarketIndexQuote.previews(for: tab)

        return VStack(spacing: 32) {
            if !indices.isEmpty {
                if isHidingIndices {
                    // Keep the card footprint so the globe's bottom fade stays
                    // unobstructed and the components below keep their position.
                    Color.clear
                        .frame(height: MarketIndexCards.cardHeight)
                        .accessibilityHidden(true)
                } else {
                    MarketIndexCards(
                        indices: indices,
                        reducesGlass: demoAppearanceStore.isReducedLiquidGlassUsageEnabled,
                        surface: indexCardSurface,
                        frostedThickness: indexCardFrostedThickness
                    )
                    .padding(.horizontal, 16)
                }

                if tab == "港股" {
                    MarketBreadthDistributionView()
                    MarketQuickMenu()
                    MarketIPOCenterView()
                    MarketHeatmapView()
                    MarketIndustrySectorsView()
                } else if tab == "美股" {
                    MarketStockScreenerCard(
                        reducesGlass: demoAppearanceStore.isReducedLiquidGlassUsageEnabled
                    )
                    .padding(.horizontal, 16)
                    MarketHeatmapView(headerSpacing: 20)
                    MarketIndustrySectorsView(sectors: MarketIndustrySector.usReference)
                    MarketConceptSectorsView()
                } else if tab == "沪深港通" {
                    MarketHeatmapView(headerSpacing: 20)
                    MarketConnectOverviewView(selected: $connectDirection)
                } else if tab == "加密货币" {
                    MarketCryptoRankingsView()
                } else {
                    MarketBreadthDistributionView()
                }
            }
        }
        .padding(.bottom, tab == "港股" ? 16 : 32)
        .frame(maxWidth: .infinity, alignment: .top)
        .contentShape(Rectangle())
        .accessibilityIdentifier("market.content.\(tab)")
    }

    private var showsGlobe: Bool {
        isShaderOnly ? hasGlobe(for: selectedTab) : !globeExposingPages.isEmpty
    }

    private var globeShowsCrypto: Bool {
        selectedTab == "加密货币"
            || (!hasGlobe(for: selectedTab) && globeExposingPages.contains("加密货币"))
    }

    private func updateGlobeExposure(for tab: String, isExposed: Bool) {
        guard globeExposingPages.contains(tab) != isExposed else { return }
        if isExposed {
            globeExposingPages.insert(tab)
        } else {
            globeExposingPages.remove(tab)
        }
    }

    private func hasGlobe(for tab: String) -> Bool {
        tab == "港股" || tab == "美股" || tab == "沪深港通" || tab == "加密货币"
    }
}

/// Only the globe's translation observes these frequent scroll updates;
/// the market pager and its content do not rebuild for every pull-down frame.
@MainActor
@Observable
private final class MarketGlobeScrollState {
    var pullDownOffsets: [String: CGFloat] = [:]
}

private struct MarketGlobePullDownOffset: ViewModifier {
    let scrollState: MarketGlobeScrollState
    let tab: String
    let isEnabled: Bool

    func body(content: Content) -> some View {
        content.offset(y: isEnabled ? scrollState.pullDownOffsets[tab, default: 0] : 0)
    }
}

/// Vertical scroll state stays local to a category. Pulling down never
/// invalidates the market pager or the shared Metal globe's ownership.
private struct MarketScrollingPage<Content: View>: View {
    let tab: String
    let viewportHeight: CGFloat
    let globeViewport: CGRect
    let bottomContentClearance: CGFloat
    let showsGlobe: Bool
    @Binding var connectDirection: MarketConnectDirection
    let onGlobeExposureChange: (Bool) -> Void
    let onGlobePullDownChange: (CGFloat) -> Void
    let content: Content
    @State private var pullDownDistance: CGFloat = 0
    @State private var isGlobeExposed: Bool?
    @Environment(\.demoLanguage) private var language

    init(
        tab: String,
        viewportHeight: CGFloat,
        globeViewport: CGRect,
        bottomContentClearance: CGFloat,
        showsGlobe: Bool,
        connectDirection: Binding<MarketConnectDirection>,
        onGlobeExposureChange: @escaping (Bool) -> Void,
        onGlobePullDownChange: @escaping (CGFloat) -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.tab = tab
        self.viewportHeight = viewportHeight
        self.globeViewport = globeViewport
        self.bottomContentClearance = bottomContentClearance
        self.showsGlobe = showsGlobe
        self._connectDirection = connectDirection
        self.onGlobeExposureChange = onGlobeExposureChange
        self.onGlobePullDownChange = onGlobePullDownChange
        self.content = content()
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                Color.clear
                    .frame(height: MarketGlobeLayout.contentTopInset)
                    .contentShape(Rectangle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityAddTraits(.isImage)
                    .accessibilityLabel(language.text(.marketGlobeAccessibility))
                    .accessibilityIdentifier("market.globe")
                    .accessibilityHidden(!showsGlobe)

                content
                    .frame(
                        minHeight: max(viewportHeight - MarketGlobeLayout.contentTopInset, 0),
                        alignment: .top
                    )

                if tab == "港股" {
                    LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                        MarketHongKongRankingsView(
                            headerTopInset: 16,
                            minimumRowsHeight: max(viewportHeight - 104 - bottomContentClearance, 0)
                        )
                    }
                    .id("market.hkRankings.top")
                } else if tab == "美股" {
                    LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                        MarketUSRankingsView(
                            headerTopInset: 0,
                            minimumRowsHeight: max(viewportHeight - 52 - bottomContentClearance, 0)
                        )
                    }
                    .id("market.usRankings.top")
                } else if tab == "沪深港通" {
                    LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                        MarketConnectRankingsView(direction: $connectDirection, minimumRowsHeight: max(viewportHeight - 92 - bottomContentClearance, 0))
                    }
                    .id("market.connectRankings.top")
                }

                // Match the watchlist: rows scroll behind the floating tab bar,
                // and the last row can still be brought fully above it.
                Color("color-base1")
                    .frame(height: bottomContentClearance)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: viewportHeight, alignment: .top)
            .background(scrollingBackground)
            .offset(y: pullDownDistance * MarketGlobeLayout.pullDownExpansion)
        }
        // A category without a globe must cover its own part of the shared
        // Metal surface while a neighboring page is still visible mid-swipe.
        .background(showsGlobe ? Color.clear : Color("color-base1"))
        .scrollBounceBehavior(.always, axes: .vertical)
        .onScrollGeometryChange(for: CGFloat.self) { scroll in
            max(-(scroll.contentOffset.y + scroll.contentInsets.top), 0)
        } action: { _, distance in
            pullDownDistance = distance
            // The shared backdrop sits outside the ScrollView, so include
            // its native rubber-band distance as well as our extra offset.
            onGlobePullDownChange(distance * (1 + MarketGlobeLayout.pullDownExpansion))
        }
        .onAppear {
            if let isGlobeExposed {
                onGlobeExposureChange(isGlobeExposed)
            }
        }
        .onDisappear {
            onGlobeExposureChange(false)
            onGlobePullDownChange(0)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("market.scroll.\(tab)")
    }

    private var scrollingBackground: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                if showsGlobe {
                    Color.clear
                        .frame(height: MarketGlobeLayout.contentTopInset)

                    MarketGlobeBottomFade()
                        .onGeometryChange(for: Bool.self) { fade in
                            MarketGlobeLayout.isExposed(
                                fadeFrame: fade.frame(in: .global),
                                viewport: globeViewport
                            )
                        } action: { _, isExposed in
                            isGlobeExposed = isExposed
                            onGlobeExposureChange(isExposed)
                        }
                }

                Color("color-base1")
            }
            // One continuous opaque surface sits outside all row buttons.
            // Extending it below the content also covers bottom overscroll.
            .frame(width: geometry.size.width, height: geometry.size.height + viewportHeight)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct MarketDebugPanel: View {
    @Binding var language: DemoLanguage
    @Binding var isReducedLiquidGlassUsageEnabled: Bool
    @Binding var indexCardSurface: MarketIndexCardSurface
    @Binding var indexCardFrostedThickness: MarketIndexCardFrostedThickness
    @Binding var isShaderOnly: Bool
    @Binding var isHidingIndices: Bool
    let globeOrientation: () -> MarketGlobeOrientation
    let selectedTab: String

    @Environment(\.dismiss) private var dismiss
    @Environment(\.demoLanguage) private var interfaceLanguage
    @Environment(\.colorScheme) private var colorScheme
    @State private var shareFile: MarketGlobeShareFile?
    @State private var isShowingExportError = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Text(interfaceLanguage.text(.debug))
                        .modifier(CustomFontModifier(size: 20, font: .bold, lineHeight: 28))
                        .foregroundColor(Color("color-text1"))

                    Spacer()

                    Button(interfaceLanguage.text(.done)) {
                        dismiss()
                    }
                    .accessibilityIdentifier("market.debug.close")
                }

                DemoLanguagePicker(language: $language)

                DemoToastControls()

                DemoTouchToggle()

                DemoMarketColorPicker()

                DemoLiquidGlassUsageToggle(
                    isReducedLiquidGlassUsageEnabled: $isReducedLiquidGlassUsageEnabled
                )
                .accessibilityIdentifier("market.debug.reduceLiquidGlass")

                indexCardMaterialControls

                Toggle(interfaceLanguage.text(.hideIndices), isOn: $isHidingIndices)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(Color("color-text1"))
                    .accessibilityIdentifier("market.debug.hideIndices")

                Toggle(interfaceLanguage.text(.showShaderOnly), isOn: $isShaderOnly)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(Color("color-text1"))
                    .accessibilityIdentifier("market.debug.showShaderOnly")

                Button(action: exportGlobeParameters) {
                    HStack(spacing: 12) {
                        Image(systemName: "square.and.arrow.up")

                        Text(interfaceLanguage.text(.exportMarketGlobeParameters))
                            .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 24))

                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(.horizontal, 16)
                    .foregroundColor(Color("color-blue1"))
                    .background(Color("color-blue1").opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityIdentifier("market.debug.exportParameters")

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 32)
        }
        .background(Color("color-base1").ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("market.debug.panel")
        .sheet(item: $shareFile) { file in
            MarketActivityView(activityItems: [file.url]) {
                try? FileManager.default.removeItem(at: file.url)
            }
        }
        .alert(isPresented: $isShowingExportError) {
            Alert(
                title: Text(interfaceLanguage.text(.marketGlobeExportFailedTitle)),
                message: Text(interfaceLanguage.text(.marketGlobeExportFailedMessage)),
                dismissButton: .default(Text(interfaceLanguage.text(.done)))
            )
        }
    }

    private var indexCardMaterialControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(interfaceLanguage.text(.marketIndexCardMaterial))
                .modifier(CustomFontModifier(size: 16, font: .medium, lineHeight: 24))
                .foregroundColor(Color("color-text1"))

            Picker(interfaceLanguage.text(.marketIndexCardMaterial), selection: $indexCardSurface) {
                ForEach(MarketIndexCardSurface.allCases) { surface in
                    Text(interfaceLanguage.text(surface.titleKey))
                        .tag(surface)
                        .accessibilityIdentifier("market.debug.indexCardSurface.\(surface.rawValue)")
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("market.debug.indexCardSurface")

            if indexCardSurface == .frostedGlass {
                HStack {
                    Text(interfaceLanguage.text(.marketIndexFrostedThickness))
                        .modifier(CustomFontModifier(size: 16, font: .regular, lineHeight: 24))
                        .foregroundColor(Color("color-text1"))

                    Spacer(minLength: 12)

                    Picker(interfaceLanguage.text(.marketIndexFrostedThickness), selection: $indexCardFrostedThickness) {
                        ForEach(MarketIndexCardFrostedThickness.allCases) { thickness in
                            Text(interfaceLanguage.text(thickness.titleKey))
                                .tag(thickness)
                                .accessibilityIdentifier("market.debug.indexCardThickness.\(thickness.rawValue)")
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Color("color-blue1"))
                    .accessibilityIdentifier("market.debug.indexCardThickness")
                }
            }
        }
    }

    private func exportGlobeParameters() {
        do {
            let url = try MarketGlobeParameterExporter.makeFile(
                orientation: globeOrientation(),
                language: interfaceLanguage,
                colorScheme: colorScheme,
                selectedTab: selectedTab
            )
            shareFile = MarketGlobeShareFile(url: url)
        } catch {
            isShowingExportError = true
        }
    }
}

private struct MarketGlobeShareFile: Identifiable {
    let url: URL

    var id: String { url.absoluteString }
}

private struct MarketActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]
    let onCompletion: () -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: nil
        )
        controller.completionWithItemsHandler = { _, _, _, _ in
            onCompletion()
        }

        if let popover = controller.popoverPresentationController {
            popover.sourceView = controller.view
            popover.sourceRect = CGRect(
                x: controller.view.bounds.midX,
                y: controller.view.bounds.midY,
                width: 1,
                height: 1
            )
        }

        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct MarketView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            MarketView()
                .navigationBarTitle("市场", displayMode: .inline)
        }
        .environmentObject(DemoLanguageStore(initialLanguage: .simplifiedChinese))
        .environmentObject(DemoAppearanceStore())
    }
}
