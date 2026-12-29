import SwiftUI

struct SessionList: View {
    @ObservedObject var wake: WakeController
    @State private var external: [ActiveSession] = []
    @State private var unavailable = false
    @State private var expanded = true
    @Environment(\.accessibilityReduceMotion) private var reducedMotion

    private var ownID: Int32? { wake.process?.processIdentifier }

    private var sessions: [ActiveSession] {
        guard let id = ownID, let session = wake.session else { return external }
        let own = ActiveSession(id: id, scope: wake.keepDisplayAwake ? "Mac + Display" : "Mac", timer: session)
        return [own] + external.filter { $0.id != id }
    }

    var body: some View {
        let rows = sessions
        VStack(spacing: 4) {
            Button {
                expanded.toggle()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "waveform.path.ecg").frame(width: 16).foregroundStyle(.secondary)
                    Text("Active Sessions").fontWeight(.medium)
                    Spacer()
                    Text(unavailable ? "—" : String(rows.count))
                        .monospacedDigit().foregroundStyle(.secondary)
                    if !rows.isEmpty {
                        DisclosureArrow(expanded: expanded)
                            .animation(reducedMotion ? nil : .easeInOut(duration: 0.16), value: expanded)
                    }
                }.frame(height: 29).contentShape(Rectangle())
            }
            .buttonStyle(RowStyle())
            .disabled(rows.isEmpty)
            if unavailable {
                Text("Couldn’t read other sessions. Retrying…").font(.callout).foregroundStyle(.secondary)
            }
            if expanded && !rows.isEmpty {
                TimelineView(.periodic(from: .now, by: 1)) { tick in
                    VStack(spacing: 0) {
                        ForEach(rows) { row in
                            sessionRow(row, at: tick.date)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 7)
        .task(id: ownID) {
            while !Task.isCancelled {
                let snapshot = await Task.detached(priority: .utility) { ActiveSession.read() }.value
                guard !Task.isCancelled else { return }
                unavailable = snapshot == nil
                external = (snapshot ?? []).filter { $0.id != ownID }
                do { try await Task.sleep(for: .seconds(2)) } catch { return }
            }
        }
    }

    private func sessionRow(_ row: ActiveSession, at date: Date) -> some View {
        let owned = row.id == ownID
        return HStack(spacing: 8) {
            Image(systemName: owned ? "cup.and.saucer.fill" : "terminal")
                .foregroundStyle(owned ? Color.teal : Color.secondary).frame(width: 16)
            VStack(alignment: .leading, spacing: 2) {
                Text(owned ? "AmbCaffine" : "caffeinate").fontWeight(.medium)
                Text(owned ? row.scope : "\(row.scope) · PID \(row.id)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 2)
            Text(row.timer?.countdown(at: date) ?? "No timer")
                .monospacedDigit().font(.callout).foregroundStyle(.secondary)
        }
        .frame(height: 44)
        .accessibilityElement(children: .combine)
        .help(owned ? "Use Keep Awake to end this session." : "Managed outside AmbCaffine.")
    }
}
