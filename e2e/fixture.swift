import AppKit
class V: NSView {
  override var isFlipped: Bool { true }
  override func draw(_ r: NSRect) {
    NSColor.white.setFill(); bounds.fill()
    NSColor(srgbRed: 0.75, green: 0.1, blue: 0.1, alpha: 1).setFill()
    NSRect(x: 60, y: 60, width: 380, height: 130).fill()
    let a: [NSAttributedString.Key: Any] = [.font: NSFont.boldSystemFont(ofSize: 22), .foregroundColor: NSColor.white]
    ("Error: payment failed" as NSString).draw(at: NSPoint(x: 90, y: 85), withAttributes: a)
    ("Code 4021, retry in 30 s" as NSString).draw(at: NSPoint(x: 90, y: 125), withAttributes: a)
    let b: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 18), .foregroundColor: NSColor.black]
    ("Unrelated content below the error box" as NSString).draw(at: NSPoint(x: 60, y: 240), withAttributes: b)
  }
}
let app = NSApplication.shared
app.setActivationPolicy(.regular)
let h = NSScreen.main!.frame.height
let w = NSWindow(contentRect: NSRect(x: 80, y: h - 100 - 330, width: 620, height: 330), styleMask: [.titled], backing: .buffered, defer: false)
w.title = "Checkout fixture"
w.contentView = V(); w.makeKeyAndOrderFront(nil); app.activate(ignoringOtherApps: true)
app.run()
