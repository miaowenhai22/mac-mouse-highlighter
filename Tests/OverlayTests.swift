import Cocoa

@main
struct OverlayTests {
    static func verify(_ view: NSView, frame: NSRect, scale: CGFloat) {
        let window = view.window!
        precondition(window.frame == frame)
        precondition(view.frame == NSRect(origin: .zero, size: frame.size))
        precondition(view.bounds == view.frame && !view.isFlipped)
        // Sample just inside the half-open display edges, in logical points.
        let inset = 1 / scale
        for global in [
            NSPoint(x: frame.minX + inset, y: frame.maxY - inset),
            NSPoint(x: frame.midX, y: frame.midY),
            NSPoint(x: frame.maxX - inset, y: frame.minY + inset)
        ] {
            let local = view.convert(window.convertPoint(fromScreen: global), from: nil)
            precondition(local == Geometry.localPoint(global: global, screenOrigin: frame.origin))
            precondition(window.convertPoint(toScreen: view.convert(local, to: nil)) == global)
        }
        print("Passed", frame, "scale", scale)
    }

    final class Probe: AnimationControllerDelegate {
        var ticks = 0
        var lastTick = 0.0
        var elapsed = 0.0
        func animationTick(deltaTime: TimeInterval) {
            precondition(Thread.isMainThread && deltaTime >= 0)
            lastTick = ProcessInfo.processInfo.systemUptime
            ticks += 1
            elapsed += deltaTime
        }
    }

    static func checkTimer() {
        let settings = SettingsManager.shared
        let old = (settings.targetFrameRate, settings.highlightStyle)
        defer { (settings.targetFrameRate, settings.highlightStyle) = old }
        settings.highlightStyle = .circle
        settings.targetFrameRate = 30
        let probe = Probe()
        let driver = AnimationController()
        driver.delegate = probe
        driver.setHasActiveAnimations(true)
        driver.start()
        for fps in [30, 60, 30] {
            settings.targetFrameRate = fps
            // Let pending AppKit work drain and observe the new cadence before sampling.
            let initialTicks = probe.ticks
            let deadline = Date(timeIntervalSinceNow: 3)
            while probe.ticks < initialTicks + 4 && Date() < deadline {
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
            }
            precondition(probe.ticks >= initialTicks + 4)
            // Each delta spans two callbacks, so measure between the same callback boundaries.
            let start = probe.lastTick
            probe.ticks = 0
            probe.elapsed = 0
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 1))
            let seconds = probe.lastTick - start
            let rate = Double(probe.ticks) / seconds
            print("Target", fps, "measured", rate, "elapsed", probe.elapsed, "seconds", seconds, "ticks", probe.ticks)
            fflush(stdout)
            precondition(abs(rate - Double(fps)) < Double(fps) * 0.2)
            precondition(abs(probe.elapsed - seconds) < 0.08)
        }
        driver.notifyActivity()
        driver.setHasActiveAnimations(false)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.7))
        let paused = probe.ticks
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
        precondition(probe.ticks == paused)
        driver.notifyActivity()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
        precondition(probe.ticks > paused)
        driver.stop()
        print("Idle pause and resume passed")
    }

    static func checkRelease(_ controller: OverlayWindowController) {
        for _ in 1...10 {
            weak var window: NSWindow?
            weak var view: HighlightView?
            weak var driver: AnimationController?
            weak var timer: Timer?
            autoreleasepool {
                controller.setupOverlays()
                window = NSApp.windows.first { $0.isVisible && $0.contentView is HighlightView }
                view = window!.contentView as? HighlightView
                driver = Mirror(reflecting: view!).descendant("animationController") as? AnimationController
                timer = Mirror(reflecting: driver!).descendant("timer", "some") as? Timer
                precondition(timer != nil)
                controller.setupOverlays()
            }
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
            precondition(window == nil && view == nil && driver == nil && timer == nil,
                         "Retained window \(window != nil), view \(view != nil), driver \(driver != nil), timer \(timer != nil)")
        }
        print("10 rebuilds released sampled windows, views, animation controllers and timers")
    }

    static func checkRipples() {
        let settings = SettingsManager.shared
        let old = (settings.targetFrameRate, settings.clickEffect, settings.isClickEffectEnabled,
                   settings.effectDuration, settings.highlightStyle)
        defer {
            (settings.targetFrameRate, settings.clickEffect, settings.isClickEffectEnabled,
             settings.effectDuration, settings.highlightStyle) = old
        }
        settings.highlightStyle = .circle
        settings.isClickEffectEnabled = true
        settings.clickEffect = .ripple
        settings.effectDuration = 0.4
        settings.targetFrameRate = 60
        let view = HighlightView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
        func count() -> Int {
            let effects = Mirror(reflecting: view).descendant("activeClickEffects")!
            return Mirror(reflecting: effects).children.count
        }
        for fps in [30, 60, 30] {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.7))
            settings.targetFrameRate = fps
            for _ in 0..<8 {
                view.triggerClickEffect(at: NSPoint(x: 80, y: 60), button: .left)
            }
            precondition(count() == 8)
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.15))
            precondition(count() == 8)
            settings.targetFrameRate = fps == 30 ? 60 : 30
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
            precondition(count() == 0, "Residual click ripples")
        }
        // Reuse the same bitmap so stale pixels survive if draw fails to clear them.
        let bitmap = CGContext(data: nil, width: 320, height: 240, bitsPerComponent: 8,
                               bytesPerRow: 1280, space: CGColorSpaceCreateDeviceRGB(),
                               bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        func hasPixels() -> Bool {
            NSGraphicsContext.saveGraphicsState()
            defer { NSGraphicsContext.restoreGraphicsState() }
            NSGraphicsContext.current = NSGraphicsContext(cgContext: bitmap, flipped: false)
            view.draw(view.bounds)
            return UnsafeRawBufferPointer(start: bitmap.data, count: 1280 * 240).contains { $0 != 0 }
        }
        for _ in 0..<12 {
            view.triggerClickEffect(at: NSPoint(x: 160, y: 120), button: .left)
            precondition(hasPixels())
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        }
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
        precondition(count() == 0 && !hasPixels())
        print("Rapid and continuous clicks cleared state and bitmap")
    }

    static func main() {
        _ = NSApplication.shared
        print("Simulated arrangements and sample scales with a real borderless window")
        let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
        let view = window.contentView!
        for frame in [
            NSRect(x: 0, y: 0, width: 1440, height: 900),
            NSRect(x: -271, y: 900, width: 1920, height: 1080),
            NSRect(x: 0, y: -1080, width: 1920, height: 1080),
            NSRect(x: -1280, y: -180, width: 1280, height: 1024),
            NSRect(x: 1440, y: 80, width: 2560, height: 1440)
        ] {
            window.setFrame(frame, display: false)
            for scale: CGFloat in [1, 2] {
                verify(view, frame: frame, scale: scale)
            }
        }

        // A displaced view cannot be mapped by screen-origin subtraction alone.
        let child = NSView(frame: NSRect(x: 12, y: 23, width: 200, height: 200))
        view.addSubview(child)
        let global = window.convertPoint(toScreen: NSPoint(x: 42, y: 63))
        precondition(child.convert(window.convertPoint(fromScreen: global), from: nil) == NSPoint(x: 30, y: 40))

        print("Actual overlay windows on connected screens before and after simulated notification")
        let controller = OverlayWindowController()
        controller.setupOverlays()
        defer { controller.removeAllOverlays() }
        var missing = 0
        func checkStationaryCursor(_ phase: String) {
            let views = NSApp.windows.filter { $0.isVisible }.compactMap { $0.contentView as? HighlightView }
            precondition(!views.isEmpty && views.count == NSScreen.screens.count)
            let active = views.filter { Mirror(reflecting: $0).descendant("isMouseOnScreen") as? Bool == true }
            if active.count != 1 {
                print("No unique active overlay before movement: \\(phase)")
                missing += 1
            }
        }
        checkStationaryCursor("startup")
        let outside = NSPoint(x: 1e6, y: 1e6)
        for pass in 0...3 {
            if pass > 0 {
                controller.updateMousePosition(outside)
                NotificationCenter.default.post(name: NSApplication.didChangeScreenParametersNotification, object: NSApp)
                checkStationaryCursor("display change")
            }
            let windows = NSApp.windows.filter { $0.isVisible && $0.contentView is HighlightView }
            precondition(windows.count == NSScreen.screens.count)
            // Inspect the actual controller output without exposing private state in production.
            let views = windows.compactMap { $0.contentView as? HighlightView }
            for screen in NSScreen.screens {
                let overlay = windows.first { $0.frame == screen.frame }!
                precondition(overlay.backingScaleFactor == screen.backingScaleFactor)
                verify(overlay.contentView!, frame: screen.frame, scale: screen.backingScaleFactor)
                let target = overlay.contentView as! HighlightView
                let f = screen.frame
                for p in [NSPoint(x: f.midX, y: f.midY),
                          NSPoint(x: f.minX + 1, y: f.maxY - 1),
                          NSPoint(x: f.maxX - 1, y: f.minY + 1)] {
                    controller.updateMousePosition(p)
                    for candidate in views {
                        let state = Mirror(reflecting: candidate)
                        let active = state.descendant("isMouseOnScreen") as? Bool
                        precondition(active == (candidate === target), "Wrong active overlay at \\(p)")
                        if candidate === target {
                            let local = state.descendant("mousePosition") as? NSPoint
                            let expected = target.convert(overlay.convertPoint(fromScreen: p), from: nil)
                            precondition(local == expected, "Incorrect local position at \\(p)")
                        }
                    }
                }
            }
        }
        controller.setHighlightsVisible(false)
        controller.updateMousePosition(outside)
        controller.setHighlightsVisible(true)
        checkStationaryCursor("re-enable")
        // Distinguish stale cursor state from compilation or setup failures.
        if missing > 0 { exit(Int32(40 + missing)) }
        let cursor = NSEvent.mouseLocation
        controller.updateMousePosition(cursor)
        let activeWindow = NSApp.windows.first {
            $0.isVisible && $0.contentView is HighlightView && $0.frame.contains(cursor)
        }!
        let activeView = activeWindow.contentView!
        let position = Mirror(reflecting: activeView).descendant("mousePosition") as! NSPoint
        let actual = activeWindow.convertPoint(toScreen: activeView.convert(position, to: nil))
        precondition(abs(actual.x - cursor.x) <= 0.5 && abs(actual.y - cursor.y) <= 0.5)
        print("Live cursor and overlay", cursor, actual)
        checkRelease(controller)
        controller.removeAllOverlays()
        checkTimer()
        checkRipples()
        print("Stationary cursor and display geometry checks passed")
    }
}
