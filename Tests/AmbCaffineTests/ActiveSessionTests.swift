import Foundation
import Testing
@testable import AmbCaffine

@Test func ignoresOtherAppsAndInactiveAssertions() {
    let unrelated: [[String: Any]] = [
        ["Process Name": "powerd", "AssertType": "PreventUserIdleSystemSleep"],
        ["Process Name": "caffeinate", "AssertLevel": 0]
    ]
    #expect(ActiveSession.summarize(pid: 8, assertions: unrelated) == nil)
}

@Test func combinesSleepSettingsAndHandlesMissingTimeout() {
    let start = Date()
    let timed: [String: Any] = [
        "Process Name": "caffeinate", "AssertType": "PreventUserIdleSystemSleep",
        "AssertStartWhen": start, "TimeoutSeconds": 90
    ]
    let disk: [String: Any] = [
        "Process Name": "caffeinate", "AssertType": "PreventDiskIdle"
    ]
    let session = ActiveSession.summarize(pid: 10, assertions: [timed, timed, disk])
    #expect(session?.scope == "Mac + Disk")
    #expect(session?.timer == nil)
    let onlyTimed = ActiveSession.summarize(pid: 10, assertions: [timed])
    #expect(onlyTimed?.timer?.countdown(at: start.addingTimeInterval(30)) == "1:00")
}

extension PowerSessionTests {
    @MainActor
    @Test func externalSessionSurvivesStop() async throws {
        let external = Process()
        external.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        external.arguments = ["-id", "-t", "30", "-w", String(ProcessInfo.processInfo.processIdentifier)]
        try external.run()
        defer { if external.isRunning { external.terminate() } }
        let wake = WakeController()
        defer { wake.stop() }
        wake.start()
        let own = try #require(wake.process?.processIdentifier)
        let other = external.processIdentifier
        try await Task.sleep(for: .milliseconds(350))
        let list = try #require(ActiveSession.read())
        #expect(list.contains { $0.id == own && $0.timer == nil })
        let rows = list.filter { $0.id == other }
        #expect(rows.count == 1)
        #expect(rows.first?.scope == "Mac + Display")
        let remaining = try #require(rows.first?.timer?.remaining(at: Date()))
        #expect((25...30).contains(remaining))
        wake.stop()
        try await Task.sleep(for: .milliseconds(300))
        let updated = try #require(ActiveSession.read())
        #expect(!updated.contains { $0.id == own })
        #expect(updated.contains { $0.id == other })
        #expect(external.isRunning)
    }
}
