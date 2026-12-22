//  Stock order window geometry and controls shared by Duo trading modes.
import SwiftUI

enum DuoOrderLayout: String {
    case folded, landscape, portrait, hinge

    var isLandscape: Bool { self == .landscape || self == .hinge }
    var usesRail: Bool { self != .portrait }

    // The inner display has no camera above the clock. Keep the same 16 pt
    // gap after the status indicators on both displays.
    var railTopInset: CGFloat {
        let statusBottom: CGFloat = isLandscape ? 98 : 150
        return statusBottom + 16
    }

    static func current(in proxy: GeometryProxy) -> Self {
        // The keyboard changes height. Use width to keep the active form mounted.
        if proxy.size.width < 550 { return .folded }
        if proxy.size.width < 800 { return .portrait }
        if #available(iOS 27.1, *),
           proxy.reservedRegions(kind: .division).contains(where: {
               $0.isActive && $0.frame.height > $0.frame.width
           }) {
            return .hinge
        }
        return .landscape
    }

    #if DEBUG
    /// A test can exercise a specific canvas on CI without moving the hinge.
    static var preview: Self? {
        let arguments = ProcessInfo.processInfo.arguments
        guard PreviewRuntime.isUITesting,
              let key = arguments.firstIndex(of: "-DuoStockOrderLayout"),
              arguments.indices.contains(key + 1) else { return nil }
        return Self(rawValue: arguments[key + 1])
    }

    var canvas: CGSize {
        switch self {
        case .folded: return DuoPosture.foldedSize
        case .portrait: return CGSize(width: DuoPosture.unfoldedSize.height, height: DuoPosture.unfoldedSize.width)
        case .landscape, .hinge: return DuoPosture.unfoldedSize
        }
    }
    #endif
}

extension EnvironmentValues {
    @Entry var duoOrderLayout: DuoOrderLayout = .folded
    @Entry var duoOrderScrolling: Binding<Bool>?
}

/// Attach this directly to each page's vertical scroller. A quote page also
/// contains horizontal scrollers which should not drive the bottom switcher.
struct DuoOrderScrollObserver: ViewModifier {
    @Environment(\.duoOrderScrolling) private var scrolling

    func body(content: Content) -> some View {
        content.onScrollPhaseChange { _, phase in
            if phase == .interacting || phase == .decelerating {
                scrolling?.wrappedValue = true
            } else if phase == .idle {
                scrolling?.wrappedValue = false
            }
        }
    }
}

struct DuoOrderViewport<Content: View>: View {
    @ViewBuilder let content: (DuoOrderLayout, CGFloat) -> Content

    var body: some View {
        GeometryReader { proxy in
            #if DEBUG
            if let layout = DuoOrderLayout.preview {
                let size = layout.canvas
                let scale = min(proxy.size.width / size.width, proxy.size.height / size.height)
                content(layout, size.width)
                    .frame(width: size.width, height: size.height)
                    .scaleEffect(scale)
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            } else {
                content(.current(in: proxy), proxy.size.width)
            }
            #else
            content(.current(in: proxy), proxy.size.width)
            #endif
        }
        .background(Color("color-base1"))
        .ignoresSafeArea(.container)
    }
}

/// The default 50% split includes the right-hand system rail in the second half.
/// A physical fold temporarily pins the split to the hinge, leaving 16pt extra
/// clearance in each pane. Opening flat restores the user's preferred split.
struct DuoOrderColumns<Quote: View, Ticket: View, Rail: View, Sheet: View>: View {
    let layout: DuoOrderLayout
    let width: CGFloat
    let isPresentingSheet: Bool
    @ViewBuilder let quote: () -> Quote
    @ViewBuilder let ticket: (CGFloat) -> Ticket
    @ViewBuilder let rail: () -> Rail
    @ViewBuilder let sheet: (CGFloat) -> Sheet

    @State private var quoteRatio: CGFloat = 0.5
    @GestureState private var translation: CGFloat = 0
    @Environment(\.demoLanguage) private var language

    var body: some View {
        let track = layout.usesRail ? DuoPosture.paneControlsWidth : 0
        let clearance: CGFloat = layout == .hinge ? 16 : 0
        let quoteWidth: CGFloat = layout.isLandscape
            ? (layout == .hinge ? width / 2 : clamped(width * quoteRatio + translation)) : 0
        let ticketWidth = max(0, width - quoteWidth - track - clearance)
        HStack(spacing: 0) {
            if layout.isLandscape {
                quote()
                    .frame(width: quoteWidth - clearance)
                    .clipped()
                    .padding(.trailing, clearance)
            }
            ticket(ticketWidth)
                .frame(width: ticketWidth)
                .padding(.leading, clearance)
            if layout.usesRail {
                rail()
                    .frame(width: track)
                    .frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay(alignment: .leading) {
            if layout == .landscape {
                divider(at: quoteWidth)
            }
        }
        .accessibilityHidden(isPresentingSheet)
        .allowsHitTesting(!isPresentingSheet)
        .ignoresSafeArea(.keyboard, edges: isPresentingSheet ? .bottom : [])
        .overlay { sheet(ticketWidth) }
        .environment(\.duoOrderLayout, layout)
    }

    private func clamped(_ value: CGFloat) -> CGFloat {
        // Keep enough room for the price field, its steppers and trailing tool.
        min(max(352, value), width - DuoPosture.paneControlsWidth - 344)
    }

    private func divider(at position: CGFloat) -> some View {
        Rectangle()
            .fill(Color("color-separator1"))
            .frame(width: 0.7)
            .frame(width: 24)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 3, coordinateSpace: .global)
                    .updating($translation) { value, state, _ in state = value.translation.width }
                    .onEnded { value in
                        quoteRatio = clamped(width * quoteRatio + value.translation.width) / width
                    }
            )
            .onTapGesture(count: 2) { quoteRatio = 0.5 }
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("duo.order.divider")
            .accessibilityLabel(language.text(.quote))
            .accessibilityValue(Double(position / width).formatted(.percent.precision(.fractionLength(0))))
            .accessibilityAdjustableAction { direction in
                quoteRatio = clamped(position + (direction == .increment ? 24 : -24)) / width
            }
            .offset(x: position - 12)
    }
}

struct DuoOrderControls {
    let closing: Bool
    let back: () -> Void
    let settings: () -> Void
    let refresh: () -> Void
    var showsTools = true
    var utilitySection: StockOrderAdvancedTradingSection?
    var search: () -> Void = {}
    var shareText = ""
    var messages: () -> Void = {}
}

struct DuoOrderHeader: View {
    let title: String
    var subtitle: String?
    let controls: DuoOrderControls
    @Environment(\.duoOrderLayout) private var layout

    var body: some View {
        HStack(spacing: 12) {
            if !layout.usesRail { DuoOrderBackButton(controls: controls) }
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .modifier(CustomFontModifier(size: 18, font: .bold, lineHeight: 28))
                    .foregroundStyle(Color("color-text1"))
                    .accessibilityIdentifier("duo.order.title")
                if let subtitle {
                    Text(subtitle)
                        .modifier(CustomFontModifier(size: 12, font: .regular, lineHeight: 16))
                        .foregroundStyle(Color("color-text2"))
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .frame(maxWidth: .infinity, alignment: .leading)
            if !layout.usesRail && controls.showsTools {
                DuoOrderTools(controls: controls)
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, layout.usesRail ? 16 : 136)
        .frame(height: 48)
        .padding(.top, 24)
        .padding(.bottom, 12)
        .background(Color("color-base1"))
    }
}

struct DuoOrderRail: View {
    let controls: DuoOrderControls
    @Environment(\.duoOrderLayout) private var layout

    var body: some View {
        VStack(spacing: 12) {
            DuoOrderBackButton(controls: controls)
            if let section = controls.utilitySection {
                DuoOrderUtilityButtons(controls: controls, isQuote: section == .market)
            } else if controls.showsTools {
                DuoOrderTools(controls: controls)
            }
        }
        .padding(.trailing, 12)
        .padding(.top, layout.railTopInset)
    }
}

struct DuoOrderBackButton: View {
    let controls: DuoOrderControls
    @Environment(\.demoLanguage) private var language

    var body: some View {
        Button(action: controls.back) {
            Image(controls.closing ? "DuoOrderClose36" : "NewsDemoNavBack36")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 36, height: 36)
                .frame(width: 48, height: 48)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color("color-text1"))
        .modifier(DuoControlGlass())
        .accessibilityLabel(language.text(controls.closing ? .cancel : .back))
        .accessibilityIdentifier("duo.order.back")
    }
}

struct DuoOrderUtilityButtons: View {
    let controls: DuoOrderControls
    let isQuote: Bool
    @Environment(\.demoLanguage) private var language

    var body: some View {
        DuoOrderButtonGroup {
            Button(action: controls.search) {
                DuoOrderIcon(name: "NewsDemoNavSearch36")
            }
            .accessibilityLabel(language.text(.search))
            .accessibilityIdentifier("duo.order.search")
            if isQuote {
                ShareLink(item: controls.shareText) {
                    DuoOrderIcon(name: "FigmaNavShare36")
                }
                .accessibilityLabel(language.text(.share))
                .accessibilityIdentifier("duo.order.share")
            } else {
                Button(action: controls.messages) {
                    DuoOrderIcon(name: "NewsDemoNavMessage36")
                }
                .accessibilityLabel(language.text(.reminder))
                .accessibilityIdentifier("duo.order.messages")
            }
        }
    }
}

private struct DuoOrderTools: View {
    let controls: DuoOrderControls
    @Environment(\.demoLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turns = 0

    var body: some View {
        DuoOrderButtonGroup {
            Button(action: controls.settings) {
                DuoOrderIcon(name: "DuoOrderSettings36")
            }
            .accessibilityLabel(language.text(.debug))
            .accessibilityIdentifier("duo.order.settings")
            Button {
                controls.refresh()
                if !reduceMotion { withAnimation(.easeInOut(duration: 0.4)) { turns += 1 } }
            } label: {
                DuoOrderIcon(name: "DuoOrderRefresh36").rotationEffect(.degrees(Double(turns) * 360))
            }
            .accessibilityLabel(language.text(.refresh))
            .accessibilityIdentifier("duo.order.refresh")
        }
    }
}

private struct DuoOrderButtonGroup<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @Environment(\.duoOrderLayout) private var layout

    var body: some View {
        let stack = layout.usesRail ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(spacing: 4))
        stack { content() }
            .buttonStyle(.plain)
            .foregroundStyle(Color("color-text1"))
            .modifier(DuoControlGlass())
    }
}

private struct DuoOrderIcon: View {
    let name: String

    var body: some View {
        Image(name)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: 36, height: 36)
            .frame(width: 48, height: 48)
            .contentShape(Rectangle())
    }
}

private struct DuoControlGlass: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular.interactive(), in: .capsule)
        } else {
            content.background(.ultraThinMaterial, in: Capsule())
        }
    }
}

/// The unfolded quote stays visible to the left. Only the ticket changes
/// pages, so its switcher has three destinations instead of four.
struct DuoQuickSwitch: ViewModifier {
    let enabled: Bool
    let layout: DuoOrderLayout
    @Binding var selection: StockOrderAdvancedTradingSection
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scrolling = false
    @State private var hidden = false

    private var sections: [StockOrderAdvancedTradingSection] {
        layout.isLandscape ? [.trade, .orders, .positions] : StockOrderAdvancedTradingSection.allCases
    }

    func body(content: Content) -> some View {
        content
            .environment(\.duoOrderScrolling, enabled ? $scrolling : nil)
            .task(id: scrolling) {
                if scrolling {
                    hidden = true
                    return
                }
                guard hidden else { return }
                do {
                    try await Task.sleep(for: .seconds(1))
                    hidden = false
                } catch { /* Another scroll interrupted the delay. */ }
            }
            .onChange(of: selection) { _, _ in resetVisibility() }
            .onChange(of: enabled) { _, _ in resetVisibility() }
            .onChange(of: layout) { _, _ in resetVisibility() }
            .overlay(alignment: .bottomTrailing) {
                if enabled && !hidden {
                    StockOrderAdvancedTradingToolBar(
                        selection: $selection, version: .v1, sections: sections, horizontalInset: 0
                    )
                    .frame(maxWidth: layout.isLandscape ? 279.5 : 369)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 24)
                    .transition(reduceMotion ? .identity : .move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: hidden)
    }

    private func resetVisibility() {
        scrolling = false
        hidden = false
    }
}
