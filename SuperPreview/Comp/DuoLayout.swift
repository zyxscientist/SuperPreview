//
//  DuoLayout.swift
//  SuperPreview
//
//  组件名称：iPhone Duo 布局环境
//  简介：识别折叠竖屏与展开横屏两种 Duo 姿态，并提供对应的布局度量。
//  用于：交易聚合页的 Duo 适配，以及按姿态锁定界面方向。
//

import SwiftUI
import UIKit

/// The two Duo postures the trade aggregation page adapts to.
enum DuoPosture: Equatable {
    /// Outer display, 466×678 pt, always portrait.
    case foldedPortrait
    /// Inner display, 951×669 pt, landscape.
    case unfoldedLandscape

    /// The outer display size measured on iPhone Duo (iOS 27.2).
    static let foldedSize = CGSize(width: 466, height: 678)
    /// The inner display size measured on iPhone Duo (iOS 27.2).
    static let unfoldedSize = CGSize(width: 951, height: 669)

    /// Width the system reserves on the trailing edge for pane controls.
    ///
    /// Measured through `UIWindow.safeAreaInsets.right` on both postures; the
    /// system renders its own status bar inside this strip.
    static let paneControlsWidth: CGFloat = 84

    /// Classifies a scene size. Returns `nil` for ordinary phones so callers
    /// can fall back to their existing single-column layout.
    static func posture(for size: CGSize) -> DuoPosture? {
        let isFolded = size == foldedSize
        let isUnfolded = size == unfoldedSize
        // Accept the transposed unfolded size too: the inner display can report
        // either orientation while the scene is rotating.
        let isUnfoldedTransposed = size == CGSize(
            width: unfoldedSize.height,
            height: unfoldedSize.width
        )

        if isFolded { return .foldedPortrait }
        if isUnfolded || isUnfoldedTransposed { return .unfoldedLandscape }
        return nil
    }
}

private struct DuoPostureKey: EnvironmentKey {
    static let defaultValue: DuoPosture? = nil
}

extension EnvironmentValues {
    /// The active Duo posture, or `nil` when running on a non-Duo device.
    var duoPosture: DuoPosture? {
        get { self[DuoPostureKey.self] }
        set { self[DuoPostureKey.self] = newValue }
    }
}

/// Publishes the Duo posture of the window scene this view lives in.
///
/// The scene's screen bounds are authoritative: on the folded outer display
/// they measure 466×678 pt, and on the unfolded inner display 951×669 pt.
/// A `GeometryReader` is not reliable here because the reader can be laid out
/// before the scene settles on a screen.
struct DuoPostureReader: View {
    @Binding var posture: DuoPosture?
    @Environment(\.scenePhase) private var scenePhase
    @State private var pollTask: Task<Void, Never>?

    var body: some View {
        Color.clear
            .onAppear { update() }
            .onChange(of: scenePhase) { _, _ in update() }
            .task {
                // The system does not post a notification when the hinge moves
                // between the outer and inner display, so poll the scene's
                // screen bounds while this view is alive.
                while !Task.isCancelled {
                    update()
                    try? await Task.sleep(nanoseconds: 400_000_000)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func update() {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.windows.contains(where: \.isKeyWindow) }) else { return }

        let screenSize = scene.screen.bounds.size
        let coordinateSize = scene.coordinateSpace.bounds.size
        // The screen's own bounds keep reporting the display's native
        // orientation, so the scene's coordinate space is what actually
        // reflects a rotation.
        let resolved = DuoPosture.posture(for: coordinateSize)
            ?? DuoPosture.posture(for: screenSize)
        guard posture != resolved else { return }
        posture = resolved
    }
}
