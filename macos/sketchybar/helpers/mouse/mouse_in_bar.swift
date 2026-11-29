// Prints 1 if the mouse pointer is over any on-screen sketchybar window
// (the bar or one of its popups), else 0. Used as a backstop to close popups
// when sketchybar misses a mouse.exited event during fast movements.
// Only reads window bounds/owner (no screen-recording permission needed).
import CoreGraphics
import Foundation

let mouse = CGEvent(source: nil)?.location ?? .zero
let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
for w in windows {
  guard (w[kCGWindowOwnerName as String] as? String) == "sketchybar",
        let b = w[kCGWindowBounds as String] as? [String: CGFloat] else { continue }
  let rect = CGRect(x: b["X"] ?? 0, y: b["Y"] ?? 0, width: b["Width"] ?? 0, height: b["Height"] ?? 0)
  if rect.contains(mouse) { print(1); exit(0) }
}
print(0)
