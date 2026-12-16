import AppKit
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let panel = NSPanel(contentRect:NSRect(x:0,y:0,width:28,height:32),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
panel.isOpaque = false
panel.backgroundColor = .clear
panel.hasShadow = false
panel.ignoresMouseEvents = true
panel.hidesOnDeactivate = false
panel.level = .screenSaver
panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle,.stationary]
let cursor = NSCursor.arrow
let size = cursor.image.size
let arrow = NSImageView(frame: NSRect(origin:.zero,size:size))
arrow.image = cursor.image
panel.setContentSize(size)
panel.contentView = arrow
var target = NSScreen.screens.first{$0.localizedName == "Galaxy Tab S8 Ultra"}?.frame
var monitor: Any?
var watchdog: Timer?
let observer = NotificationCenter.default.addObserver(forName:NSApplication.didChangeScreenParametersNotification,object:nil,queue:.main){_ in
    target = NSScreen.screens.first{$0.localizedName == "Galaxy Tab S8 Ultra"}?.frame
    configureTracking()
}
func update(_ p:NSPoint) {
    guard let r = target, r.contains(p) else {
        if panel.isVisible { panel.orderOut(nil) }
        return
    }
    let origin = NSPoint(x:p.x-cursor.hotSpot.x,y:p.y-size.height+cursor.hotSpot.y)
    if panel.frame.origin != origin { panel.setFrameOrigin(origin) }
    if !panel.isVisible { panel.orderFrontRegardless() }
}
if CommandLine.arguments.contains("--test"), let r = target {
    let point = NSPoint(x:r.midX,y:r.midY)
    target = nil
    update(point)
    precondition(!panel.isVisible)
    NotificationCenter.default.post(name:NSApplication.didChangeScreenParametersNotification,object:app)
    precondition(monitor != nil && watchdog?.timeInterval == 0.2)
    print("mouse event monitor installed")
    update(point)
    precondition(panel.isVisible && panel.ignoresMouseEvents)
    print("reconnected",size,cursor.hotSpot)
    print(panel.isVisible,panel.ignoresMouseEvents,panel.frame, panel.screen?.localizedName ?? "")
    update(.zero)
    print("hidden on main", !panel.isVisible)
    exit(0)
}
func configureTracking() {
    watchdog?.invalidate()
    if let m = monitor { NSEvent.removeMonitor(m); monitor = nil }
    guard target != nil else { panel.orderOut(nil); return }
    let mask: NSEvent.EventTypeMask = [.mouseMoved,.leftMouseDragged,.rightMouseDragged,.otherMouseDragged]
    monitor = NSEvent.addGlobalMonitorForEvents(matching:mask) { _ in
        update(NSEvent.mouseLocation)
    }
    // Reconcile cursor warps and missed events. Fall back to polling if registration fails.
    let interval = monitor == nil ? 1.0/60 : 0.2
    let timer = Timer(timeInterval:interval,repeats:true){ _ in update(NSEvent.mouseLocation) }
    RunLoop.main.add(timer,forMode:.common)
    watchdog = timer
    update(NSEvent.mouseLocation)
}
configureTracking()
app.run()
