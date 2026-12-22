import QuartzCore

// Full-size artwork for the floating player.
final class VinylView: NSView {
    private let disc = CALayer()
    private var source: NSImage?
    private var rotating = false

    override init(frame: NSRect) {
        super.init(frame:frame)
        wantsLayer = true
        layer?.addSublayer(disc)
        disc.contentsGravity = .resizeAspect
    }
    required init?(coder:NSCoder) { fatalError() }
    override func hitTest(_ point:NSPoint) -> NSView? { nil }
    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        disc.bounds = bounds
        disc.position = CGPoint(x:bounds.midX,y:bounds.midY)
        CATransaction.commit()
    }

    func update(_ image:NSImage?, playing:Bool) {
        if source !== image || disc.contents == nil {
            source = image
            let size:CGFloat = 1024
            let record = NSImage(size:NSSize(width:size,height:size),flipped:false) { rect in
                let center = size/2
                func ring(_ fraction:CGFloat) -> NSBezierPath {
                    let inset = center*(1-fraction)
                    return NSBezierPath(ovalIn:rect.insetBy(dx:inset,dy:inset))
                }
                NSColor(white:0.055,alpha:1).setFill()
                ring(1).fill()
                let label:CGFloat = 0.52
                for i in 0..<360 {
                    let angle = CGFloat(i)
                    let glow = pow(abs(cos((angle-54)*CGFloat.pi/180)),12)
                    let wedge = NSBezierPath()
                    wedge.move(to:NSPoint(x:center,y:center))
                    wedge.appendArc(withCenter:NSPoint(x:center,y:center),radius:center*0.97,
                                    startAngle:angle,endAngle:angle+1.2)
                    NSColor(white:0.09+glow*0.22,alpha:1).setFill()
                    wedge.fill()
                }
                func line(_ radius:CGFloat,_ white:CGFloat,_ alpha:CGFloat,_ width:CGFloat) {
                    let path = ring(radius)
                    path.lineWidth = width
                    NSColor(white:white,alpha:alpha).setStroke()
                    path.stroke()
                }
                line(0.976,1,0.38,2)
                do {
                    for i in 0..<84 {
                        line(0.95-CGFloat(i)*0.0046, i % 16 == 0 ? 1 : 0,0.35,i % 16 == 0 ? 2 : 1)
                    }
                }
                line(label+0.012,1,0.4,3)
                NSGraphicsContext.saveGraphicsState()
                ring(label).addClip()
                let area = ring(label).bounds
                NSColor.systemPink.setFill()
                area.fill()
                image?.draw(in:area)
                NSGraphicsContext.restoreGraphicsState()
                NSColor.black.setFill()
                ring(0.027).fill()
                line(0.027,1,0.72,3)
                return true
            }
            disc.contents = record.cgImage(forProposedRect:nil,context:nil,hints:nil)
        }
        if disc.animation(forKey:"spin") == nil {
            let spin = CABasicAnimation(keyPath:"transform.rotation.z")
            spin.fromValue = 0
            spin.toValue = -2 * Double.pi
            spin.duration = 5
            spin.repeatCount = .infinity
            disc.speed = 0
            disc.add(spin,forKey:"spin")
        }
        guard playing != rotating else { return }
        rotating = playing
        if playing {
            let elapsed = disc.timeOffset
            disc.speed = 1
            disc.timeOffset = 0
            disc.beginTime = 0
            disc.beginTime = disc.convertTime(CACurrentMediaTime(),from:nil) - elapsed
        } else {
            let elapsed = disc.convertTime(CACurrentMediaTime(),from:nil)
            disc.speed = 0
            disc.timeOffset = elapsed
        }
    }
}

struct Vinyl: NSViewRepresentable {
    let image:NSImage?
    let playing:Bool
    func makeNSView(context:Context) -> VinylView { VinylView(frame:.zero) }
    func updateNSView(_ view:VinylView, context:Context) {
        view.update(image,playing:playing)
    }
}

import SwiftUI
import ServiceManagement
import Carbon

enum Theme: String { case album, glass, light, dark }

struct HoverGate {
    private var entered: TimeInterval?
    private var consumed = false

    mutating func suppress() { consumed = true }

    mutating func poll(inside:Bool, pressed:Bool, now:TimeInterval, delay:Double) -> Bool {
        guard inside else { self = HoverGate(); return false }
        if pressed { suppress() }
        guard !consumed else { return false }
        if entered == nil { entered = now }
        guard now - (entered ?? now) >= delay else { return false }
        consumed = true
        return true
    }
}

struct HoverExit {
    private var outsideSince: TimeInterval?
    private var reachedWindow = false

    mutating func expired(overIcon:Bool, overWindow:Bool, now:TimeInterval, delay:Double) -> Bool {
        if overWindow { reachedWindow = true }
        if overIcon || overWindow || delay < 0 {
            outsideSince = nil
            return false
        }
        // Allow travel across the gap from the icon, even with immediate dismissal.
        if outsideSince == nil { outsideSince = now }
        return now - (outsideSince ?? now) >= (reachedWindow ? delay : max(0.55,delay))
    }
}

final class Player: NSObject, ObservableObject, NSApplicationDelegate, NSWindowDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let panel = NSPanel(contentRect:NSRect(x:0,y:0,width:310,height:480),
                        styleMask:[.titled,.closable,.resizable,.fullSizeContentView], backing:.buffered, defer:false)
    // Template images let the status button handle light, dark and highlighted states.
    private let note = NSImage(systemSymbolName:"music.note", accessibilityDescription:"MusicPlug")
    private var frames: [Int:NSImage] = [:]
    private func recordIcon() -> NSImage {
        let frame = recordFrame
        let stylus = showStylus
        let key = frame + (stylus ? 60 : 0)
        if let cached = frames[key] { return cached }
        let icon = NSImage(size:NSSize(width:18,height:18),flipped:false) { _ in
            // Echo the app icon's vinyl, center label and detached triangular stylus.
            // Leave enough negative space to read alongside native menu bar symbols.
            let center = NSPoint(x:stylus ? 7.6 : 9, y:stylus ? 7.8 : 9)
            let radius: CGFloat = stylus ? 6.75 : 7.25
            NSColor.black.setStroke()
            NSColor.black.setFill()
            let edge = NSBezierPath(ovalIn:NSRect(x:center.x-radius,y:center.y-radius,
                                                 width:radius*2,height:radius*2))
            edge.lineWidth = 1.3
            edge.stroke()
            let label = NSBezierPath(ovalIn:NSRect(x:center.x-2.7,y:center.y-2.7,
                                                  width:5.4,height:5.4))
            label.fill()
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current?.cgContext.setBlendMode(.clear)
            NSBezierPath(ovalIn:NSRect(x:center.x-0.85,y:center.y-0.85,
                                      width:1.7,height:1.7)).fill()
            NSGraphicsContext.restoreGraphicsState()
            for offset in [0,180] {
                let angle = CGFloat(16 + offset - frame*3)
                let groove = NSBezierPath()
                groove.lineWidth = 0.9
                groove.lineCapStyle = .round
                groove.appendArc(withCenter:center,radius:radius-2.0,
                                 startAngle:angle,endAngle:angle+72)
                groove.stroke()
            }
            if stylus {
                let tip = NSBezierPath()
                tip.move(to:NSPoint(x:13.0,y:13.0))
                tip.line(to:NSPoint(x:14.15,y:16.8))
                tip.line(to:NSPoint(x:16.8,y:14.15))
                tip.close()
                tip.lineJoinStyle = .round
                tip.lineWidth = 0.45
                tip.fill()
                tip.stroke()
            }
            return true
        }
        icon.isTemplate = true
        icon.accessibilityDescription = "MusicPlug"
        frames[key] = icon
        return icon
    }
    private var recordTimer: Timer?
    private var recordFrame = 0

    private func updateRecord(visible:Bool) {
        item.button?.image = visible ? recordIcon() : note
        guard visible && playing && spinIcon else {
            recordTimer?.invalidate()
            recordTimer = nil
            return
        }
        guard recordTimer == nil else { return }
        let timer = Timer(timeInterval:1.0/24, repeats:true) { [weak self] _ in
            guard let self else { return }
            self.recordFrame = (self.recordFrame + 1) % 60
            self.item.button?.image = self.recordIcon()
        }
        recordTimer = timer
        RunLoop.main.add(timer,forMode:.common)
    }
    private var hoverGate = HoverGate()
    private var hoverTimer: Timer?
    @AppStorage("hoverOpenDelay") var openDelay = 0.35
    @AppStorage("hoverExitDelay") var exitDelay = 2.0
    private var hoverExit = HoverExit()
    private var temporaryPlayer = false
    var hovered = false
    private var menuOpen = false
    @AppStorage("onHover") var hoverAction = 1 { didSet { configureHover() } }
    @AppStorage("onClick") var clickAction = 1
    var placing = false
    @Published var title = ""
    @Published var artist = ""
    @Published var message = "Open Apple Music"
    @Published var playing = false
    @Published var art: NSImage?
    @Published var position = 0.0
    @Published var duration = 0.0
    @Published var volume = 0.0
    @Published var volumeOpen = false
    @Published var settings = false {
        didSet {
            guard settings != oldValue else { return }
            placing = true
            if settings {
                previousSize = panel.frame.size
                panel.minSize = NSSize(width:320,height:210)
                panel.setContentSize(NSSize(width:354,height:320))
            } else {
                panel.minSize = minimumPlayerSize
                panel.setContentSize(previousSize)
            }
            updateChrome()
            placing = false
            place()
        }
    }
    private var previousSize = NSSize(width:285,height:160)
    @Published var checkingForUpdates = false
    @Published var updateStatus = "Check for the latest production release."
    @Published var availableRelease: URL?
    @AppStorage("automaticallyCheckForUpdates") var automaticallyCheckForUpdates = true {
        didSet { configureUpdates() }
    }
    private var updateTimer: Timer?
    private var lastUpdateAttempt = Date.distantPast
    private let updateInterval: TimeInterval = 24 * 60 * 60
    var appVersion: String { Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "" }
    var appBuild: String { Bundle.main.object(forInfoDictionaryKey:"CFBundleVersion") as? String ?? "" }
    @Published var musicOpenError: String?
    @Published var error = ""
    @AppStorage("appearanceMode") var theme: Theme = UserDefaults.standard.bool(forKey:"liquidGlass") ? .glass : .album {
        didSet { applyAppearance() }
    }
    @Published var clearMaterial = UserDefaults.standard.object(forKey:"clearMaterial") as? Bool ?? false {
        didSet { UserDefaults.standard.set(clearMaterial, forKey:"clearMaterial") }
    }
    @Published var glassDepth = UserDefaults.standard.object(forKey:"glassDepth") as? Double ?? 0.3 {
        didSet { UserDefaults.standard.set(glassDepth, forKey:"glassDepth") }
    }
    @AppStorage("lightShade") var lightShade = 0.2
    @AppStorage("darkShade") var darkShade = 0.5
    @Published var themeTint = UserDefaults.standard.object(forKey:"themeTint") as? Int ?? 0x7389EF {
        didSet { UserDefaults.standard.set(themeTint, forKey:"themeTint") }
    }
    @Published var tintAmount = UserDefaults.standard.object(forKey:"tintAmount") as? Double ?? 0.0 {
        didSet { UserDefaults.standard.set(tintAmount, forKey:"tintAmount") }
    }

    func applyAppearance() {
        panel.appearance = NSAppearance(named:theme == .light ? .aqua : .darkAqua)
    }

    var tintColor: Color {
        get {
            Color(red:Double((themeTint >> 16) & 255)/255,
                  green:Double((themeTint >> 8) & 255)/255,
                  blue:Double(themeTint & 255)/255)
        }
        set {
            guard let rgb = NSColor(newValue).usingColorSpace(.sRGB) else { return }
            func byte(_ value: CGFloat) -> Int { Int((min(1,max(0,value))*255).rounded()) }
            themeTint = (byte(rgb.redComponent) << 16) | (byte(rgb.greenComponent) << 8) | byte(rgb.blueComponent)
            if tintAmount == 0 { tintAmount = 0.5 }
        }
    }

    @AppStorage("hideGear") var hideGear = false
    @Published var pointerInside = false
    @AppStorage("compactVinyl") var compactVinyl = true
    @AppStorage("showStylus") var showStylus = true { didSet { render() } }
    @AppStorage("spinIcon") var spinIcon = true { didSet { render() } }
    @AppStorage("cover") var cover = true { didSet { render() } }
    @AppStorage("style") var style = 0 { didSet { render() } }
    @AppStorage("paused") var paused = 0 { didSet { render() } }
    @AppStorage("right") var right = true
    @AppStorage("shortcut") var shortcut = 0 { didSet { register() } }
    var hot: EventHotKeyRef?
    @Published var login = SMAppService.mainApp.status == .enabled
    @Published var seek: Double?
    @Published var level: Double?
    var denied = false
    var retry = Date.distantPast
    var running: Bool { !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Music").isEmpty }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let b = item.button!
        b.target = self
        b.action = #selector(click)
        b.sendAction(on: [.leftMouseUp,.rightMouseUp])
        b.imagePosition = .imageLeading
        b.imageScaling = .scaleProportionallyDown
        b.cell?.lineBreakMode = .byTruncatingTail
        panel.title = "MusicPlug"
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.moveToActiveSpace,.fullScreenAuxiliary]
        panel.delegate = self
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.titlebarSeparatorStyle = .none
        applyAppearance()
        let host = NSHostingController(rootView: Panel(p:self))
        host.sizingOptions = []
        panel.contentViewController = host
        panel.minSize = minimumPlayerSize
        panel.isMovableByWindowBackground = true
        restoreSize()
        updateChrome()
        configureHover()
        NotificationCenter.default.addObserver(self,selector:#selector(recover),
            name:NSApplication.didChangeScreenParametersNotification,object:nil)
        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _,_,ptr in
            if let ptr { Unmanaged<Player>.fromOpaque(ptr).takeUnretainedValue().cover.toggle() }
            return noErr
        }, 1, &event, Unmanaged.passUnretained(self).toOpaque(), nil)
        register()
        refresh()
        configureUpdates()
        // Surface the reorganized settings once for existing installations.
        let defaults = UserDefaults.standard
        if defaults.object(forKey:"paused") != nil && !defaults.bool(forKey:"sawGroupedSettings") {
            DispatchQueue.main.async {
                self.openSettings()
                defaults.set(true, forKey:"sawGroupedSettings")
            }
        }
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in self.refresh() }
    }

    func applicationShouldHandleReopen(_ sender:NSApplication, hasVisibleWindows flag:Bool) -> Bool {
        showPlayer()
        return false
    }

    func register() {
        if let hot { UnregisterEventHotKey(hot) }
        hot = nil
        error = ""
        guard shortcut != 0 else { return }
        let id = EventHotKeyID(signature: 0x4D504C47, id: 1)
        if RegisterEventHotKey(UInt32(shortcut == 1 ? kVK_ANSI_M : kVK_ANSI_A), UInt32(controlKey | optionKey), id, GetApplicationEventTarget(), 0, &hot) != noErr {
            error = "Shortcut unavailable. Choose another."
        }
    }

    @AppStorage("hideEffect") var hideEffect = 1
    @Published var chevronAngle = 0.0
    private var transition: NSPanel?

    private var iconTarget: NSPoint {
        if let button = item.button, let bar = button.window {
            let icon = bar.convertToScreen(button.convert(button.bounds,to:nil))
            return NSPoint(x:icon.midX,y:icon.midY)
        }
        return NSPoint(x:panel.frame.midX,y:panel.frame.maxY)
    }

    private func updateDirection() {
        let point = iconTarget
        let dx = point.x - panel.frame.midX
        let dy = max(1,point.y - panel.frame.midY)
        let angle = (atan2(dx,dy) * 4 / .pi).rounded() * 45
        if chevronAngle != angle { chevronAngle = angle }
    }

    func windowShouldClose(_ sender:NSWindow) -> Bool {
        hidePlayer()
        return false
    }

    @objc func hidePlayer() {
        hoverGate.suppress()
        temporaryPlayer = false
        hovered = false
        volumeOpen = false
        guard panel.isVisible else { return }
        let effect = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion && hideEffect != 0 ? 3 : hideEffect
        guard effect != 0, let view = panel.contentView,
              let rep = view.bitmapImageRepForCachingDisplay(in:view.bounds) else {
            panel.orderOut(nil)
            return
        }
        // Animate a temporary copy so the real panel never resizes or saves a transient position.
        view.cacheDisplay(in:view.bounds,to:rep)
        guard let image = rep.cgImage else { panel.orderOut(nil); return }
        let source = panel.frame
        let target = effect == 3 ? NSPoint(x:source.midX,y:source.midY) : iconTarget
        let area = source.union(NSRect(x:target.x-10,y:target.y-10,width:20,height:20))
        let overlay = NSPanel(contentRect:area,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        overlay.isOpaque = false
        overlay.backgroundColor = .clear
        overlay.hasShadow = false
        overlay.ignoresMouseEvents = true
        overlay.level = panel.level
        overlay.animationBehavior = .none
        overlay.collectionBehavior = [.moveToActiveSpace,.fullScreenAuxiliary]
        let canvas = NSView(frame:NSRect(origin:.zero,size:area.size))
        canvas.wantsLayer = true
        overlay.contentView = canvas
        let count = effect == 1 ? 96 : 1
        let duration = effect == 1 ? 0.42 : effect == 2 ? 0.26 : 0.16
        let start = NSPoint(x:source.midX-area.minX,y:source.minY-area.minY)
        let end = NSPoint(x:target.x-area.minX,y:target.y-area.minY)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for i in 0..<count {
            let slice = CALayer()
            let fraction = (Double(i)+0.5)/Double(count)
            let h = source.height/Double(count)
            slice.contents = image
            slice.contentsRect = CGRect(x:0,y:1-Double(i+1)/Double(count),width:1,height:1/Double(count))
            slice.bounds = CGRect(x:0,y:0,width:source.width,height:h)
            slice.position = CGPoint(x:start.x,y:start.y+fraction*source.height)
            canvas.layer?.addSublayer(slice)
            if effect == 3 { continue }
            var points = [NSValue]()
            var sizes = [NSValue]()
            for step in 0...30 {
                let t = Double(step)/30
                let eased = t*t*(3-2*t)
                let progress = effect == 1 ? eased + (fraction-0.5)*eased*(1-eased)*1.6 : eased
                let y = slice.position.y + (end.y-slice.position.y)*eased
                let x = start.x+(end.x-start.x)*progress
                points.append(NSValue(point:NSPoint(x:x,y:y)))
                sizes.append(NSValue(rect:NSRect(x:0,y:0,width:source.width*(1-progress)+8*progress,
                                                height:h*(1-eased)+(count > 1 ? 0.7 : 0))))
            }
            for (key,values) in [("position",points),("bounds",sizes)] {
                let animation = CAKeyframeAnimation(keyPath:key)
                animation.values = values
                animation.duration = duration
                animation.fillMode = .forwards
                animation.isRemovedOnCompletion = false
                slice.add(animation,forKey:key)
            }
        }
        let fade = CAKeyframeAnimation(keyPath:"opacity")
        fade.values = [1,1,0]
        fade.keyTimes = [0,effect == 3 ? 0.01 : 0.78,1]
        fade.duration = duration
        fade.fillMode = .forwards
        fade.isRemovedOnCompletion = false
        canvas.layer?.add(fade,forKey:"fade")
        transition = overlay
        overlay.orderFrontRegardless()
        panel.orderOut(nil)
        CATransaction.commit()
        DispatchQueue.main.asyncAfter(deadline:.now()+duration) { [weak self,weak overlay] in
            overlay?.orderOut(nil)
            if self?.transition === overlay { self?.transition = nil }
        }
    }

    @objc func togglePlayer() {
        if panel.isVisible { hidePlayer() } else { showPlayer() }
    }

    @objc func openSettings() {
        showPlayer()
        settings = true
    }

    @objc func togglePlayback() { command("playpause") }

    @AppStorage("menuPlayer") var menuPlayer = true
    @AppStorage("menuPlayback") var menuPlayback = true
    @AppStorage("menuQuit") var menuQuit = true

    private func quickMenu(fromHover:Bool = false) {
        guard let b = item.button, !menuOpen else { return }
        menuOpen = true
        defer { menuOpen = false }
        let menu = NSMenu()
        func add(_ title:String, _ action:Selector) {
            menu.addItem(withTitle:title,action:action,keyEquivalent:"").target = self
        }
        if menuPlayer { add(panel.isVisible ? "Hide Player" : "Show Player", #selector(togglePlayer)) }
        if menuPlayback && !title.isEmpty { add(playing ? "Pause" : "Play", #selector(togglePlayback)) }
        if menu.numberOfItems > 0 { menu.addItem(.separator()) }
        add("Settings…", #selector(openSettings))
        add(availableRelease == nil ? "Check for Updates…" : "Update Available…", #selector(checkForUpdates))
        if menuQuit {
            menu.addItem(withTitle:"Quit MusicPlug",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"").target = NSApp
        }
        guard let bar = b.window else { return }
        let icon = bar.convertToScreen(b.convert(b.bounds,to:nil))
        let size = menu.size
        let right = bar.screen?.frame.maxX ?? icon.maxX + size.width
        let anchor = NSPoint(x:min(icon.minX,right-size.width-6),y:icon.minY-3)
        let frame = NSRect(x:anchor.x,y:anchor.y-size.height,width:size.width,height:size.height)
        var monitor: Timer?
        if fromHover && exitDelay >= 0 {
            var exit = HoverExit()
            let delay = exitDelay
            let timer = Timer(timeInterval:0.06,repeats:true) { [weak menu] _ in
                let mouse = NSEvent.mouseLocation
                let overMenu = frame.insetBy(dx:-5,dy:-5).contains(mouse)
                if exit.expired(overIcon:icon.insetBy(dx:0,dy:-1).contains(mouse),
                                overWindow:overMenu, now:ProcessInfo.processInfo.systemUptime, delay:delay) {
                    menu?.cancelTracking()
                }
            }
            monitor = timer
            RunLoop.main.add(timer,forMode:.eventTracking)
            RunLoop.main.add(timer,forMode:.common)
        }
        defer { monitor?.invalidate() }
        menu.popUp(positioning:nil, at:anchor, in:nil)
    }

    @objc func click() {
        if right && NSApp.currentEvent?.type == .rightMouseUp {
            hoverGate.suppress()
            cover.toggle()
            return
        }
        guard clickAction != 0 else { return }
        hoverGate.suppress()
        temporaryPlayer = false
        if clickAction == 2 { quickMenu(); return }
        if hovered { hovered = false; return }
        togglePlayer()
    }

    private func configureHover() {
        hoverTimer?.invalidate()
        hoverTimer = nil
        hoverGate = HoverGate()
        temporaryPlayer = false
        hovered = false
        guard hoverAction != 0 else { return }
        // A status button can miss tracking events while another app has focus.
        let timer = Timer(timeInterval:0.08,repeats:true) { [weak self] _ in
            self?.checkHover()
        }
        timer.tolerance = 0.015
        hoverTimer = timer
        RunLoop.main.add(timer,forMode:.common)
    }

    private func checkHover() {
        guard !menuOpen, hoverAction != 0, let b = item.button, let bar = b.window else { return }
        let bounds = bar.convertToScreen(b.convert(b.bounds,to:nil))
        let mouse = NSEvent.mouseLocation
        let inside = bar.isVisible && !b.isHiddenOrHasHiddenAncestor &&
            mouse.x >= bounds.minX && mouse.x < bounds.maxX &&
            mouse.y >= bounds.minY && mouse.y <= bounds.maxY + 1
        let now = ProcessInfo.processInfo.systemUptime
        if settings || !panel.isVisible { temporaryPlayer = false }
        if temporaryPlayer {
            let interacting = panel.frame.contains(mouse) || volumeOpen || panel.inLiveResize
            if hoverExit.expired(overIcon:inside,overWindow:interacting,now:now,delay:exitDelay) {
                hidePlayer()
                return
            }
        }
        if !inside { hovered = false }
        guard hoverGate.poll(inside:inside, pressed:NSEvent.pressedMouseButtons != 0,
                             now:now, delay:openDelay) else { return }
        if hoverAction == 2 { quickMenu(fromHover:true); return }
        hovered = !panel.isVisible
        if hovered {
            temporaryPlayer = true
            hoverExit = HoverExit()
        }
        showPlayer()
    }

    func showPlayer() {
        transition?.orderOut(nil)
        transition = nil
        if !panel.isVisible { settings = false }
        place()
        panel.orderFrontRegardless()
        updateDirection()
    }

    @objc func recover() {
        if panel.isVisible { place() }
    }

    func windowDidMove(_ notification:Notification) {
        updateDirection()
        guard !settings, panel.isVisible, !placing, NSEvent.pressedMouseButtons & 1 != 0 else { return }
        UserDefaults.standard.set(NSStringFromPoint(NSPoint(x:panel.frame.minX,y:panel.frame.maxY)), forKey:"playerTop")
    }

    static func usesMiniLayout(_ size:NSSize) -> Bool {
        size.height < 414 && !(size.width >= 560 && size.height >= 290)
    }

    func updateChrome() {
        for type in [NSWindow.ButtonType.closeButton,.miniaturizeButton,.zoomButton] {
            panel.standardWindowButton(type)?.isHidden = settings || Self.usesMiniLayout(panel.frame.size)
        }
    }

    func windowDidResize(_ notification:Notification) {
        updateDirection()
        updateChrome()
        if panel.isVisible && !panel.inLiveResize { place() }
    }

    private let minimumPlayerSize = NSSize(width:285,height:160)

    func windowWillResize(_ sender:NSWindow, to proposed:NSSize) -> NSSize {
        NSSize(width:max(minimumPlayerSize.width,proposed.width),
               height:max(minimumPlayerSize.height,proposed.height))
    }

    func restoreSize() {
        let size = UserDefaults.standard.string(forKey:"playerSizeCompact").map { NSSizeFromString($0) }
        let area = (item.button?.window?.screen ?? NSScreen.main)?.visibleFrame.size ?? NSSize(width:340,height:530)
        let proposed = NSSize(width:min(size?.width ?? 285,area.width-10),
                                    height:min(size?.height ?? 160,area.height-10))
        panel.setContentSize(windowWillResize(panel,to:proposed))
    }

    func windowDidEndLiveResize(_ notification:Notification) {
        guard !settings else { return }
        UserDefaults.standard.set(NSStringFromSize(panel.frame.size),forKey:"playerSizeCompact")
        UserDefaults.standard.set(NSStringFromPoint(NSPoint(x:panel.frame.minX,y:panel.frame.maxY)),forKey:"playerTop")
    }

    func place(reset:Bool = false) {
        guard !placing, let b = item.button, let bar = b.window, let screen = bar.screen ?? NSScreen.main else { return }
        placing = true
        defer { placing = false }
        let anchor = bar.convertToScreen(b.convert(b.bounds,to:nil))
        let size = panel.frame.size
        var top = NSPoint(x:anchor.midX-size.width/2,y:anchor.minY-5)
        var target = screen
        if reset { UserDefaults.standard.removeObject(forKey:"playerTop") }
        if let saved = UserDefaults.standard.string(forKey:"playerTop") {
            let point = NSPointFromString(saved)
            if let display = NSScreen.screens.first(where: { $0.frame.contains(NSPoint(x:point.x+size.width/2,y:point.y-10)) }) {
                target = display
                top = point
            }
        }
        let area = target.visibleFrame.insetBy(dx:5,dy:5)
        top.x = max(area.minX,min(top.x,area.maxX-size.width))
        top.y = min(area.maxY,max(top.y,area.minY+size.height))
        panel.setFrameTopLeftPoint(top)
    }

    func render() {
        let b = item.button!
        let compact = !playing && paused == 2
        let label = compact || style == 0 || title.isEmpty ? "" : " " + title + (style == 2 && !artist.isEmpty ? " — " + artist : "")
        b.title = label
        updateRecord(visible:cover && !compact)
        b.alphaValue = !playing && paused == 1 ? 0.55 : 1
        b.toolTip = title.isEmpty ? message : [title,artist].joined(separator:" — ")
        item.length = label.isEmpty ? NSStatusItem.squareLength : min(240, b.intrinsicContentSize.width + 8)
    }

    func script(_ body:String) -> NSAppleEventDescriptor? {
        var failure: NSDictionary?
        let result = NSAppleScript(source:"tell application \"/System/Applications/Music.app\"\n" + body + "\nend tell")?.executeAndReturnError(&failure)
        if failure?["NSAppleScriptErrorNumber"] as? Int == -1743 { denied = true }
        return failure == nil ? result : nil
    }

    private var volumeTimer: Timer?

    func adjustVolume(_ value: Double) {
        level = value
        guard volumeTimer == nil else { return }
        // Send only the newest position each tick, including during mouse tracking.
        let timer = Timer(timeInterval: 1.0 / 30, repeats: false) { [weak self] _ in
            self?.flushVolume()
        }
        volumeTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func flushVolume() {
        volumeTimer?.invalidate()
        volumeTimer = nil
        guard let level, running else { return }
        let target = level.rounded()
        guard target != volume else { return }
        _ = script("set sound volume to \(Int(target))")
        if !denied { volume = target }
    }

    private func configureUpdates() {
        updateTimer?.invalidate()
        updateTimer = nil
        guard automaticallyCheckForUpdates else { return }
        // Check on launch, then at most daily during this process. Failed
        // background requests are retried tomorrow rather than on a tight loop.
        if Date().timeIntervalSince(lastUpdateAttempt) >= updateInterval {
            performUpdateCheck(manual:false)
        }
        updateTimer = Timer.scheduledTimer(withTimeInterval:updateInterval,repeats:true) { [weak self] _ in
            self?.performUpdateCheck(manual:false)
        }
    }

    @objc func checkForUpdates() { performUpdateCheck(manual:true) }

    private func performUpdateCheck(manual:Bool) {
        guard !checkingForUpdates else { return }
        checkingForUpdates = true
        lastUpdateAttempt = Date()
        Task { @MainActor [weak self] in
            guard let self else { return }
            defer { self.checkingForUpdates = false }
            do {
                let result = try await ProductionUpdates.lookup(currentVersion:self.appVersion)
                let alert = NSAlert()
                switch result {
                case .available(let version,let page):
                    self.availableRelease = page
                    self.updateStatus = "MusicPlug \(version) is available."
                    alert.messageText = self.updateStatus
                    alert.informativeText = "Homebrew users: run brew update, then brew upgrade --cask 20ArmstrongD/musicplug/musicplug. ZIP users: open the release page, download the ZIP, quit MusicPlug, and replace it in Applications. Music playback will continue in Apple Music."
                    alert.addButton(withTitle:"View Release")
                    alert.addButton(withTitle:"Later")
                case .upToDate:
                    self.availableRelease = nil
                    self.updateStatus = "MusicPlug is up to date."
                    alert.messageText = self.updateStatus
                    alert.informativeText = "Installed version: \(self.appVersion)."
                case .noProductionRelease:
                    self.availableRelease = nil
                    self.updateStatus = "No production release has been published yet."
                    alert.messageText = "No Production Releases Yet"
                    alert.informativeText = self.updateStatus
                }
                if manual || self.availableRelease != nil {
                    NSApp.activate(ignoringOtherApps:true)
                    if alert.runModal() == .alertFirstButtonReturn, let page = self.availableRelease {
                        NSWorkspace.shared.open(page)
                    }
                }
            } catch {
                self.updateStatus = "Couldn’t check for updates. \(error.localizedDescription)"
                if manual {
                    let alert = NSAlert()
                    alert.messageText = "Couldn’t Check for Updates"
                    alert.informativeText = self.updateStatus
                    NSApp.activate(ignoringOtherApps:true)
                    alert.runModal()
                }
            }
        }
    }

    func openMusic() {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier:"com.apple.Music") else {
            musicOpenError = "Apple Music could not be found on this Mac."
            return
        }
        NSWorkspace.shared.openApplication(at:url,configuration:NSWorkspace.OpenConfiguration()) { [weak self] _, error in
            DispatchQueue.main.async {
                self?.musicOpenError = error?.localizedDescription
            }
        }
    }

    func command(_ body:String) {
        guard running else { return }
        _ = script(body)
        refresh()
    }

    func refresh() {
        defer { render() }
        guard running, !denied, let data = script("""
            set t to current track
            set d to 0
            set pos to 0
            try
                set d to duration of t
                set pos to player position
            end try
            return {name of t, artist of t, player state is playing, d, pos, sound volume}
            """), let name = data.atIndex(1)?.stringValue else {
            message = denied ? "Allow MusicPlug in Privacy & Security → Automation" : running ? "Choose a song in Music" : "Open Apple Music"
            title = ""; artist = ""; art = nil; playing = false
            return
        }
        let by = data.atIndex(2)?.stringValue ?? ""
        if name != title || by != artist { art = nil; retry = .distantPast }
        title = name; artist = by
        playing = data.atIndex(3)?.booleanValue ?? false
        duration = data.atIndex(4)?.doubleValue ?? 0
        position = data.atIndex(5)?.doubleValue ?? 0
        volume = data.atIndex(6)?.doubleValue ?? 0
        if art == nil && Date() >= retry {
            retry = Date().addingTimeInterval(10)
            if let bytes = script("return raw data of artwork 1 of current track")?.data {
                art = NSImage(data:bytes)
                art?.size = NSSize(width:19,height:19)
            }
        }
    }
}

struct Panel: View {
    @ObservedObject var p: Player
    func time(_ seconds:Double) -> String {
        String(format:"%d:%02d",Int(seconds)/60,Int(seconds)%60)
    }
    var hideButton: some View {
        Button { p.hidePlayer() } label: {
            Image(systemName:"chevron.up").font(.system(size:13,weight:.semibold))
                .rotationEffect(.degrees(p.chevronAngle))
                .frame(width:24,height:24).contentShape(Rectangle())
        }.buttonStyle(.plain).help("Hide player").accessibilityLabel("Hide player")
    }

    var openMusicButton: some View {
        Button(action:p.openMusic) {
            Image(systemName:"arrow.up.forward.app")
                .font(.system(size:16))
                .frame(width:28,height:28)
        }.buttonStyle(.plain)
            .help("Open Apple Music")
            .accessibilityLabel("Open Apple Music")
    }

    @ViewBuilder
    func miniPlayer(size:CGSize) -> some View {
        let inlineVolume = size.height >= 220
        let spacious = size.height >= 260
        let side = inlineVolume ? min(size.width * 0.36, size.height - 148, 144) : min(80,max(54,size.height-106))
        VStack(spacing:spacious ? 15 : 8) {
            HStack(spacing:10) {
                Group {
                    if p.compactVinyl {
                        Vinyl(image:p.art,playing:p.playing)
                    } else if let image = p.art {
                        Image(nsImage:image).resizable().scaledToFill()
                    } else {
                        Image(systemName:"music.note").font(.title)
                    }
                }.frame(width:side,height:side).clipShape(RoundedRectangle(cornerRadius:10))
                    .contentShape(Rectangle())
                    .onTapGesture { p.compactVinyl.toggle() }
                    .help(p.compactVinyl ? "Show album cover" : "Show spinning vinyl")
                VStack(alignment:.leading,spacing:2) {
                    Text(p.title.isEmpty ? p.message : p.title).font(.system(size:spacious ? 16 : 13,weight:.bold))
                    Text(p.artist).font(.system(size:spacious ? 14 : 12)).foregroundStyle(.secondary)
                }.lineLimit(spacious ? 2 : 1).frame(maxWidth:.infinity,alignment:.leading).help(p.title)
                hideButton
                VStack(spacing:4) {
                    Button { p.settings = true } label: { Image(systemName:"gearshape").frame(width:23,height:23) }.help("Settings")
                        .opacity(p.hideGear && !p.pointerInside ? 0 : 1)
                    if !inlineVolume {
                        Button { p.volumeOpen.toggle() } label: { Image(systemName:"speaker.wave.2.fill").frame(width:23,height:23) }
                            .help("Music volume").popover(isPresented:$p.volumeOpen) {
                                volumeControl.frame(width:180).padding()
                            }
                    }
                }.buttonStyle(.plain).foregroundStyle(.secondary)
            }
            HStack(spacing:7) {
                Text(time(p.seek ?? p.position))
                Slider(value:Binding(get:{min(max(0,p.seek ?? p.position),max(1,p.duration))},set:{p.seek = $0}),
                       in:0...max(1,p.duration),onEditingChanged:{ editing in
                    if !editing, let value = p.seek { p.command("set player position to \(Int(value))"); p.seek = nil }
                }).controlSize(.mini).disabled(p.duration <= 0).accessibilityLabel("Playback position")
                Text("−" + time(max(0,p.duration-(p.seek ?? p.position))))
            }.font(.system(size:10,weight:.medium).monospacedDigit()).foregroundStyle(.secondary).frame(height:20)
            HStack(spacing:23) {
                Button { p.command("previous track") } label: { Image(systemName:"backward.fill").frame(width:38,height:34) }
                Button { p.command("playpause") } label: { Image(systemName:p.playing ? "pause.fill":"play.fill").font(.system(size:27)).frame(width:38,height:34) }
                Button { p.command("next track") } label: { Image(systemName:"forward.fill").frame(width:38,height:34) }
                openMusicButton
            }.font(.system(size:19)).buttonStyle(.plain)
            if inlineVolume {
                volumeControl.controlSize(.small).frame(height:22)
            }
        }.padding(.horizontal,16).frame(maxWidth:440)
    }

    var volumeControl: some View {
                    HStack {
                        Image(systemName:"speaker.fill")
                        Slider(value:Binding(get:{p.level ?? p.volume},set:p.adjustVolume),in:0...100,onEditingChanged:{ editing in
                            if !editing { p.flushVolume(); p.level = nil }
                        }).accessibilityLabel("Music volume")
                        Image(systemName:"speaker.wave.3.fill")
                    }
    }

    var body: some View {
        GeometryReader { geo in
            let compact = Player.usesMiniLayout(geo.size)
            let wide = geo.size.width >= 560 && geo.size.width > geo.size.height * 1.15
            let side = wide ? min(geo.size.height-80,geo.size.width*0.42) :
                min(geo.size.width-52,max(0,geo.size.height-294))
            ZStack {
            if compact && !p.settings && !p.title.isEmpty {
                miniPlayer(size:geo.size)
            } else {
            VStack(spacing:0) {
                ZStack {
                    if p.settings { Text("Settings").font(.headline) }
                    HStack {
                        if !p.settings { Spacer(); openMusicButton }
                        Button { p.settings.toggle() } label: {
                            Image(systemName:p.settings ? "chevron.backward" : "gearshape")
                                .font(.system(size:14,weight:.semibold))
                                .frame(width:28,height:28).background(Color.primary.opacity(0.12),in:Circle())
                        }.buttonStyle(.plain).help(p.settings ? "Back to player" : "Settings")
                            .accessibilityLabel(p.settings ? "Back to player" : "Settings")
                            .opacity(p.settings || !p.hideGear || p.pointerInside ? 1 : 0)
                        if p.settings { Spacer() }
                        hideButton
                    }
                }.padding(.horizontal,14).frame(height:46)
                if p.settings {
                    Divider()
                    ScrollView(.vertical) {
                        preferences.padding(.horizontal,18).padding(.vertical,14)
                    }.scrollIndicators(.visible)
                } else {
                    let stack = wide ? AnyLayout(HStackLayout(spacing:24)) : AnyLayout(VStackLayout(spacing:16))
                    stack {
                        if side >= 68 && !compact {
                            cover.frame(width:side,height:side)
                        }
                        ViewThatFits(in:.vertical) {
                            if !compact { controls(compact:false).fixedSize(horizontal:false,vertical:true) }
                            controls(compact:true).fixedSize(horizontal:false,vertical:true)
                            ScrollView { controls(compact:true) }
                        }.frame(maxWidth:440)
                    }
                    .padding(.horizontal,20).padding(.bottom,compact ? 10 : 16)
                    .frame(maxWidth:.infinity,maxHeight:.infinity)
                }
            }
            }
            }
            .frame(width:geo.size.width,height:geo.size.height)
            .background {
                if #available(macOS 26.0, *), p.theme == .glass {
                    glassBackground
                } else if p.theme == .light || p.theme == .dark {
                    let base = p.theme == .light ? 1 - p.lightShade*0.18 : 0.24 - p.darkShade*0.22
                    Color(white:base).overlay(p.tintColor.opacity(p.tintAmount*0.22))
                        .allowsHitTesting(false)
                } else {
                    ZStack {
                        Color(white:0.12)
                        if let image = p.art {
                            Image(nsImage:image).resizable().scaledToFill()
                                .frame(width:geo.size.width,height:geo.size.height)
                                .clipped().scaleEffect(1.35).blur(radius:48)
                        }
                        LinearGradient(colors:[.black.opacity(0.38),.black.opacity(0.72)],
                                       startPoint:.top,endPoint:.bottom)
                    }.clipped().allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .onHover { p.pointerInside = $0 }
        }.ignoresSafeArea().environment(\.colorScheme,p.theme == .light ? .light : .dark).tint(p.settings ? nil : (p.theme == .light ? Color.black : Color.white))
            .alert("Couldn’t open Apple Music",isPresented:Binding(
                get:{ p.musicOpenError != nil },
                set:{ if !$0 { p.musicOpenError = nil } }
            )) {
                Button("OK",role:.cancel) { p.musicOpenError = nil }
            } message: {
                Text(p.musicOpenError ?? "")
            }
    }

    var cover: some View {
        Vinyl(image:p.art,playing:p.playing)
            .shadow(color:.black.opacity(0.45),radius:12,y:6)
            .accessibilityLabel("Vinyl record")
    }

    func adjustment(_ name:String, _ value:Binding<Double>) -> some View {
        VStack(spacing:3) {
            HStack {
                Text(name)
                Spacer()
                Text(value.wrappedValue,format:.percent.precision(.fractionLength(0)))
                    .monospacedDigit().foregroundStyle(.primary)
            }
            Slider(value:value,in:0...1).tint(Color(nsColor:.controlAccentColor)).accessibilityLabel(name)
        }
    }

    @ViewBuilder var appearanceOptions: some View {
        Picker("Appearance",selection:$p.theme) {
            Text("Album colors").tag(Theme.album)
            if #available(macOS 26.0, *) { Text("Liquid Glass").tag(Theme.glass) }
            Text("Light").tag(Theme.light)
            Text("Dark").tag(Theme.dark)
        }.controlSize(.regular)
        if p.theme == .glass {
            Picker("Material",selection:$p.clearMaterial) {
                Text("Regular").tag(false)
                Text("Clear").tag(true)
            }.pickerStyle(.segmented)
            adjustment("Glass shading",$p.glassDepth)
        } else if p.theme == .light {
            adjustment("Shade",$p.lightShade)
        } else if p.theme == .dark {
            adjustment("Shade",$p.darkShade)
        }
        if p.theme != .album {
            ColorPicker("Tint color",selection:$p.tintColor,supportsOpacity:false)
            adjustment("Tint strength",$p.tintAmount)
            Button("Reset appearance controls") {
                p.tintAmount = 0
                p.themeTint = 0x7389EF
                p.clearMaterial = false
                p.glassDepth = 0.3
                p.lightShade = 0.2
                p.darkShade = 0.5
            }
        }
    }

    @available(macOS 26.0, *)
    var glassBackground: some View {
        let shape = RoundedRectangle(cornerRadius:22,style:.continuous)
        let material: Glass = p.clearMaterial ? .clear : .regular
        let depth = p.clearMaterial ? 0.32 + p.glassDepth*0.53 : p.glassDepth*0.60
        return Color.clear
            .glassEffect(material,in:shape)
            // Keep only the glass active when focus moves to another app.
            .environment(\.appearsActive,true)
            .overlay(shape.fill(Color.black.opacity(depth)))
            .overlay(shape.fill(p.tintColor.opacity(p.tintAmount*0.24)))
            .overlay(shape.fill(Color.black.opacity(p.settings ? 0.18 : 0)))
            .allowsHitTesting(false)
    }

    @AppStorage("expanded.appearance") private var appearanceExpanded = false
    @AppStorage("expanded.player") private var playerExpanded = false
    @AppStorage("expanded.bar") private var barExpanded = false
    @AppStorage("expanded.actions") private var actionsExpanded = false
    @AppStorage("expanded.quick") private var quickExpanded = false
    @AppStorage("expanded.general") private var generalExpanded = false

    private func section<Content:View>(_ name:String, _ icon:String, _ expanded:Binding<Bool>,
                                       @ViewBuilder content: @escaping () -> Content) -> some View {
        DisclosureGroup(isExpanded:expanded) {
            VStack(alignment:.leading,spacing:12) { content() }
                .frame(maxWidth:.infinity,alignment:.leading)
                .padding(.vertical,10)
        } label: {
            Label(name,systemImage:icon).font(.headline).padding(.vertical,5)
        }
    }

    var preferences: some View {
        VStack(alignment:.leading,spacing:7) {
            section("Appearance", "paintpalette", $appearanceExpanded) {
                appearanceOptions
            }
            Divider()
            section("Player window", "macwindow", $playerExpanded) {
                    Picker("Hide animation",selection:$p.hideEffect) {
                        Text("Genie").tag(1)
                        Text("Scale").tag(2)
                        Text("Fade").tag(3)
                        Text("None").tag(0)
                    }
                    Toggle("Show gear only on hover",isOn:$p.hideGear)
                    Toggle("Compact player vinyl",isOn:$p.compactVinyl)
                Button("Compact player") {
                    p.settings = false
                    p.panel.setContentSize(NSSize(width:285,height:160))
                    p.windowDidEndLiveResize(Notification(name:NSWindow.didEndLiveResizeNotification))
                }
                Button("Move below menu bar") { p.settings = false; p.place(reset:true) }
            }
            Divider()
            section("Menu bar icon", "opticaldisc", $barExpanded) {
                Picker("Menu bar icon",selection:Binding(get:{
                    p.cover ? (p.showStylus ? 0 : 1) : 2
                },set:{ choice in
                    if choice != 2 { p.showStylus = choice == 0 }
                    p.cover = choice != 2
                })) {
                    Text("Vinyl + stylus").tag(0)
                    Text("Vinyl").tag(1)
                    Text("Music note").tag(2)
                }
                Toggle("Spin menu bar vinyl",isOn:$p.spinIcon).disabled(!p.cover)
                Picker("Track text",selection:$p.style) {
                    Text("None").tag(0)
                    Text("Title").tag(1)
                    Text("Title and artist").tag(2)
                }
                Picker("Paused",selection:$p.paused) {
                    Text("Keep visible").tag(0)
                    Text("Dim").tag(1)
                    Text("Music note only").tag(2)
                }
            }
            Divider()
            section("Menu bar actions", "cursorarrow.click", $actionsExpanded) {
                Picker("On hover",selection:$p.hoverAction) {
                    Text("Show player").tag(1)
                    Text("Quick menu").tag(2)
                    Text("Nothing").tag(0).disabled(p.clickAction == 0)
                }
                if p.hoverAction != 0 {
                    Picker("Open after",selection:$p.openDelay) {
                        Text("Immediately").tag(0.0)
                        Text("0.35 seconds").tag(0.35)
                        Text("0.5 seconds").tag(0.5)
                        Text("1 second").tag(1.0)
                        Text("2 seconds").tag(2.0)
                    }
                    Picker("Hide after leaving",selection:$p.exitDelay) {
                        Text("Immediately").tag(0.0)
                        Text("0.5 seconds").tag(0.5)
                        Text("1 second").tag(1.0)
                        Text("2 seconds").tag(2.0)
                        Text("3 seconds").tag(3.0)
                        Text("5 seconds").tag(5.0)
                        Text("Never").tag(-1.0)
                    }
                }
                Picker("On click",selection:$p.clickAction) {
                    Text("Show or hide player").tag(1)
                    Text("Quick menu").tag(2)
                    Text("Nothing").tag(0).disabled(p.hoverAction == 0)
                }
                Toggle("Right-click toggles vinyl",isOn:$p.right)
                VStack(alignment:.leading,spacing:5) {
                    Text("Menu bar vinyl shortcut")
                    Picker("Menu bar vinyl shortcut",selection:$p.shortcut) {
                        Text("No shortcut").tag(0)
                        Text("Control + Option + M").tag(1)
                        Text("Control + Option + A").tag(2)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .controlSize(.regular)
                    .frame(maxWidth:.infinity,alignment:.leading)
                }
            }
            Divider()
            section("Quick menu items", "list.bullet", $quickExpanded) {
                Toggle("Show or hide player",isOn:$p.menuPlayer)
                Toggle("Play or pause",isOn:$p.menuPlayback)
                Toggle("Quit MusicPlug",isOn:$p.menuQuit)
                Text("Settings always stays in the quick menu.").font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            section("General", "gearshape", $generalExpanded) {
                Text("MusicPlug \(p.appVersion) (\(p.appBuild))").font(.caption).foregroundStyle(.secondary)
                Button(p.checkingForUpdates ? "Checking…" : "Check for Updates…") { p.checkForUpdates() }
                    .disabled(p.checkingForUpdates)
                Toggle("Check for updates automatically",isOn:$p.automaticallyCheckForUpdates)
                Text(p.updateStatus).font(.caption).foregroundStyle(.secondary)
                Toggle("Launch at login",isOn:Binding(get:{p.login},set:{ enabled in
                    do {
                        if enabled { try SMAppService.mainApp.register() }
                        else { try SMAppService.mainApp.unregister() }
                        p.error = SMAppService.mainApp.status == .requiresApproval ? "Approve in System Settings → Login Items." : ""
                    } catch { p.error = error.localizedDescription }
                    p.login = SMAppService.mainApp.status == .enabled
                }))
            }
            Divider()
            if !p.error.isEmpty { Text(p.error).font(.caption) }
            Button("Quit MusicPlug") { NSApp.terminate(nil) }.padding(.top,4)
        }.toggleStyle(.switch).controlSize(.regular)
    }

    func controls(compact:Bool) -> some View {
        VStack(spacing:compact ? 5 : 12) {
                if p.title.isEmpty {
                    Text(p.message).multilineTextAlignment(.center)
                    if p.denied {
                        Button("Retry") { p.denied = false; p.refresh() }
                    } else {
                        Button("Open Apple Music",action:p.openMusic)
                    }
                } else {
                    VStack(spacing:compact ? 1 : 4) {
                        Text(p.title).font(.system(size:compact ? 15 : 18,weight:.semibold)).lineLimit(compact ? 1 : 2).help(p.title).minimumScaleFactor(0.85)
                        Text(p.artist).font(.system(size:compact ? 12 : 14)).lineLimit(1).foregroundStyle(.secondary)
                    }.multilineTextAlignment(.center)
                    if p.duration > 0 {
                        VStack(spacing:2) {
                            Slider(value:Binding(get:{p.seek ?? p.position},set:{p.seek = $0}), in:0...p.duration,onEditingChanged:{ editing in
                                if !editing, let value = p.seek { p.command("set player position to \(Int(value))"); p.seek = nil }
                            }).accessibilityLabel("Playback position")
                            HStack { Text(time(p.seek ?? p.position)); Spacer(); Text(time(p.duration)) }.font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                    HStack(spacing:30) {
                        Button { p.command("previous track") } label: { Image(systemName:"backward.fill") }
                        Button { p.command("playpause") } label: { Image(systemName:p.playing ? "pause.fill":"play.fill").font(.system(size:compact ? 18 : 25)).frame(width:compact ? 34 : 48,height:compact ? 34 : 48).background(Color.primary.opacity(0.14),in:Circle()) }
                        Button { p.command("next track") } label: { Image(systemName:"forward.fill") }
                    }.buttonStyle(.plain).font(.title2)
                    volumeControl
                }
        }.controlSize(compact ? .small : .regular)
    }
}

@main
struct MusicPlugApplication {
    static func main() {
        let app = NSApplication.shared
        let player = Player()
        app.delegate = player
        withExtendedLifetime(player) { app.run() }
    }
}
