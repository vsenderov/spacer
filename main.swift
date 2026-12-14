// Spacer: an empty, semi-transparent window used as a placeholder tile in AeroSpace.
// Each launch (or Spotlight re-launch, or Cmd+N) opens one more spacer window.
// Drag with mouse or pen to draw (nothing is saved). Option-drag moves the window. Cmd+K clears.
// Cmd+C copies the drawing (strokes only, transparent background) as a PNG.
// Cmd+Z undoes the last stroke, Shift+Cmd+Z redoes it.
// The Pen menu (Cmd+1..Cmd+7) picks the color of new strokes; the pick is remembered.
import AppKit

// Pen colors, in Pen menu order; the index of the pick is stored under "pen" (0 = Orange by default).
let pens: [(name: String, color: NSColor)] = [
    ("Orange", .systemOrange), ("Red", .systemRed), ("Blue", .systemBlue), ("Green", .systemGreen),
    ("Purple", .systemPurple), ("Black", .black), ("White", .white),
]
func penIndex() -> Int { min(max(UserDefaults.standard.integer(forKey: "pen"), 0), pens.count - 1) }

// Scratch canvas: strokes live in memory only and vanish when the window closes.
final class DrawView: NSView {
    private var strokes: [(path: NSBezierPath, color: NSColor)] = []   // each stroke keeps its own color
    private var undone: [(path: NSBezierPath, color: NSColor)] = []    // redo stack, emptied by any new stroke

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }   // draw without a focus click first

    override func mouseDown(with e: NSEvent) {
        if e.modifierFlags.contains(.option) { window?.performDrag(with: e); return }
        let path = NSBezierPath()
        path.lineWidth = 2.5
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        path.move(to: convert(e.locationInWindow, from: nil))
        strokes.append((path, pens[penIndex()].color))
        undone.removeAll()
    }

    // A click without a drag leaves an invisible stroke; drop it so undo never skips nothing.
    override func mouseUp(with e: NSEvent) {
        if let p = strokes.last?.path, p.elementCount < 2 { strokes.removeLast() }
    }

    override func mouseDragged(with e: NSEvent) {
        guard let path = strokes.last?.path, !e.modifierFlags.contains(.option) else { return }
        let from = path.currentPoint
        let to = convert(e.locationInWindow, from: nil)
        path.line(to: to)
        // Redraw only the new segment's area, so long drawings stay fast.
        let r = NSRect(x: min(from.x, to.x), y: min(from.y, to.y),
                       width: abs(from.x - to.x), height: abs(from.y - to.y)).insetBy(dx: -4, dy: -4)
        setNeedsDisplay(r)
    }

    override func draw(_ dirty: NSRect) {
        for s in strokes where s.path.bounds.insetBy(dx: -4, dy: -4).intersects(dirty) {
            s.color.setStroke()
            s.path.stroke()
        }
    }

    @objc func clear(_ sender: Any?) { strokes.removeAll(); undone.removeAll(); needsDisplay = true }

    @objc func undoStroke(_ sender: Any?) {
        guard let p = strokes.popLast() else { NSSound.beep(); return }
        undone.append(p)
        setNeedsDisplay(p.path.bounds.insetBy(dx: -4, dy: -4))
    }

    @objc func redoStroke(_ sender: Any?) {
        guard let p = undone.popLast() else { NSSound.beep(); return }
        strokes.append(p)
        setNeedsDisplay(p.path.bounds.insetBy(dx: -4, dy: -4))
    }

    // Copy just the strokes, cropped, on a transparent background (PNG on the clipboard).
    @objc func copy(_ sender: Any?) {
        guard let first = strokes.first else { NSSound.beep(); return }
        let area = strokes.dropFirst().reduce(first.path.bounds) { $0.union($1.path.bounds) }
            .insetBy(dx: -8, dy: -8).intersection(bounds)
        guard let rep = bitmapImageRepForCachingDisplay(in: area) else { return }
        cacheDisplay(in: area, to: rep)   // renders only draw(), not the window tint
        guard let png = rep.representation(using: .png, properties: [:]) else { return }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setData(png, forType: .png)
    }
}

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
        w.isMovableByWindowBackground = false   // plain drag draws; Option-drag moves
        let canvas = DrawView()
        w.contentView = canvas
        w.makeFirstResponder(canvas)
        w.makeKeyAndOrderFront(nil)
        windows.removeAll { !$0.isVisible }
        windows.append(w)
    }

    func buildMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem(); main.addItem(appItem)
        let app = NSMenu()
        app.addItem(withTitle: "New Spacer", action: #selector(newSpacer), keyEquivalent: "n")
        app.addItem(withTitle: "Undo Stroke", action: #selector(DrawView.undoStroke(_:)), keyEquivalent: "z")
        app.addItem(withTitle: "Redo Stroke", action: #selector(DrawView.redoStroke(_:)), keyEquivalent: "Z")
        app.addItem(withTitle: "Copy Drawing", action: #selector(DrawView.copy(_:)), keyEquivalent: "c")
        app.addItem(withTitle: "Clear Drawing", action: #selector(DrawView.clear(_:)), keyEquivalent: "k")
        app.addItem(withTitle: "Close Spacer", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        app.addItem(.separator())
        app.addItem(withTitle: "Quit Spacer", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = app
        let penItem = NSMenuItem(title: "Pen", action: nil, keyEquivalent: ""); main.addItem(penItem)
        let pen = NSMenu(title: "Pen")
        for (i, p) in pens.enumerated() {
            let item = pen.addItem(withTitle: p.name, action: #selector(pickPen(_:)), keyEquivalent: "\(i + 1)")
            item.target = self
            item.tag = i
            item.state = i == penIndex() ? .on : .off
        }
        penItem.submenu = pen
        NSApp.mainMenu = main
    }

    // New strokes in every spacer use this color; strokes already drawn keep theirs.
    @objc func pickPen(_ sender: NSMenuItem) {
        UserDefaults.standard.set(sender.tag, forKey: "pen")
        sender.menu?.items.forEach { $0.state = $0 === sender ? .on : .off }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
