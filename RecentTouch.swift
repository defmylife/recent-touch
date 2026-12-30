// RecentTouch: running apps on the Touch Bar, most recently used first. Tap to switch.
// Only ever activates apps; it never quits them or touches files.
import AppKit
setvbuf(stdout, nil, _IOLBF, 0)
let verbose = CommandLine.arguments.contains("--verbose")
func log(_ s: @autoclosure () -> String) { if verbose { print(s()) } }

// MARK: settings, changed with `defaults write` (see README); read again on every app switch
enum Settings {
  static let store: UserDefaults = {
    UserDefaults.standard.register(defaults: ["names": false, "colors": true, "compact": false])
    return .standard
  }()
  static var names: Bool { store.bool(forKey: "names") }      // recent apps are wide, with names
  static var colors: Bool { store.bool(forKey: "colors") }    // recent apps are colored from their icons
  static var compact: Bool { store.bool(forKey: "compact") }  // narrower icon buttons
}

// MARK: private Touch Bar API (may break on a macOS update)
enum SystemBar {
  static let tray = NSTouchBarItem.Identifier("recenttouch.tray")
  static func call(_ cls: AnyClass, _ sel: String, _ a: Any, _ b: Any? = nil) {
    let s = Selector((sel)), c = cls as AnyObject
    guard c.responds(to: s) else { fail(sel) }
    _ = b == nil ? c.perform(s, with: a) : c.perform(s, with: a, with: b)
  }
  static func fail(_ what: String) -> Never {
    let a = NSAlert()
    a.messageText = "RecentTouch can't use the Touch Bar"
    a.informativeText = "This Mac or macOS version is missing something the app needs (\(what))."
    NSApp.activate(ignoringOtherApps: true)
    a.runModal()
    exit(1)
  }
  static func addTray(_ item: NSTouchBarItem) {
    call(NSTouchBarItem.self, "addSystemTrayItem:", item)
    setPresence(true)
  }
  static func setPresence(_ on: Bool) {
    let h = dlopen("/System/Library/PrivateFrameworks/DFRFoundation.framework/DFRFoundation", RTLD_NOW)
    guard let p = dlsym(h, "DFRElementSetControlStripPresenceForIdentifier") else { fail("DFRFoundation") }
    unsafeBitCast(p, to: (@convention(c) (CFString, Bool) -> Void).self)(tray.rawValue as CFString, on)
  }
  static func removeTray(_ item: NSTouchBarItem) {
    setPresence(false)  // tell the Control Strip first, so it is not left holding a dead item
    call(NSTouchBarItem.self, "removeSystemTrayItem:", item)
  }
  static func show(_ bar: NSTouchBar) {
    call(NSTouchBar.self, "presentSystemModalTouchBar:systemTrayItemIdentifier:", bar, tray.rawValue)
  }
  static func dismiss(_ bar: NSTouchBar) { call(NSTouchBar.self, "dismissSystemModalTouchBar:", bar) }
}

/// The icon's strongest color, toned down so white text stays readable.
func tint(of icon: NSImage) -> NSColor {
  let n = 16
  guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return .darkGray }
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  icon.draw(in: NSRect(x: 0, y: 0, width: n, height: n))
  NSGraphicsContext.restoreGraphicsState()
  // Vote by hue, so a multicolor icon gets one of its colors instead of a muddy average.
  let slots = 12
  var votes = [Double](repeating: 0, count: slots), hue = votes, sat = votes
  for x in 0..<n { for y in 0..<n {
    guard let c = rep.colorAt(x: x, y: y) else { continue }
    let w = Double(c.alphaComponent * c.saturationComponent * c.brightnessComponent)
    let h = Double(c.hueComponent) * Double(slots) + 0.5  // slot 0 is centered on red
    let i = Int(h) % slots
    votes[i] += w; hue[i] += (h - h.rounded(.down)) * w; sat[i] += Double(c.saturationComponent) * w
  } }
  let i = votes.indices.max { votes[$0] < votes[$1] }!
  guard votes[i] > 5 else { return NSColor(white: 0.28, alpha: 1) }  // black-and-white icon
  let h = (Double(i) + hue[i] / votes[i] - 0.5) / Double(slots)
  return NSColor(deviceHue: h < 0 ? h + 1 : h, saturation: min(sat[i] / votes[i], 0.8), brightness: 0.55, alpha: 1)
}

/// Recent apps stand out with a name, a color, or both. The rest are plain icons; the current app has a dot.
final class AppButton: NSButton {
  static let recentCount = 3
  static var tints: [String: NSColor] = [:]  // by bundle ID, so each app's color is worked out once
  let app: NSRunningApplication
  init(_ app: NSRunningApplication, current: Bool, recent: Bool, target: AnyObject, action: Selector) {
    self.app = app
    super.init(frame: .zero)
    let icon = app.icon ?? NSImage(named: NSImage.applicationIconName)!
    let wide = recent && Settings.names, colored = recent && Settings.colors
    let w: CGFloat = wide ? 140 : Settings.compact ? 44 : 58
    let color = colored ? Self.color(for: app, icon) : wide ? NSColor(white: 0.28, alpha: 1) : .clear
    var name = app.localizedName ?? ""
    for maker in ["Google ", "Microsoft ", "Adobe "] where name.hasPrefix(maker) { name.removeFirst(maker.count) }
    image = NSImage(size: NSSize(width: w, height: 30), flipped: false) { r in
      color.setFill()
      NSBezierPath(roundedRect: r, xRadius: 9, yRadius: 9).fill()
      if !wide {
        icon.draw(in: NSRect(x: (w - 23) / 2, y: 5, width: 23, height: 23))
        guard current else { return true }
        NSColor.white.setFill()
        NSBezierPath(ovalIn: NSRect(x: (w - 3) / 2, y: 1, width: 3, height: 3)).fill()
        return true
      }
      icon.draw(in: NSRect(x: 7, y: 3.5, width: 23, height: 23))
      let style = NSMutableParagraphStyle()
      style.lineBreakMode = .byTruncatingTail
      (name as NSString).draw(in: NSRect(x: 35, y: 6, width: w - 41, height: 18), withAttributes: [
        .font: NSFont.systemFont(ofSize: 13, weight: .medium), .foregroundColor: NSColor.white, .paragraphStyle: style])
      return true
    }
    isBordered = false
    imagePosition = .imageOnly
    self.target = target
    self.action = action
    setAccessibilityLabel(app.localizedName)
    widthAnchor.constraint(equalToConstant: w).isActive = true
    heightAnchor.constraint(equalToConstant: 30).isActive = true
  }
  static func color(for app: NSRunningApplication, _ icon: NSImage) -> NSColor {
    let key = app.bundleIdentifier ?? "pid \(app.processIdentifier)"
    if let c = tints[key] { return c }
    let c = tint(of: icon)
    tints[key] = c
    return c
  }
  required init?(coder: NSCoder) { fatalError() }
}

/// Dark rounded box behind the current app.
final class Panel: NSView {
  override func draw(_ r: NSRect) {
    NSColor(white: 0.2, alpha: 1).setFill()
    NSBezierPath(roundedRect: bounds, xRadius: 9, yRadius: 9).fill()
  }
  func embed(_ v: NSView) {
    v.translatesAutoresizingMaskIntoConstraints = false
    addSubview(v)
    NSLayoutConstraint.activate([
      v.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2), v.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2),
      v.topAnchor.constraint(equalTo: topAnchor), v.bottomAnchor.constraint(equalTo: bottomAnchor)])
  }
}

final class Controller: NSObject, NSApplicationDelegate, NSTouchBarDelegate {
  let bar = NSTouchBar(), rowID = NSTouchBarItem.Identifier("recenttouch.row")
  let tray = NSCustomTouchBarItem(identifier: SystemBar.tray)
  let stack = NSStackView(), scroll = NSScrollView()
  let currentBox = Panel(), row = NSStackView()  // current app | everything else
  lazy var scrollWidth = scroll.widthAnchor.constraint(equalToConstant: 500)  // corrected by fit()
  weak var measured: NSView?
  var recent: [NSRunningApplication] = []   // most recent first
  var signals: [DispatchSourceSignal] = []

  func applicationDidFinishLaunching(_ n: Notification) {
    recent = initialOrder()
    stack.spacing = 6
    scroll.documentView = stack
    scroll.drawsBackground = false
    scroll.hasHorizontalScroller = false
    row.spacing = 8
    row.addArrangedSubview(currentBox)
    row.addArrangedSubview(scroll)
    scroll.heightAnchor.constraint(equalToConstant: 30).isActive = true
    currentBox.heightAnchor.constraint(equalToConstant: 30).isActive = true
    scrollWidth.isActive = true
    rebuild()

    let c = NSWorkspace.shared.notificationCenter
    c.addObserver(self, selector: #selector(activated), name: NSWorkspace.didActivateApplicationNotification, object: nil)
    c.addObserver(self, selector: #selector(launched), name: NSWorkspace.didLaunchApplicationNotification, object: nil)
    c.addObserver(self, selector: #selector(quit), name: NSWorkspace.didTerminateApplicationNotification, object: nil)

    let img = NSImage(systemSymbolName: "square.grid.2x2.fill", accessibilityDescription: "RecentTouch")!
    tray.view = NSButton(image: img, target: self, action: #selector(show))
    SystemBar.addTray(tray)
    bar.delegate = self
    bar.defaultItemIdentifiers = [rowID]
    show()

    on(SIGTERM) { NSApp.terminate(nil) }
    on(SIGINT) { NSApp.terminate(nil) }
  }
  func on(_ sig: Int32, _ f: @escaping () -> Void) {
    signal(sig, SIG_IGN)
    let s = DispatchSource.makeSignalSource(signal: sig, queue: .main)
    s.setEventHandler(handler: f); s.resume(); signals.append(s)
  }
  /// Opening the app again brings the bar back.
  func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows: Bool) -> Bool { show(); return false }
  @objc func show() { SystemBar.show(bar); DispatchQueue.main.async(execute: fit) }
  /// Match the scroll area to the space on screen. Any wider and macOS thinks every icon is visible and won't scroll.
  func fit() {
    guard let screen = row.superview?.superview else { return }
    if screen !== measured {
      NotificationCenter.default.removeObserver(self, name: NSView.frameDidChangeNotification, object: measured)
      measured = screen
      screen.postsFrameChangedNotifications = true
      NotificationCenter.default.addObserver(self, selector: #selector(resized), name: NSView.frameDidChangeNotification, object: screen)
    }
    screen.layoutSubtreeIfNeeded()
    let width = screen.bounds.width - scroll.convert(NSPoint.zero, to: screen).x
    log("space for icons: \(width)")
    if width > 100 { scrollWidth.constant = width }  // it shrinks to nothing while the Mac is locked; keep the last good size
  }
  @objc func resized() { DispatchQueue.main.async(execute: fit) }

  // MARK: order
  func initialOrder() -> [NSRunningApplication] {
    // Window stacking order is the best guess at past use; needs no permission.
    let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    var rank: [pid_t: Int] = [:]
    for (i, w) in info.enumerated() where w[kCGWindowLayer as String] as? Int == 0 {
      if let p = w[kCGWindowOwnerPID as String] as? Int32, rank[p] == nil { rank[p] = i }
    }
    if let f = NSWorkspace.shared.frontmostApplication { rank[f.processIdentifier] = -1 }
    return NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
      .sorted { rank[$0.processIdentifier, default: .max] < rank[$1.processIdentifier, default: .max] }
  }
  func app(_ n: Notification) -> NSRunningApplication? {
    n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
  }
  @objc func activated(_ n: Notification) {
    guard let a = app(n), a.activationPolicy == .regular else { return }
    recent.removeAll { $0 == a }
    recent.insert(a, at: 0)
    rebuild()
    scroll.contentView.scroll(to: .zero)  // only on a switch, so other apps opening or closing don't interrupt a swipe
    log("front=\(a.localizedName ?? "?") barVisible=\(bar.isVisible)")
  }
  @objc func launched(_ n: Notification) {
    guard let a = app(n), a.activationPolicy == .regular, !recent.contains(a) else { return }
    recent.append(a); rebuild()
  }
  @objc func quit(_ n: Notification) {
    guard let a = app(n) else { return }
    recent.removeAll { $0 == a }; rebuild()
  }

  // MARK: view
  func rebuild() {
    recent.removeAll { $0.isTerminated || $0.activationPolicy != .regular }  // quit, or now menu bar only
    let front = NSWorkspace.shared.frontmostApplication
    stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
    currentBox.subviews.forEach { $0.removeFromSuperview() }
    for a in recent {
      let isRecent = a != front && stack.arrangedSubviews.count < AppButton.recentCount
      let b = AppButton(a, current: a == front, recent: isRecent, target: self, action: #selector(tapped(_:)))
      if a == front { currentBox.embed(b) } else { stack.addArrangedSubview(b) }
    }
    currentBox.isHidden = currentBox.subviews.isEmpty
    stack.setFrameSize(NSSize(width: max(stack.fittingSize.width, 44), height: 30))
    DispatchQueue.main.async(execute: fit)
    log("order: " + recent.map { $0.localizedName ?? "?" }.joined(separator: ", "))
  }
  @objc func tapped(_ b: AppButton) {
    log("tap \(b.app.localizedName ?? "?")")
    // Opening the bundle also brings back a window when the app has none, like the Dock.
    guard let url = b.app.bundleURL else { b.app.activate(); return }
    let c = NSWorkspace.OpenConfiguration()
    c.activates = true
    NSWorkspace.shared.openApplication(at: url, configuration: c) { _, e in
      if let e { print("switch failed: \(e.localizedDescription)") }
    }
  }
  func touchBar(_ t: NSTouchBar, makeItemForIdentifier id: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
    let i = NSCustomTouchBarItem(identifier: id)
    i.view = row
    return i
  }
  func applicationWillTerminate(_ n: Notification) {
    SystemBar.dismiss(bar); SystemBar.removeTray(tray)
  }
}
let controller = Controller()
NSApplication.shared.setActivationPolicy(.accessory)
NSApp.delegate = controller
NSApp.run()
