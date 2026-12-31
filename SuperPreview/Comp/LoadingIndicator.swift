import SwiftUI

/// Keep the inverted appearance local to the spinner and its system material.
struct LoadingIndicator: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.demoLanguage) private var language

    var material: Material = .regular

    var body: some View {
        ProgressView()
            .progressViewStyle(.circular)
            .controlSize(.large)
            .tint(.primary)
            .frame(width: 80, height: 80)
            .background(material, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .environment(\.colorScheme, colorScheme == .light ? .dark : .light)
            .accessibilityLabel(language.text(.loading))
    }
}
