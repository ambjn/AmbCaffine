import Foundation
import Testing
@testable import AmbCaffine

@Test func customDuration() {
    #expect(Session.customMinutes(" 45 ") == 45)
    #expect(Session.customMinutes("1") == 1)
    #expect(Session.customMinutes("1440") == 1440)
    for value in ["", "-2", "0", "1.5", "1441", "xyz", "3m"] {
        #expect(Session.customMinutes(value) == nil)
    }
}

@Test func countdown() {
    let start = Date()
    let session = Session(started: start, seconds: 3600)
    #expect(session.countdown(at: start) == "1:00:00")
    #expect(session.countdown(at: start.addingTimeInterval(1.8)) == "59:59")
    #expect(session.countdown(at: start.addingTimeInterval(3591)) == "0:09")
    #expect(session.countdown(at: start.addingTimeInterval(3601)) == "0:00")
    #expect(Session(started: start, seconds: nil).countdown(at: start) == nil)
}

extension PowerSessionTests {
    @MainActor
    @Test func timedSessionExpires() async throws {
        let wake = WakeController()
        defer { wake.stop() }
        wake.start(seconds: 2)
        let child = try #require(wake.process)
        #expect(child.isRunning)
        try await Task.sleep(for: .milliseconds(350))
        #expect(wake.session != nil)
        for _ in 0..<40 where wake.session != nil { try await Task.sleep(for: .milliseconds(100)) }
        #expect(wake.session == nil)
        #expect(wake.process == nil)
        #expect(!child.isRunning)
        #expect(wake.errorMessage == nil)
    }

    @MainActor
    @Test func replaceAndStop() async throws {
        let suite = UUID().uuidString
        let preferences = UserDefaults(suiteName: suite)!
        defer { preferences.removePersistentDomain(forName: suite) }
        let wake = WakeController(defaults: preferences)
        defer { wake.stop() }
        wake.start(seconds: 1800)
        let first = try #require(wake.process)
        let end = try #require(wake.session?.end)
        #expect(first.arguments?.suffix(2) == ["-t", "1800"])
        try await Task.sleep(for: .milliseconds(1100))
        wake.setDisplay(true)
        let second = try #require(wake.process)
        #expect(wake.session?.end == end)
        #expect(second.arguments?.contains("-d") == true)
        let timeout = try #require(second.arguments?.last.flatMap { Int($0) })
        #expect(timeout < 1800)
        #expect(abs(Double(timeout) - end.timeIntervalSinceNow) < 1.1)
        try await Task.sleep(for: .milliseconds(250))
        let assertions = try powerAssertions(for: second)
        #expect(assertions.contains("PreventUserIdleSystemSleep"))
        #expect(assertions.contains("PreventUserIdleDisplaySleep"))
        #expect(WakeController(defaults: preferences).keepDisplayAwake)
        wake.start()
        let last = try #require(wake.process)
        try await Task.sleep(for: .milliseconds(200))
        #expect(!first.isRunning && !second.isRunning)
        #expect(last.isRunning && wake.session != nil)
        #expect(last.arguments?.contains("-t") == false)
        wake.stop()
        try await Task.sleep(for: .milliseconds(200))
        #expect(!last.isRunning && wake.session == nil)
        #expect(try powerAssertions(for: last).isEmpty)
    }
}

@MainActor
@Test func failedLaunch() {
    let wake = WakeController(executable: URL(fileURLWithPath: "/missing/AmbCaffine"))
    wake.start()
    #expect(wake.errorMessage != nil)
    #expect(wake.session == nil)
}


private func powerAssertions(for child: Process) throws -> String {
    let tool = Process()
    tool.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
    tool.arguments = ["-g", "assertions"]
    let output = Pipe()
    tool.standardOutput = output
    try tool.run()
    let data = output.fileHandleForReading.readDataToEndOfFile()
    tool.waitUntilExit()
    #expect(tool.terminationStatus == 0)
    return String(decoding: data, as: UTF8.self).split(separator: "\n")
        .filter { $0.contains("pid \(child.processIdentifier)(caffeinate)") }
        .joined(separator: "\n")
}
