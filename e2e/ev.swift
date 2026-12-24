import AppKit
let a = CommandLine.arguments
func key(_ k: CGKeyCode, _ f: CGEventFlags = []) {
  for d in [true, false] { let e = CGEvent(keyboardEventSource: nil, virtualKey: k, keyDown: d)!; e.flags = f; e.post(tap: .cghidEventTap); usleep(60000) }
}
func mouse(_ t: CGEventType, _ x: Double, _ y: Double) {
  CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: CGPoint(x: x, y: y), mouseButton: .left)!.post(tap: .cghidEventTap)
}
switch a[1] {
case "preflight": print("screen=\(CGPreflightScreenCaptureAccess()) post=\(CGPreflightPostEventAccess()) screens=\(NSScreen.screens.map { "\($0.frame.size) x\($0.backingScaleFactor)" })")
case "chord": key(40, [.maskControl, .maskAlternate]) // Ctrl+Option+K
case "esc": key(53)
case "front": print(NSWorkspace.shared.frontmostApplication?.localizedName ?? "none")
case "window":
  let l = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
  for i in l where (i[kCGWindowOwnerName as String] as? String) == a[2] && (i[kCGWindowLayer as String] as? Int) == 0 {
    let b = i[kCGWindowBounds as String] as! [String: Double]; print("\(b["X"]!) \(b["Y"]!) \(b["Width"]!) \(b["Height"]!)"); break }
case "drag":
  let p = a[2...5].map { Double($0)! }
  mouse(.mouseMoved, p[0], p[1]); usleep(400000); mouse(.leftMouseDown, p[0], p[1]); usleep(200000)
  for i in 1...40 { let t = Double(i) / 40; mouse(.leftMouseDragged, p[0] + (p[2] - p[0]) * t, p[1] + (p[3] - p[1]) * t); usleep(25000) }
  usleep(300000); mouse(.leftMouseUp, p[2], p[3])
default: exit(2) }
