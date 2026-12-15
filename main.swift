// Spacer: an empty, semi-transparent window used as a placeholder tile in AeroSpace.
// Each launch (or Spotlight re-launch, or Cmd+N) opens one more spacer window.
// Drag with mouse or pen to draw (nothing is saved). Option-drag moves the window. Cmd+K clears.
// Cmd+C copies the drawing (strokes only, transparent background) as a PNG.
// Cmd+Z undoes the last stroke, erase drag or clear; Shift+Cmd+Z redoes it.
// The Pen menu (Cmd+1..Cmd+7) picks the color of new strokes; the pick is remembered.
// Pen > Eraser (Cmd+8) removes every whole stroke the cursor touches; one erase drag is one undo step.
import AppKit

// Pen colors, in Pen menu order; the index of the pick is stored under "pen" (0 = Orange by default).
let pens: [(name: String, color: NSColor)] = [
    ("Orange", .systemOrange), ("Red", .systemRed), ("Blue", .systemBlue), ("Green", .systemGreen),
    ("Purple", .systemPurple), ("Black", .black), ("White", .white),
]
func penIndex() -> Int { min(max(UserDefaults.standard.integer(forKey: "pen"), 0), pens.count - 1) }
var erasing = false   // Eraser mode is not remembered: each launch starts with the last color
let eraserRadius: CGFloat = 6
// A small ring with a light fill, visible on dark and light backgrounds; the hot spot is its center.
let eraserCursor: NSCursor = {
    let d = eraserRadius * 2 + 2
    let img = NSImage(size: NSSize(width: d, height: d), flipped: false) { r in
        let ring = NSBezierPath(ovalIn: r.insetBy(dx: 1, dy: 1))
        NSColor.white.withAlphaComponent(0.5).setFill(); ring.fill()
        NSColor.black.setStroke(); ring.lineWidth = 1; ring.stroke()
        return true
    }
    return NSCursor(image: img, hotSpot: NSPoint(x: d / 2, y: d / 2))
}()

// Distance from point p to segment ab, and between segments ab and cd (0 when they cross).
func dist(_ p: NSPoint, _ a: NSPoint, _ b: NSPoint) -> CGFloat {
    let dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy
    let t = l == 0 ? 0 : max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / l))
    return hypot(p.x - a.x - t * dx, p.y - a.y - t * dy)
}
func cross(_ o: NSPoint, _ a: NSPoint, _ b: NSPoint) -> CGFloat { (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x) }
func dist(_ a: NSPoint, _ b: NSPoint, _ c: NSPoint, _ d: NSPoint) -> CGFloat {
    if cross(a, b, c) * cross(a, b, d) < 0 && cross(c, d, a) * cross(c, d, b) < 0 { return 0 }
    return min(dist(a, c, d), dist(b, c, d), dist(c, a, b), dist(d, a, b))
}

// Scratch canvas: strokes live in memory only and vanish when the window closes.
final class DrawView: NSView {
    typealias Stroke = (path: NSBezierPath, color: NSColor)
    // An undo step: one drawn stroke, or the strokes one erase drag removed, with the index each had when removed.
    enum Edit { case draw(Stroke), erase([(at: Int, stroke: Stroke)]) }
    private var strokes: [Stroke] = []   // each stroke keeps its own color
    private var done: [Edit] = []        // undo stack
    private var undone: [Edit] = []      // redo stack, emptied by any new edit
    private var erased: [(at: Int, stroke: Stroke)] = []   // what the current erase drag has removed
    private var lastPoint = NSPoint.zero
    private var dragErases = false   // the mode at mouse-down holds for the whole drag, even if Cmd+8 is pressed mid-drag

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }   // draw without a focus click first

    override func mouseDown(with e: NSEvent) {
        if e.modifierFlags.contains(.option) { window?.performDrag(with: e); return }
        dragErases = erasing
        if erasing { lastPoint = convert(e.locationInWindow, from: nil); erase(to: lastPoint); return }
        let path = NSBezierPath()
        path.lineWidth = 2.5
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        path.move(to: convert(e.locationInWindow, from: nil))
        let s: Stroke = (path, pens[penIndex()].color)
        strokes.append(s)
        done.append(.draw(s))
        undone.removeAll()
    }

    // A click without a drag leaves an invisible stroke; drop it so undo never skips nothing.
    // An erase drag that removed something becomes one undo step.
    override func mouseUp(with e: NSEvent) {
        if dragErases {
            if !erased.isEmpty { done.append(.erase(erased)); undone.removeAll(); erased = [] }
            return
        }
        if let p = strokes.last?.path, p.elementCount < 2 { strokes.removeLast(); done.removeLast() }
    }

    // Remove every stroke within reach of the cursor's move from lastPoint to p (both ends included).
    private func erase(to p: NSPoint) {
        let a = lastPoint
        lastPoint = p
        var pts = [NSPoint](repeating: .zero, count: 3)
        for i in strokes.indices.reversed() {
            let path = strokes[i].path, r = eraserRadius + path.lineWidth / 2
            let box = path.bounds.insetBy(dx: -r, dy: -r)
            guard box.intersects(NSRect(x: min(a.x, p.x), y: min(a.y, p.y), width: abs(a.x - p.x), height: abs(a.y - p.y)).insetBy(dx: -0.5, dy: -0.5)) else { continue }
            var prev = NSPoint.zero, hit = false
            for k in 0..<path.elementCount {
                _ = path.element(at: k, associatedPoints: &pts)
                if dist(a, p, k == 0 ? pts[0] : prev, pts[0]) <= r { hit = true; break }
                prev = pts[0]
            }
            if hit { erased.append((at: i, stroke: strokes.remove(at: i))); setNeedsDisplay(box) }
        }
    }

    override func mouseDragged(with e: NSEvent) {
        if dragErases { if !e.modifierFlags.contains(.option) { erase(to: convert(e.locationInWindow, from: nil)) }; return }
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

    override func resetCursorRects() { if erasing { addCursorRect(bounds, cursor: eraserCursor) } }

    // Clear is one undoable step: it records every stroke, top first, like an erase drag that hit them all.
    @objc func clear(_ sender: Any?) {
        guard !strokes.isEmpty else { return }
        done.append(.erase(strokes.indices.reversed().map { (at: $0, stroke: strokes[$0]) }))
        undone.removeAll()
        strokes.removeAll()
        needsDisplay = true
    }

    @objc func undoStroke(_ sender: Any?) {
        guard let e = done.popLast() else { NSSound.beep(); return }
        switch e {
        case .draw(let s): strokes.removeLast(); setNeedsDisplay(s.path.bounds.insetBy(dx: -4, dy: -4))
        case .erase(let list):   // put each stroke back where it was, in reverse order of removal
            for (i, s) in list.reversed() { strokes.insert(s, at: i); setNeedsDisplay(s.path.bounds.insetBy(dx: -4, dy: -4)) }
        }
        undone.append(e)
    }

    @objc func redoStroke(_ sender: Any?) {
        guard let e = undone.popLast() else { NSSound.beep(); return }
        switch e {
        case .draw(let s): strokes.append(s); setNeedsDisplay(s.path.bounds.insetBy(dx: -4, dy: -4))
        case .erase(let list):
            for (i, s) in list { strokes.remove(at: i); setNeedsDisplay(s.path.bounds.insetBy(dx: -4, dy: -4)) }
        }
        done.append(e)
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
        pen.addItem(.separator())
        let eraser = pen.addItem(withTitle: "Eraser", action: #selector(pickPen(_:)), keyEquivalent: "8")
        eraser.target = self
        eraser.tag = pens.count
        penItem.submenu = pen
        NSApp.mainMenu = main
    }

    // New strokes in every spacer use this color; strokes already drawn keep theirs.
    // The Eraser item (tag pens.count) switches every spacer to erasing without forgetting the color.
    @objc func pickPen(_ sender: NSMenuItem) {
        erasing = sender.tag == pens.count
        if !erasing { UserDefaults.standard.set(sender.tag, forKey: "pen") }
        sender.menu?.items.forEach { $0.state = $0 === sender ? .on : .off }
        for w in windows { if let v = w.contentView { w.invalidateCursorRects(for: v) } }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
