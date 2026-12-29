# AmbCaffine

A native macOS menu bar utility for keeping your Mac awake. Requires macOS 14 or later. The included build is for Apple silicon.

![Off in light mode](Previews/light.png) ![Timed session in dark mode](Previews/dark.png)

## Using the app

Opening **AmbCaffine.app** starts it quietly in the menu bar. Click the coffee cup to see the controls. Opening the app again from Finder shows the same panel and keeps any current timer running. The app has no Dock icon or separate Settings window. For use without the external drive, copy the app to your Applications folder before opening it.

- Choose a duration to start immediately. Choosing another duration starts a new timer from now.
- Expand **Custom duration** and type 1 to 1,440 whole minutes, or use the minus and plus buttons. Hold a button to repeat. Press Return or click **Start**.
- Turn on the switch next to **AmbCaffine** or click **Always** to stay awake until you switch it off or quit.
- Enable **Keep Display Awake** to prevent display sleep during a session. Changing this preference preserves the timer.
- **Launch at Login** is optional. Each launch starts with Keep Awake off.

**Active Sessions** lists each active `caffeinate` process once and refreshes every two seconds while the panel is open. Expand or collapse the list by clicking its heading. The panel grows downward as you expand sections. When it reaches the available screen height, scroll the middle section. The AmbCaffine header and Quit control stay in view.

The app shows its own session first. Other rows show the process ID, what is kept awake and a countdown when macOS supplies a timeout. “No timer” means no fixed end time is available. The switch next to AmbCaffine controls only the session this app started. Other apps or Terminal sessions can still prevent sleep. Closing the lid or choosing Sleep manually is outside the scope of the idle sleep timer.

## Development

With Xcode and Swift 6 installed, run these commands from the project folder. Quit any running copy before rebuilding.

```sh
swift test
./scripts/build.sh
open AmbCaffine.app
```

The build script creates and ad-hoc signs a local app bundle. The tests start temporary caffeinate processes and check their power assertions with pmset.

- [MenuBarController.showPanel()](Sources/AmbCaffine/AmbCaffineApp.swift) anchors the popover to the status item and updates its size.
- [ControlPanel.header and ControlPanel.durations](Sources/AmbCaffine/ControlPanel.swift) control the countdown and preset grid.
- [DurationEditor.stepButton(_:)](Sources/AmbCaffine/DurationEditor.swift) adjusts custom minutes.
- [ActiveSession.read()](Sources/AmbCaffine/ActiveSessions.swift) reads macOS power assertions, grouped by process, for [SessionList](Sources/AmbCaffine/SessionList.swift).
- [WakeController.replace(with:display:) and WakeController.stop()](Sources/AmbCaffine/Session.swift) manage the app’s own caffeinate process.
