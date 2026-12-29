import Foundation
import Combine

struct Session: Equatable, Sendable {
    let started: Date
    let seconds: Int?

    var end: Date? { seconds.map { started.addingTimeInterval(Double($0)) } }

    func remaining(at now: Date) -> Int? {
        end.map { max(0, Int(ceil($0.timeIntervalSince(now)))) }
    }

    func countdown(at now: Date) -> String? {
        guard let value = remaining(at: now) else { return nil }
        let minutes = value / 60
        return value < 3600
            ? String(format: "%d:%02d", minutes, value % 60)
            : String(format: "%d:%02d:%02d", minutes / 60, minutes % 60, value % 60)
    }

    static func customMinutes(_ input: String) -> Int? {
        guard let minutes = Int(input.trimmingCharacters(in: .whitespaces)),
              (1...1440).contains(minutes) else { return nil }
        return minutes
    }
}

@MainActor
final class WakeController: ObservableObject {
    @Published private(set) var session: Session?
    @Published private(set) var keepDisplayAwake: Bool
    @Published var errorMessage: String?
    private(set) var process: Process?
    private let defaults: UserDefaults
    private let executable: URL

    init(defaults: UserDefaults = .standard,
         executable: URL = URL(fileURLWithPath: "/usr/bin/caffeinate")) {
        self.defaults = defaults
        self.executable = executable
        keepDisplayAwake = defaults.bool(forKey: "keepDisplayAwake")
    }

    func start(seconds: Int? = nil) {
        replace(with: Session(started: Date(), seconds: seconds), display: keepDisplayAwake)
    }

    func stop() {
        let previous = process
        process = nil
        session = nil
        errorMessage = nil
        if let previous, previous.isRunning { previous.terminate() }
    }

    func setDisplay(_ enabled: Bool) {
        guard enabled != keepDisplayAwake else { return }
        if let session {
            replace(with: session, display: enabled)
            if errorMessage != nil { return }
        }
        keepDisplayAwake = enabled
        defaults.set(enabled, forKey: "keepDisplayAwake")
    }

    private func replace(with next: Session, display: Bool) {
        // Bind the assertion to this app even if it is force-quit.
        var arguments = ["-i", "-w", String(ProcessInfo.processInfo.processIdentifier)]
        if display { arguments.append("-d") }
        if let remaining = next.remaining(at: Date()) {
            guard remaining > 0 else { stop(); return }
            arguments += ["-t", String(remaining)]
        }
        let child = Process()
        child.executableURL = executable
        child.arguments = arguments
        child.terminationHandler = { [weak self] finished in
            Task { @MainActor in
                // A cancelled timer may exit after its replacement has already started.
                guard let self, self.process === finished else { return }
                self.process = nil
                self.session = nil
                if finished.terminationStatus != 0 {
                    self.errorMessage = "The keep-awake session ended unexpectedly."
                }
            }
        }
        do {
            try child.run()
            stop()
            process = child
            session = next
        } catch {
            errorMessage = "Couldn’t start caffeinate. \(error.localizedDescription)"
        }
    }
}
