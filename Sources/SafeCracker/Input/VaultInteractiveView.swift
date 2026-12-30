import AppKit
import SceneKit
import SwiftUI

struct VaultInteractiveView: NSViewRepresentable {
    @ObservedObject var engine: SafeGameEngine

    func makeNSView(context: Context) -> InteractiveVaultSCNView {
        let view = InteractiveVaultSCNView(frame: .zero)
        view.scene = engine.sceneController.scene
        view.backgroundColor = .clear
        // 2x MSAA on 2x Retina provides razor-sharp edges at half the GPU fragment bandwidth of 4x MSAA!
        view.antialiasingMode = .multisampling2X
        view.autoenablesDefaultLighting = false
        view.allowsCameraControl = false
        view.isPlaying = true
        view.loops = true
        view.preferredFramesPerSecond = 60

        view.onRotateDegrees = { [weak engine] degrees in
            engine?.rotateDial(byDegrees: degrees)
        }
        view.onForcePressure = { [weak engine] pressure in
            engine?.updateForcePressure(pressure)
        }
        view.onLockAttempt = { [weak engine] in
            engine?.attemptLock()
        }
        view.onNudgeTicks = { [weak engine] ticks in
            engine?.nudgeByTicks(ticks)
        }
        view.onViewReady = { [weak engine] scnView in
            engine?.sceneController.prepareGPUResources(on: scnView)
        }
        return view
    }

    func updateNSView(_ nsView: InteractiveVaultSCNView, context: Context) {
        // Keep focus ready when playing so Space / arrows / Force Touch work immediately
        if engine.screen == .playing, engine.phase == .playing, !engine.showHowToPlay, !engine.showSettings,
           let window = nsView.window, window.firstResponder !== nsView {
            window.makeFirstResponder(nsView)
        }
    }
}

final class InteractiveVaultSCNView: SCNView {
    var onRotateDegrees: ((Double) -> Void)?
    var onForcePressure: ((Double) -> Void)?
    var onLockAttempt: (() -> Void)?
    var onNudgeTicks: ((Int) -> Void)?
    var onViewReady: ((SCNView) -> Void)?

    // Trackpad indirect touch state
    private var activeTouchID: AnyHashable?
    private var lastTouchAngle: Double?

    // Mouse circular drag state
    private var isMouseDragging = false
    private var lastMouseAngle: Double?
    private var mouseDownPoint: CGPoint = .zero
    private var totalMouseDragDistance: CGFloat = 0

    // Force Touch state & anti-slip lock
    private var lastPressureStage: Int = 0
    private var isPressingToLock = false
    private var triggeredForceLockInCurrentPress = false
    private var windowObservers: [NSObjectProtocol] = []

    override init(frame frameRect: NSRect, options: [String: Any]? = nil) {
        super.init(frame: frameRect, options: options)
        configureInput()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configureInput()
    }

    deinit {
        for obs in windowObservers {
            NotificationCenter.default.removeObserver(obs)
        }
    }

    private func configureInput() {
        allowedTouchTypes = [.indirect]
        wantsRestingTouches = false
        pressureConfiguration = NSPressureConfiguration(pressureBehavior: .primaryDeepClick)
    }

    override var acceptsFirstResponder: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
        setupPauseObservers()
        if window != nil {
            onViewReady?(self)
        }
    }

    /// Pauses Metal 60 FPS rendering automatically when minimized or hidden (0% background GPU usage).
    private func setupPauseObservers() {
        for obs in windowObservers {
            NotificationCenter.default.removeObserver(obs)
        }
        windowObservers.removeAll()

        let nc = NotificationCenter.default
        if let win = window {
            windowObservers.append(nc.addObserver(forName: NSWindow.didMiniaturizeNotification, object: win, queue: .main) { [weak self] _ in
                self?.isPlaying = false
            })
            windowObservers.append(nc.addObserver(forName: NSWindow.didDeminiaturizeNotification, object: win, queue: .main) { [weak self] _ in
                self?.isPlaying = true
            })
        }
        windowObservers.append(nc.addObserver(forName: NSApplication.didHideNotification, object: nil, queue: .main) { [weak self] _ in
            self?.isPlaying = false
        })
        windowObservers.append(nc.addObserver(forName: NSApplication.didUnhideNotification, object: nil, queue: .main) { [weak self] _ in
            self?.isPlaying = true
        })
    }

    // Prevent Force Touch from popping up macOS Dictionary / Quick Look
    override func quickLook(with event: NSEvent) {}

    // MARK: - Indirect Trackpad Circular Tracing (NSTouch)

    override func touchesBegan(with event: NSEvent) {
        let touches = event.touches(matching: .touching, in: self)
        guard touches.count == 1, let touch = touches.first else {
            activeTouchID = nil
            lastTouchAngle = nil
            return
        }
        activeTouchID = touch.identity as? AnyHashable
        lastTouchAngle = angleForTrackpadPosition(touch.normalizedPosition)
    }

    override func touchesMoved(with event: NSEvent) {
        // Freeze rotation while pressing down to Force Click or while mouse-dragging
        guard !isMouseDragging, !isPressingToLock else { return }

        let touches = event.touches(matching: .touching, in: self)
        // If 2+ fingers are touching, let scrollWheel handle it cleanly
        guard touches.count == 1, let touch = touches.first else {
            lastTouchAngle = nil
            return
        }

        let currentID = touch.identity as? AnyHashable
        if activeTouchID != currentID {
            activeTouchID = currentID
            lastTouchAngle = angleForTrackpadPosition(touch.normalizedPosition)
            return
        }

        guard let newAngle = angleForTrackpadPosition(touch.normalizedPosition) else {
            return
        }
        if let prevAngle = lastTouchAngle {
            let deltaRad = shortestAngleDelta(from: prevAngle, to: newAngle)
            // Clockwise on trackpad decreases standard math angle -> invert sign
            let clockwiseDeg = -deltaRad * (180.0 / .pi)
            if abs(clockwiseDeg) < 35.0 {
                onRotateDegrees?(clockwiseDeg)
            }
        }
        lastTouchAngle = newAngle
    }

    override func touchesEnded(with event: NSEvent) {
        let remaining = event.touches(matching: .touching, in: self)
        if remaining.isEmpty {
            activeTouchID = nil
            lastTouchAngle = nil
        }
    }

    override func touchesCancelled(with event: NSEvent) {
        activeTouchID = nil
        lastTouchAngle = nil
    }

    private func angleForTrackpadPosition(_ pos: NSPoint) -> Double? {
        // Aspect-corrected relative vector from center of physical MacBook trackpad
        let dx = Double(pos.x - 0.5) * 1.45
        let dy = Double(pos.y - 0.5)
        let radius = hypot(dx, dy)
        // Avoid erratic angle jumps right at the center singularity
        guard radius > 0.065 else { return nil }
        return atan2(dy, dx)
    }

    // MARK: - Mouse / Trackpad Click-Drag & Force Touch

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        let pt = convert(event.locationInWindow, from: nil)
        isMouseDragging = true
        mouseDownPoint = pt
        totalMouseDragDistance = 0
        triggeredForceLockInCurrentPress = false
        lastMouseAngle = angleForViewPoint(pt)
    }

    override func mouseDragged(with event: NSEvent) {
        // Freeze rotation once user pushes firmly toward Force Click so fingertip squish never slips off the pin
        guard !isPressingToLock else { return }

        let pt = convert(event.locationInWindow, from: nil)
        let stepDist = hypot(pt.x - mouseDownPoint.x, pt.y - mouseDownPoint.y)
        totalMouseDragDistance = max(totalMouseDragDistance, stepDist)

        if let newAngle = angleForViewPoint(pt) {
            if let prev = lastMouseAngle {
                let deltaRad = shortestAngleDelta(from: prev, to: newAngle)
                let clockwiseDeg = -deltaRad * (180.0 / .pi)
                if abs(clockwiseDeg) < 40.0 {
                    onRotateDegrees?(clockwiseDeg)
                }
            }
            lastMouseAngle = newAngle
        }
    }

    override func mouseUp(with event: NSEvent) {
        let wasSimpleClick = totalMouseDragDistance < 7.0
        isMouseDragging = false
        isPressingToLock = false
        lastMouseAngle = nil
        onForcePressure?(0.0)
        lastPressureStage = 0

        if wasSimpleClick && !triggeredForceLockInCurrentPress {
            onLockAttempt?()
        }
        triggeredForceLockInCurrentPress = false
    }

    override func pressureChange(with event: NSEvent) {
        let stage = event.stage
        let pressure = Double(event.pressure)

        // Freeze dial rotation once pressing down firmly toward Force Click
        isPressingToLock = (stage >= 2) || (stage == 1 && pressure > 0.30)

        // Smoothly map stage 1 (0..0.55) and stage 2 (0.55..1.0) for visual 3D hub depression
        let normalized: Double
        if stage <= 0 {
            normalized = 0.0
        } else if stage == 1 {
            normalized = min(0.55, pressure * 0.55)
        } else {
            normalized = 0.55 + min(0.45, pressure * 0.45)
        }
        onForcePressure?(normalized)

        // Deep press (Force Click stage 2) locks the pin even while holding a circular drag!
        if stage >= 2 && lastPressureStage < 2 {
            triggeredForceLockInCurrentPress = true
            onLockAttempt?()
        }
        lastPressureStage = stage
    }

    // MARK: - Two-Finger Scroll Wheel Fallback (Stationary Cursor Precision!)

    override func scrollWheel(with event: NSEvent) {
        let dx = Double(event.scrollingDeltaX)
        let dy = Double(event.scrollingDeltaY)
        let dominant = abs(dx) > abs(dy) ? -dx : dy
        let scale = event.hasPreciseScrollingDeltas ? 0.42 : 3.6
        let deltaDeg = dominant * scale
        if abs(deltaDeg) > 0.05 {
            onRotateDegrees?(deltaDeg)
        }
    }

    // MARK: - Keyboard Controls (Space / Return / Arrow Keys)

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 49, 36, 76: // Space, Return, Enter
            onForcePressure?(0.85)
            onLockAttempt?()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
                self?.onForcePressure?(0.0)
            }
        case 123: // Left arrow -> counter-clockwise 1 tick
            onNudgeTicks?(-1)
        case 124: // Right arrow -> clockwise 1 tick
            onNudgeTicks?(1)
        default:
            super.keyDown(with: event)
        }
    }

    // MARK: - Geometry Helpers

    private func angleForViewPoint(_ pt: CGPoint) -> Double? {
        let cx = bounds.midX
        let cy = bounds.midY
        let dx = Double(pt.x - cx)
        let dy = Double(pt.y - cy)
        guard hypot(dx, dy) > 18.0 else { return nil }
        return atan2(dy, dx)
    }

    private func shortestAngleDelta(from a: Double, to b: Double) -> Double {
        var delta = b - a
        while delta > .pi { delta -= 2.0 * .pi }
        while delta < -.pi { delta += 2.0 * .pi }
        return delta
    }
}
