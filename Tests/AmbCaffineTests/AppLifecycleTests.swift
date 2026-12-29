import AppKit
import Testing
@testable import AmbCaffine

extension PowerSessionTests {
    @MainActor
    @Test func launchAndReopenSuppressDefaultWindowsAndPreserveTimer() throws {
        let app = NSApplication.shared
        let wake = WakeController()
        defer { wake.stop() }
        let controller = MenuBarController(wake: wake)
        #expect(!controller.applicationShouldOpenUntitledFile(app))
        #expect(wake.session == nil)

        wake.start(seconds: 60)
        let child = try #require(wake.process)
        let session = try #require(wake.session)
        // Exercise both Finder callbacks without installing a real menu bar item in the test runner.
        for visible in [false, true] {
            #expect(!controller.applicationShouldHandleReopen(app, hasVisibleWindows: visible))
            #expect(wake.process === child)
            #expect(wake.session == session)
            #expect(child.isRunning)
        }
    }
}
