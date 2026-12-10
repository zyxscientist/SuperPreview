//
//  DuoGeometryProbeView.swift
//  SuperPreview
//
//  组件名称：iPhone Duo 几何探针
//  简介：把 scene / screen / hinge 的真实运行时数据渲染到屏幕并写入 Documents。
//  用于：适配前实测折叠态与展开态的实际几何，不参与正式界面。
//

import SwiftUI
import UIKit

struct DuoGeometryProbeView: View {
    @State private var report: String = "collecting…"
    @State private var hingeStatus: String = "unknown"
    @State private var reservedText: String = "unknown"

    var body: some View {
        ScrollView {
            Text(report)
                .font(.system(size: 11, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .foregroundStyle(.black)
                .accessibilityIdentifier("duo.probe.report")
        }
        .background(Color.white)
        .ignoresSafeArea()
        .overlay(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text("onHingeChange status: \(hingeStatus)")
                Text("reservedRegions: \(reservedText)")
            }
            .font(.system(size: 10, design: .monospaced))
            .foregroundStyle(.black)
            .padding(6)
            .background(Color.yellow.opacity(0.9))
            .accessibilityIdentifier("duo.probe.hinge")
        }
        .task {
            report = DuoGeometryProbe.collect()
        }
        .modifier(DuoProbeHingeModifier(hingeStatus: $hingeStatus))
    }
}

private struct DuoProbeHingeModifier: ViewModifier {
    @Binding var hingeStatus: String

    func body(content: Content) -> some View {
        if #available(iOS 27.1, *) {
            content.onHingeChange { _, newContext in
                guard let hinge = newContext.hinge else {
                    hingeStatus = "nil"
                    return
                }
                let status: String
                switch hinge.status {
                case .closed: status = "closed"
                case .partiallyOpen: status = "partiallyOpen"
                case .fullyOpen: status = "fullyOpen"
                default: status = "other"
                }
                hingeStatus = "\(status) angle=\(hinge.angle.degrees)"
                DuoGeometryProbe.recollect()
            }
        } else {
            content
        }
    }
}

enum DuoGeometryProbe {
    static func collect() -> String {
        var lines: [String] = []
        lines.append("=== UIScreen.screens (\(UIScreen.screens.count)) ===")
        for (index, screen) in UIScreen.screens.enumerated() {
            lines.append("[\(index)] bounds=\(screen.bounds.size) scale=\(screen.scale)")
        }

        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene }).first else {
            lines.append("no UIWindowScene")
            let fallback = lines.joined(separator: "\n")
            persist(fallback)
            return fallback
        }

        lines.append("")
        lines.append("=== UIWindowScene ===")
        lines.append("screen.bounds=\(scene.screen.bounds.size) scale=\(scene.screen.scale)")
        lines.append("coordinateSpace.bounds=\(scene.coordinateSpace.bounds.size)")
        lines.append("interfaceOrientation=\(scene.interfaceOrientation.rawValue)")
        lines.append("activationState=\(scene.activationState.rawValue)")
        lines.append("windows=\(scene.windows.count)")
        for (index, window) in scene.windows.enumerated() {
            lines.append("  window[\(index)] frame=\(window.frame.size) isKey=\(window.isKeyWindow)")
            lines.append("  window[\(index)] safeArea=\(window.safeAreaInsets)")
            lines.append("  window[\(index)] screen=\(window.screen.bounds.size)")
        }

        lines.append("")
        lines.append("=== hinge ===")
        let hingeText = readHinge()
        lines.append(hingeText)

        lines.append("")
        lines.append("=== traitCollection ===")
        let traits = scene.windows.first?.traitCollection ?? .current
        lines.append("userInterfaceIdiom=\(traits.userInterfaceIdiom.rawValue)")
        lines.append("horizontalSizeClass=\(traits.horizontalSizeClass.rawValue)")
        lines.append("verticalSizeClass=\(traits.verticalSizeClass.rawValue)")
        lines.append("displayScale=\(traits.displayScale)")
        lines.append("preferredContentSizeCategory=\(traits.preferredContentSizeCategory.rawValue)")

        let output = lines.joined(separator: "\n")
        persist(output)
        return output
    }

    private static func readHinge() -> String {
        guard #available(iOS 27.1, *) else {
            return "UIHinge unavailable on this OS"
        }

        let probeView = UIView(frame: .zero)
        let latch = HingeLatch()
        let interaction = UIHingeInteraction { _, update in
            latch.hinge = update.hinge
        }
        probeView.addInteraction(interaction)

        // The interaction only reports while the view lives in a window that
        // provides hinge updates, so attach it to the key window briefly.
        guard let window = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) else {
            return "no key window for hinge probe"
        }
        window.addSubview(probeView)
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.6))
        probeView.removeFromSuperview()

        guard let hinge = latch.hinge else {
            return "hinge=nil (no hinge updates in this hierarchy)"
        }
        return "status=\(hinge.status.rawValue) angle=\(hinge.angle)"
    }

    /// Re-runs the full collection and overwrites the report. Call this when
    /// the posture changes so the new geometry is captured.
    static func recollect() {
        persist(collect())
    }

    private static func persist(_ text: String) {
        guard let documents = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first else { return }
        let url = documents.appendingPathComponent("duo-probe.txt")
        try? text.write(to: url, atomically: true, encoding: .utf8)
    }

    static func append(_ line: String) {
        guard let documents = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first else { return }
        let url = documents.appendingPathComponent("duo-probe.txt")
        let existing = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        let stamp = ISO8601DateFormatter().string(from: Date())
        try? (existing + "\n[\(stamp)] " + line).write(
            to: url,
            atomically: true,
            encoding: .utf8
        )
    }

    static func rewrite(_ text: String) {
        persist(text)
    }

    @available(iOS 27.1, *)
    private final class HingeLatch {
        var hinge: UIHinge?
    }
}
