import SwiftUI
import ServiceManagement

struct ControlPanel: View {
    static let width: CGFloat = 324
    @ObservedObject var wake: WakeController
    let maximumHeight: CGFloat
    @State var custom = false
    @State private var input = "45"
    @State private var login = SMAppService.mainApp.status
    @State private var loginError: String?
    @Environment(\.accessibilityReduceMotion) private var reducedMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header.padding(.bottom, 14)
                .padding(.horizontal, 18)
            ScrollView {
                panelControls.padding(.horizontal, 18)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.automatic)
            Divider().padding(.horizontal, 18)
            Button {
                wake.stop()
                NSApplication.shared.terminate(nil)
            } label: {
                HStack {
                    Text("Quit AmbCaffine")
                    Spacer()
                    Text("⌘Q").foregroundStyle(.secondary)
                }
                .frame(height: 29).contentShape(Rectangle())
            }
            .buttonStyle(RowStyle())
            .keyboardShortcut("q")
            .padding(.top, 6)
            .padding(.horizontal, 18)
        }
        .padding(.top, 16)
        .tint(.teal)
        .padding(.bottom, 9)
        .frame(width: Self.width)
        .frame(maxHeight: maximumHeight, alignment: .top)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { login = SMAppService.mainApp.status }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            login = SMAppService.mainApp.status
            if login == .enabled { loginError = nil }
        }
    }

    private var panelControls: some View {
        VStack(alignment: .leading, spacing: 0) {
            durations.padding(.bottom, 6)
            Divider()
            SessionList(wake: wake)
            Divider()
            VStack(spacing: 12) {
                Toggle(isOn: Binding(get: { wake.keepDisplayAwake }, set: wake.setDisplay)) {
                    Label("Keep Display Awake", systemImage: "display")
                }
                .help("Prevent display sleep during a keep-awake session.")
                Toggle(isOn: Binding(get: { login == .enabled }, set: changeLogin)) {
                    Label("Launch at Login", systemImage: "power")
                }
                if login == .requiresApproval || loginError != nil {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(loginError ?? "Allow AmbCaffine in Login Items to finish setup.")
                        Button("Open Login Items…") { SMAppService.openSystemSettingsLoginItems() }
                            .buttonStyle(.link)
                    }.font(.callout)
                }
            }
            .toggleStyle(.switch)
            .controlSize(.small)
            .labelStyle(SettingLabel())
            .padding(.vertical, 12)
            if let error = wake.errorMessage {
                Text(error).font(.callout).foregroundStyle(.red).padding(.bottom, 10)
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            let active = wake.session != nil
            ZStack {
                Circle().fill(active ? Color.teal.opacity(0.15) : Color.secondary.opacity(0.1))
                if let session = wake.session, let seconds = session.seconds {
                    TimelineView(.periodic(from: .now, by: 1)) { tick in
                        let remaining = session.remaining(at: tick.date) ?? 0
                        Circle().trim(from: 0, to: min(1, CGFloat(remaining) / CGFloat(seconds)))
                            .stroke(.teal, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                }
                Image(systemName: active ? "cup.and.saucer.fill" : "cup.and.saucer")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(active ? Color.teal : Color.secondary)
            }
            .frame(width: 40, height: 40)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                DottedHeading()
                if let session = wake.session, let end = session.end {
                    TimelineView(.periodic(from: .now, by: 1)) { tick in
                        let countdown = session.countdown(at: tick.date) ?? ""
                        Text("\(countdown) left · Ends \(end, style: .time)")
                            .monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
                            .accessibilityLabel("Awake until \(end, style: .time)")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text(active ? "Until switched off" : "Off").foregroundStyle(.secondary)
                }
            }
            .font(.callout)
            .frame(maxWidth: .infinity, alignment: .leading)
            Toggle("Keep Awake", isOn: Binding(get: { wake.session != nil }, set: { on in
                if on { wake.start() } else { wake.stop() }
                custom = false
            }))
            .labelsHidden().toggleStyle(.switch)
            .help(wake.session == nil ? "Keep awake indefinitely" : "End this session")
        }
    }

    private var durations: some View {
        VStack(alignment: .leading, spacing: 8) {
            Grid(horizontalSpacing: 7, verticalSpacing: 7) {
                GridRow {
                    preset(15, "15 min")
                    preset(30, "30 min")
                    preset(60, "1 hour")
                }
                GridRow {
                    preset(120, "2 hours")
                    preset(240, "4 hours")
                    preset(nil, "Always")
                }
            }
            Button {
                custom.toggle()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "timer").frame(width: 16).foregroundStyle(.secondary)
                    Text("Custom duration")
                    Spacer()
                    DisclosureArrow(expanded: custom)
                        .animation(reducedMotion ? nil : .easeInOut(duration: 0.16), value: custom)
                }
                .frame(height: 29).contentShape(Rectangle())
            }.buttonStyle(RowStyle())
            if custom {
                DurationEditor(input: $input, start: startCustom)
            }
        }
    }

    private func preset(_ minutes: Int?, _ title: String) -> some View {
        let seconds = minutes.map { $0 * 60 }
        let selected = wake.session != nil && wake.session?.seconds == seconds
        return Button {
            wake.start(seconds: seconds)
            custom = false
        } label: {
            HStack(spacing: 4) {
                if selected {
                    Image(systemName: "checkmark").font(.caption.bold())
                } else if minutes == nil {
                    Image(systemName: "infinity").font(.caption)
                }
                Text(title).fontWeight(.medium)
            }.frame(maxWidth: .infinity).frame(height: 34).contentShape(Rectangle())
        }
        .buttonStyle(RowStyle(preset: true, selected: selected))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .help(minutes.map { "Start a new \($0)-minute session" } ?? "Keep awake until switched off")
    }

    private func startCustom() {
        guard let minutes = Session.customMinutes(input) else { return }
        wake.start(seconds: minutes * 60)
        if wake.errorMessage == nil { custom = false }
    }

    private func changeLogin(_ enabled: Bool) {
        loginError = nil
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
        } catch {
            loginError = error.localizedDescription
        }
        login = SMAppService.mainApp.status
    }
}

/// Seven rows of round dots form the app name. Keep a single vector path for all display scales.
private struct DottedHeading: View {
    private static let rows = [
        ".###. #...# ####. .###. .###. ##### ##### # #...# #####",
        "#...# ##.## #...# #...# #...# #.... #.... # #...# #....",
        "#...# #.#.# #...# #.... #...# #.... #.... # ##..# #....",
        "##### #...# ####. #.... ##### ####. ####. # #.#.# ####.",
        "#...# #...# #...# #.... #...# #.... #.... # #..## #....",
        "#...# #...# #...# #...# #...# #.... #.... # #...# #....",
        "#...# #...# ####. .###. #...# #.... #.... # #...# #####"
    ]
    private static let pitch: CGFloat = 2.5
    private static let dots = Path { path in
        for (y, row) in rows.enumerated() {
            for (x, cell) in row.enumerated() where cell == "#" {
                let box = CGRect(x: CGFloat(x) * pitch, y: CGFloat(y) * pitch, width: pitch, height: pitch)
                path.addEllipse(in: box.insetBy(dx: 0.08, dy: 0.08))
            }
        }
    }

    var body: some View {
        Self.dots.fill(.primary)
            .frame(width: CGFloat(Self.rows[0].count) * Self.pitch, height: CGFloat(Self.rows.count) * Self.pitch)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("AmbCaffine")
            .accessibilityAddTraits(.isHeader)
    }
}

private struct SettingLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.icon.frame(width: 16).foregroundStyle(.secondary)
            configuration.title.font(.body)
            Spacer()
        }
    }
}

struct RowStyle: ButtonStyle {
    var preset = false
    var selected = false
    @State private var hover = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(selected ? Color.white : Color.primary)
            .background {
                RoundedRectangle(cornerRadius: preset ? 10 : 6, style: .continuous)
                    .fill(selected ? Color(red: 0.02, green: hover ? 0.47 : 0.43, blue: 0.39) :
                            Color.primary.opacity(configuration.isPressed ? 0.17 : hover ? 0.11 : preset ? 0.06 : 0))
                    .padding(.horizontal, preset ? 0 : -7)
            }
            .opacity(configuration.isPressed ? 0.75 : 1)
            .onHover { hover = $0 }
    }
}
