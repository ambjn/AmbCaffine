import SwiftUI
import Testing
@testable import AmbCaffine

// The panel reads system-wide caffeinate sessions. Keep tests that create or measure
// those sessions from changing each other's row counts during a layout pass.
@Suite(.serialized)
struct PowerSessionTests {
    @MainActor
    @Test func expandingCustomDurationGrowsPanelToScreenLimit() {
        let wake = WakeController()
        func measure(custom: Bool, limit: CGFloat) -> CGSize {
            let host = NSHostingController(rootView: ControlPanel(wake: wake, maximumHeight: limit, custom: custom))
            host.sizingOptions = []
            return host.sizeThatFits(in: CGSize(width: ControlPanel.width, height: limit))
        }

        let collapsed = measure(custom: false, limit: 800)
        let expanded = measure(custom: true, limit: 800)
        #expect(collapsed.width == ControlPanel.width)
        #expect(expanded.width == collapsed.width)
        #expect(expanded.height > collapsed.height)
        #expect(expanded.height < 800)
        let shortScreen = collapsed.height + 10
        #expect(measure(custom: true, limit: shortScreen).height == shortScreen)
        #expect(measure(custom: false, limit: 800) == collapsed)
    }

    @MainActor
    @Test func sessionChangesReportNewHeightEvenWithOldWindowFrame() async throws {
        let wake = WakeController()
        defer { wake.stop() }
        var measured: CGSize = .zero
        let panel = ControlPanel(wake: wake, maximumHeight: 800, custom: true)
            .onGeometryChange(for: CGSize.self, of: { $0.size }) { measured = $0 }
        let host = NSHostingController(rootView: panel)
        host.sizingOptions = []
        let proposed = CGSize(width: ControlPanel.width, height: 800)
        host.view.frame.size = host.sizeThatFits(in: proposed)
        host.view.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(100))
        host.view.layoutSubtreeIfNeeded()
        let original = measured
        #expect(original.height > 0)
        host.view.frame.size = original

        wake.start(seconds: 30)
        host.view.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(100))
        host.view.layoutSubtreeIfNeeded()
        #expect(measured.height > original.height)
        #expect(measured == host.sizeThatFits(in: proposed))
        host.view.frame.size = measured

        wake.stop()
        host.view.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(100))
        host.view.layoutSubtreeIfNeeded()
        #expect(measured == original)
    }
}
