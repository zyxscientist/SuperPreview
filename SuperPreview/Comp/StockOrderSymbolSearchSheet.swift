//
//  StockOrderSymbolSearchSheet.swift
//  SuperPreview
//
//  组件名称：订单标的搜索弹窗
//  简介：支持按代码或名称搜索并选择可交易标的。
//  用于：股票下单 Demo 的标的选择流程。
//

import SwiftUI

struct StockOrderSymbolSearchSheet: View {
    @Binding var query: String

    let recentSymbols: [StockOrderSymbol]
    let results: [StockOrderSymbol]
    let availability: StockOrderSearchAvailability
    let onSelect: (StockOrderSymbol) -> Void
    let onClearHistory: () -> Void
    let onRetry: () -> Void
    var duo: DuoPresentation? = nil

    struct DuoPresentation {
        let onClose: () -> Void
        let rowName: (StockOrderSymbol) -> (text: String, size: CGFloat)
    }

    @Environment(\.demoLanguage) private var language
    @Environment(\.dismiss) private var dismiss
    @FocusState private var searchFieldFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            StockOrderSearchSheetHandle()
            searchBox
            searchContent
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .background {
                    if duo != nil {
                        Color.clear.contentShape(Rectangle())
                            .onTapGesture { searchFieldFocused = false }
                    }
                }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color("color-base1"))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stockOrder.symbolSearchSheet")
        .onAppear {
            DispatchQueue.main.async {
                searchFieldFocused = true
            }
        }
    }

    private var searchBox: some View {
        HStack(spacing: 0) {
            ZStack(alignment: .leading) {
                if query.isEmpty {
                    Text(language.text(.searchPlaceholder))
                        .modifier(CustomFontModifier(size: 18, font: .regular, lineHeight: 28))
                        .foregroundColor(Color(duo == nil ? "color-text-60" : "color-text3"))
                        .lineLimit(1)
                        .padding(.leading, 12)
                        .allowsHitTesting(false)
                }

                TextField("", text: $query)
                    .modifier(CustomFontModifier(size: 18, font: .regular, lineHeight: 28))
                    .foregroundColor(Color("color-text1"))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .focused($searchFieldFocused)
                    .onSubmit { searchFieldFocused = false }
                    .padding(.leading, 12)
                    .frame(maxHeight: .infinity)
                    .accessibilityLabel(language.text(.searchPlaceholder))
                    .accessibilityIdentifier(
                        duo == nil ? "stockOrder.symbolSearchSheet.query" : "stockOrder.symbolSearchSheet.searchBox"
                    )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Spacer(minLength: 0)

            HStack(spacing: 16) {
                if !query.isEmpty {
                    Button {
                        query = ""
                        searchFieldFocused = true
                    } label: {
                        Image("stock_order_clear")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 16, height: 16)
                            .contentShape(Rectangle().inset(by: -12))
                    }
                    .buttonStyle(PlainButtonStyle())
                    .accessibilityLabel(language.text(.clear))
                    .accessibilityIdentifier("stockOrder.symbolSearchSheet.clear")
                }

                Button {
                    if let duo {
                        searchFieldFocused = false
                        duo.onClose()
                    } else {
                        dismiss()
                    }
                } label: {
                    Text(language.text(.cancel))
                        .modifier(CustomFontModifier(size: 16, font: .bold, lineHeight: 24))
                        .foregroundColor(Color("color-textr"))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .frame(height: duo == nil ? nil : 32)
                        .background(Color("color-baser"))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityLabel(language.text(.cancel))
                .accessibilityIdentifier("stockOrder.symbolSearchSheet.cancel")
            }
            .frame(height: 32)
            .padding(.vertical, 6)
            .padding(.trailing, 6)
        }
        .frame(height: 44)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(duo == nil ? "color-legacy-dialog" : "color-dialog"))
                .overlay {
                    // 内阴影
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color.black.opacity(0.01), lineWidth: 5)
                        .blur(radius: 1)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color("color-separator1"), lineWidth: 1)
        )
        .padding(.horizontal, 16)
        .accessibilityIdentifier("stockOrder.symbolSearchSheet.searchBox", isEnabled: duo == nil)
    }

    @ViewBuilder
    private var searchContent: some View {
        if availability == .networkError {
            networkErrorContent
        } else if query.stockOrderSearchNormalized.isEmpty {
            if recentSymbols.isEmpty {
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityIdentifier("stockOrder.symbolSearchSheet.noHistory")
            } else {
                historyContent
            }
        } else if results.isEmpty {
            noResultContent
        } else {
            resultContent
        }
    }

    private var historyContent: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 0) {
                HStack(spacing: 0) {
                    Text(language.text(.recentSearches))
                        .modifier(CustomFontModifier(size: 14, font: .regular, lineHeight: 24))
                        .foregroundColor(Color("color-text1"))

                    Spacer(minLength: 0)

                    Button {
                        onClearHistory()
                    } label: {
                        Image("stock_order_delete")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 16, height: 16)
                            .contentShape(Rectangle().inset(by: -12))
                    }
                    .buttonStyle(PlainButtonStyle())
                    .accessibilityLabel(language.text(.clearSearchHistory))
                    .accessibilityIdentifier("stockOrder.symbolSearchSheet.clearHistory")
                }
                .padding(.horizontal, 16)
                .frame(height: 24)

                ForEach(recentSymbols) { symbol in
                    searchRow(symbol)
                }
            }
            .padding(.top, 16)
        }
        .accessibilityIdentifier("stockOrder.symbolSearchSheet.history")
    }

    private var resultContent: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 0) {
                ForEach(results) { symbol in
                    searchRow(symbol)
                }
            }
            .padding(.top, 16)
        }
        .accessibilityIdentifier("stockOrder.symbolSearchSheet.results")
    }

    private var noResultContent: some View {
        VStack(spacing: 24) {
            Image("stock_order_no_result")
                .resizable()
                .scaledToFit()
                // The 80pt asset includes top whitespace. Duo uses a 47pt
                // document glyph aligned to the bottom of the same slot.
                .frame(height: duo == nil ? 80 : 65)
                .frame(width: 130, height: 80, alignment: .bottom)

            Text(language.text(.noSearchResult))
                .modifier(CustomFontModifier(size: 14, font: .regular, lineHeight: 20))
                .foregroundColor(Color(duo == nil ? "color-text-60" : "color-text2"))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 16)
        .padding(.bottom, 10)
        .accessibilityIdentifier("stockOrder.symbolSearchSheet.noResult")
    }

    private var networkErrorContent: some View {
        VStack(spacing: 10) {
            Image("stock_order_network_error")
                .resizable()
                .scaledToFit()
                .frame(width: 130, height: 80)

            Text(language.text(.networkUnavailable))
                .modifier(CustomFontModifier(size: 14, font: .regular, lineHeight: 20))
                .foregroundColor(Color("color-text-60"))

            Button {
                onRetry()
            } label: {
                Text(language.text(.refreshNow))
                    .modifier(CustomFontModifier(size: 12, font: .regular, lineHeight: 16))
                    .foregroundColor(Color("color-blue1"))
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel(language.text(.refreshNow))
            .accessibilityIdentifier("stockOrder.symbolSearchSheet.retry")
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 10)
        .accessibilityIdentifier("stockOrder.symbolSearchSheet.networkError")
    }

    private func searchRow(_ symbol: StockOrderSymbol) -> some View {
        let name = duo?.rowName(symbol) ?? (text: symbol.localizedName(for: language), size: 18)
        return Button {
            searchFieldFocused = false
            onSelect(symbol)
        } label: {
            HStack(spacing: 2) {
                Text(symbol.id)
                    .modifier(CustomFontModifier(size: 18, font: .regular, lineHeight: 28))
                    .foregroundColor(Color("color-text1"))
                    .lineLimit(1)
                    .frame(width: 96, alignment: .leading)

                Text(name.text)
                    .modifier(CustomFontModifier(size: name.size, font: .regular, lineHeight: 28))
                    .foregroundColor(Color("color-text1"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .allowsTightening(true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel(
            language.actionAccessibilityLabel(
                name: name.text,
                action: symbol.id
            )
        )
        .accessibilityIdentifier("stockOrder.symbolSearchSheet.result.\(symbol.id)")
    }
}

private struct StockOrderSearchSheetHandle: View {
    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color("color-grayscale3"))
                .frame(width: 40, height: 4)
                .padding(.top, 10)
        }
        .frame(height: 44, alignment: .top)
        .accessibilityHidden(true)
    }
}

private struct StockOrderSearchSheetPreview: View {
    let state: SearchSheetPreviewState

    @State private var query: String

    enum SearchSheetPreviewState {
        case history
        case noHistory
        case results
        case noResult
        case networkError
    }

    init(state: SearchSheetPreviewState) {
        self.state = state
        switch state {
        case .history, .noHistory:
            _query = State(initialValue: "")
        case .results, .noResult, .networkError:
            _query = State(initialValue: "a a p l")
        }
    }

    var body: some View {
        StockOrderSymbolSearchSheet(
            query: $query,
            recentSymbols: state == .noHistory ? [] : StockOrderSymbolPreviewData.recentSymbols,
            results: state == .results ? [StockOrderSymbolPreviewData.aapl] : [],
            availability: state == .networkError ? .networkError : .available,
            onSelect: { _ in },
            onClearHistory: {},
            onRetry: {}
        )
        .environment(\.demoLanguage, .simplifiedChinese)
    }
}

extension StockOrderSearchSheetPreview.SearchSheetPreviewState: Equatable {}

struct StockOrderSymbolSearchSheet_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            StockOrderSearchSheetPreview(state: .history)
                .previewDisplayName("History")

            StockOrderSearchSheetPreview(state: .noHistory)
                .previewDisplayName("No History")

            StockOrderSearchSheetPreview(state: .results)
                .previewDisplayName("Results")

            StockOrderSearchSheetPreview(state: .noResult)
                .previewDisplayName("No Result")

            StockOrderSearchSheetPreview(state: .networkError)
                .previewDisplayName("Network Error")
        }
        .previewLayout(.fixed(width: 402, height: 812))
    }
}
