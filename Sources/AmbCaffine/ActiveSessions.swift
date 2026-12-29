import Foundation
import IOKit.pwr_mgt

struct ActiveSession: Identifiable, Equatable, Sendable {
    let id: Int32
    let scope: String
    let timer: Session?

    static func read() -> [ActiveSession]? {
        var result: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&result) == kIOReturnSuccess,
              let entries = result?.takeRetainedValue() as? [NSNumber: [[String: Any]]] else {
            return nil
        }
        return entries.compactMap { pid, assertions in
            summarize(pid: pid.int32Value, assertions: assertions)
        }.sorted { $0.id < $1.id }
    }

    // One caffeinate process can hold separate assertions for the Mac, display and disk.
    static func summarize(pid: Int32, assertions: [[String: Any]]) -> ActiveSession? {
        let active = assertions.filter {
            let name = $0["Process Name"] as? String
            let tool = name == "caffeinate" || (name == nil && $0["AssertName"] as? String == "caffeinate command-line tool")
            return tool && ($0["AssertLevel"] as? Int) != 0
        }
        guard !active.isEmpty else { return nil }

        let types = Set(active.compactMap { $0["AssertType"] as? String })
        var scopes: [String] = []
        if !types.isDisjoint(with: ["PreventUserIdleSystemSleep", "PreventSystemSleep"]) { scopes.append("Mac") }
        if types.contains("PreventUserIdleDisplaySleep") { scopes.append("Display") }
        if types.contains("PreventDiskIdle") { scopes.append("Disk") }
        if types.contains("UserIsActive") { scopes.append("User activity") }

        let timers = active.compactMap { record -> Session? in
            guard let start = record["AssertStartWhen"] as? Date,
                  let seconds = record["TimeoutSeconds"] as? Int, seconds > 0 else { return nil }
            return Session(started: start, seconds: seconds)
        }
        // An assertion without a timeout may outlive a timed one in the same process.
        let timer = timers.count == active.count
            ? timers.max { ($0.end ?? .distantPast) < ($1.end ?? .distantPast) } : nil
        return ActiveSession(id: pid, scope: scopes.isEmpty ? "Active" : scopes.joined(separator: " + "), timer: timer)
    }
}
