// Spacer: an empty, semi-transparent window used as a placeholder tile in AeroSpace.
// Each launch (or Spotlight re-launch, or Cmd+N) opens one more spacer window.
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    var windows: [NSWindow] = []
    var count = 0

    func applicationDidFinishLaunching(_ n: Notification) {
        buildMenu()
        newSpacer()
        NSApp.activate(ignoringOtherApps: true)
    }

    // Spotlight/Dock on an already-running Spacer lands here: open another window.
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool {
        newSpacer(); return false
    }

    // Also catch plain re-activation from Spotlight (it does not always send reopen).
    func applicationDidBecomeActive(_ n: Notification) {
        if windows.allSatisfy({ !$0.isVisible }) { newSpacer() }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }

    @objc func newSpacer() {
        count += 1
        // A normal titled window, so AeroSpace tiles it instead of floating it.
        let w = NSWindow(contentRect: NSRect(x: 200, y: 200, width: 400, height: 300),
                         styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
                         backing: .buffered, defer: false)
        w.title = "Spacer \(count)"
        w.titleVisibility = .hidden
        w.titlebarAppearsTransparent = true
        w.isOpaque = false
        w.backgroundColor = NSColor.black.withAlphaComponent(0.18)   // tint + opacity
        w.hasShadow = false
        w.isReleasedWhenClosed = false
        w.isMovableByWindowBackground = true
        w.makeKeyAndOrderFront(nil)
        windows.removeAll { !$0.isVisible }
        windows.append(w)
    }

    func buildMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem(); main.addItem(appItem)
        let app = NSMenu()
        app.addItem(withTitle: "New Spacer", action: #selector(newSpacer), keyEquivalent: "n")
        app.addItem(withTitle: "Close Spacer", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        app.addItem(.separator())
        app.addItem(withTitle: "Quit Spacer", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = app
        NSApp.mainMenu = main
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
