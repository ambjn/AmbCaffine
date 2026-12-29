import SwiftUI
import Combine

@main
@MainActor
enum AmbCaffineApp {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let menuBar = MenuBarController()
        app.delegate = menuBar
        // AppKit's delegate is weak. Keep it alive for the entire event loop.
        withExtendedLifetime(menuBar) { app.run() }
    }
}

@MainActor
final class MenuBarController: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let wake: WakeController
    private let popover = NSPopover()
    private var statusItem: NSStatusItem?
    private var observation: AnyCancellable?

    init(wake: WakeController = WakeController()) {
        self.wake = wake
    }

    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        // Finder's reopen event should never toggle an already open panel closed.
        showPanel()
        return false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem = item
        item.button?.target = self
        item.button?.action = #selector(togglePanel)
        popover.behavior = .transient
        popover.delegate = self
        popover.animates = false
        observation = wake.$session.sink { [weak self] session in
            self?.updateIcon(session)
        }
    }

    private func updateIcon(_ session: Session?) {
        guard let button = statusItem?.button else { return }
        let symbol = session == nil ? "cup.and.saucer" : "cup.and.saucer.fill"
        let status = session?.end.map {
            "Awake until " + $0.formatted(date: .omitted, time: .shortened)
        } ?? (session == nil ? "Off" : "Awake until turned off")
        let description = "AmbCaffine · " + status
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: description)
        button.image?.isTemplate = true
        button.toolTip = description
        button.setAccessibilityLabel(description)
    }

    @objc private func togglePanel() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            showPanel()
        }
    }

    private func showPanel() {
        if popover.isShown {
            NSApp.activate()
            popover.contentViewController?.view.window?.makeKeyAndOrderFront(nil)
            return
        }
        guard let button = statusItem?.button,
              let screen = button.window?.screen ?? NSScreen.main else { return }
        // Leave room for the popover arrow and a gap above the Dock.
        let limit = screen.visibleFrame.height - 32
        let panel = ControlPanel(wake: wake, maximumHeight: limit)
            .onGeometryChange(for: CGSize.self, of: { $0.size }) { [weak popover] size in
                // Resize the actual popover, including when a background session appears.
                guard let popover, size.height > 0, popover.contentSize != size else { return }
                popover.contentSize = size
            }
        let host = NSHostingController(rootView: panel)
        host.sizingOptions = []
        popover.contentViewController = host
        popover.contentSize = host.sizeThatFits(in: NSSize(width: ControlPanel.width, height: limit))
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        host.view.window?.makeKey()
    }

    func popoverDidClose(_ notification: Notification) {
        // Releasing the view also cancels the session refresh task.
        popover.contentViewController = nil
    }

    func applicationWillTerminate(_ notification: Notification) {
        wake.stop()
    }
}
