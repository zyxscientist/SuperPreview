import SwiftUI

struct LoadingDemoView: View {
    @Environment(\.demoLanguage) private var language
    @State private var thickness: MarketIndexCardFrostedThickness = .regular
    @State private var isLoading = false
    @ScaledMetric(relativeTo: .body) private var titleWidth: CGFloat = 40

    var body: some View {
        List {
            HStack(spacing: 12) {
                sample(.light)
                sample(.dark)
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)

            Section(language.text(.marketIndexFrostedThickness)) {
                ForEach(MarketIndexCardFrostedThickness.allCases) { option in
                    thicknessButton(option)
                }
            }

            Button {
                isLoading = true
            } label: {
                Text(language.text(.simulateLoading))
                    .frame(maxWidth: .infinity)
            }
            .controlSize(.large)
            .buttonStyle(.borderedProminent)
            .disabled(isLoading)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .accessibilityIdentifier("loading.simulate")
        }
        .listStyle(.insetGrouped)
        .navigationTitle(language.text(.loadingDemo))
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if isLoading {
                LoadingIndicator(material: thickness.material)
                    .allowsHitTesting(false)
                    .accessibilityIdentifier("loading.overlay")
                    .task {
                        try? await Task.sleep(for: .seconds(2))
                        isLoading = false
                    }
            }
        }
    }

    private func sample(_ scheme: ColorScheme) -> some View {
        let isLight = scheme == .light
        return VStack(spacing: 20) {
            LoadingIndicator(material: thickness.material)
                .accessibilityIdentifier(isLight ? "loading.light" : "loading.dark")
            Label(
                language.text(isLight ? .loadingLightMode : .loadingDarkMode),
                systemImage: isLight ? "sun.max.fill" : "moon.fill"
            )
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        .environment(\.colorScheme, scheme)
    }

    private func thicknessButton(_ option: MarketIndexCardFrostedThickness) -> some View {
        Button {
            thickness = option
        } label: {
            HStack(spacing: 12) {
                Text(language.text(option.titleKey))
                    .frame(minWidth: titleWidth, alignment: .leading)
                Text(".\(option.rawValue)Material")
                    .font(.footnote.monospaced())
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                if thickness == option {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
        .accessibilityAddTraits(thickness == option ? .isSelected : [])
        .accessibilityIdentifier("loading.thickness.\(option.rawValue)")
    }
}

#Preview {
    NavigationStack {
        LoadingDemoView()
    }
}
