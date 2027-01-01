import SceneKit
import SwiftUI
import UIKit

struct VaultInteractiveView_iOS: UIViewRepresentable {
    @ObservedObject var engine: SafeGameEngine

    func makeUIView(context: Context) -> InteractiveVaultUIView {
        let view = InteractiveVaultUIView(frame: .zero)
        view.scene = engine.sceneController.scene
        view.backgroundColor = .clear
        view.isOpaque = false
        // 2x MSAA on 3x Super Retina delivers razor-sharp low-poly edges at locked 60 FPS!
        view.antialiasingMode = .multisampling2X
        view.autoenablesDefaultLighting = false
        view.allowsCameraControl = false
        view.isPlaying = true
        view.loops = true
        view.preferredFramesPerSecond = 60

        view.onRotateDegrees = { [weak engine] degrees in
            engine?.rotateDial(byDegrees: degrees)
        }
        view.onCenterHubTap = { [weak engine] in
            guard let engine, engine.screen == .playing, engine.phase == .playing else { return }
            engine.updateForcePressure(0.85)
            engine.attemptLock()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) { [weak engine] in
                engine?.updateForcePressure(0.0)
            }
        }
        view.onViewReady = { [weak engine] scnView in
            engine?.sceneController.prepareGPUResources(on: scnView)
        }
        return view
    }

    func updateUIView(_ uiView: InteractiveVaultUIView, context: Context) {
        uiView.isDoorOpenForTurntable =
            (engine.screen == .playing && engine.phase == .cracked) ||
            (engine.screen == .trophies && engine.showcaseTab == .trophies)
    }
}

final class InteractiveVaultUIView: SCNView {
    var onRotateDegrees: ((Double) -> Void)?
    var onCenterHubTap: (() -> Void)?
    var onViewReady: ((SCNView) -> Void)?
    var isDoorOpenForTurntable: Bool = false

    // Weak reference prevents stale/reused UITouch state across lift & re-touch cycles!
    private weak var activeTouch: UITouch?
    private var lastTouchAngle: Double?
    private var lastTouchPoint: CGPoint?
    private var lastMoveTimestamp: TimeInterval = 0
    private var lastTouchX: CGFloat = 0
    private var touchStartPoint: CGPoint = .zero
    private var totalDragDistance: CGFloat = 0
    private var hasEngagedRotation = false
    private var didStartInsideHub = false
    private var didWarmUp = false
    private var lifecycleObservers: [NSObjectProtocol] = []

    // Touch-stabilization tuning (eliminates thumb landing/lift-off & center-cross jumps)
    private let rotationSlopPoints: CGFloat = 8.5
    private let minDialRadiusPoints: CGFloat = 34.0
    private let maxSingleFrameLinearJump: CGFloat = 42.0
    private let maxSingleFrameAngleDeg: Double = 18.0
    private let maxContinuousFrameGap: TimeInterval = 0.12

    override init(frame: CGRect, options: [String: Any]? = nil) {
        super.init(frame: frame, options: options)
        isMultipleTouchEnabled = false
        setupLifecycleObservers()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        isMultipleTouchEnabled = false
        setupLifecycleObservers()
    }

    deinit {
        for obs in lifecycleObservers {
            NotificationCenter.default.removeObserver(obs)
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil && !didWarmUp {
            didWarmUp = true
            onViewReady?(self)
        }
    }

    private func setupLifecycleObservers() {
        let nc = NotificationCenter.default
        lifecycleObservers.append(
            nc.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
                self?.resetTouchState()
                self?.isPlaying = false
            }
        )
        lifecycleObservers.append(
            nc.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
                self?.resetTouchState()
                self?.isPlaying = true
            }
        )
    }

    private func resetTouchState() {
        activeTouch = nil
        lastTouchAngle = nil
        lastTouchPoint = nil
        lastMoveTimestamp = 0
        totalDragDistance = 0
        hasEngagedRotation = false
        didStartInsideHub = false
    }

    // MARK: - Direct Single-Finger Circular Dial Tracing & Center Hub Tap

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        // Always start every new finger contact with a clean slate — zero carry-over from prior touch!
        resetTouchState()
        activeTouch = touch
        let pt = touch.location(in: self)
        touchStartPoint = pt
        lastTouchPoint = pt
        lastTouchX = pt.x
        lastMoveTimestamp = touch.timestamp

        let distFromCenter = hypot(pt.x - bounds.midX, pt.y - bounds.midY)
        didStartInsideHub = distFromCenter <= 54.0
        // Do NOT anchor lastTouchAngle until the finger intentionally moves past rotationSlopPoints!
        lastTouchAngle = nil
        hasEngagedRotation = false
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = activeTouch, touches.contains(touch) else { return }
        let pt = touch.location(in: self)
        let movedFromStart = hypot(pt.x - touchStartPoint.x, pt.y - touchStartPoint.y)
        totalDragDistance = max(totalDragDistance, movedFromStart)

        let nowTs = touch.timestamp
        let frameGap = (lastMoveTimestamp > 0) ? (nowTs - lastMoveTimestamp) : 0
        let linearJump = lastTouchPoint.map { hypot(pt.x - $0.x, pt.y - $0.y) } ?? 0

        // When vault is open, horizontal drag smoothly spins the 3D treasure diorama!
        if isDoorOpenForTurntable {
            if frameGap > maxContinuousFrameGap || linearJump > maxSingleFrameLinearJump {
                lastTouchX = pt.x
                lastTouchPoint = pt
                lastMoveTimestamp = nowTs
                return
            }
            let dx = Double(pt.x - lastTouchX)
            lastTouchX = pt.x
            lastTouchPoint = pt
            lastMoveTimestamp = nowTs
            if abs(dx) > 0.2 {
                onRotateDegrees?(dx * 0.85)
            }
            return
        }

        // Wait until the user intentionally drags past the touch-down stabilization slop
        // (eliminates thumb-flattening & re-touch jumps completely!).
        if !hasEngagedRotation {
            lastTouchPoint = pt
            lastMoveTimestamp = nowTs
            guard movedFromStart >= rotationSlopPoints, let anchorAngle = angleForPoint(pt) else {
                return
            }
            hasEngagedRotation = true
            lastTouchAngle = anchorAngle
            return
        }

        // Entering the inner center dead-zone clears the angle anchor so exiting never causes a jump!
        guard let newAngle = angleForPoint(pt) else {
            lastTouchAngle = nil
            lastTouchPoint = pt
            lastMoveTimestamp = nowTs
            return
        }

        // Re-anchor cleanly on frame pauses or sudden capacitive teleport spikes without rotating the dial!
        if frameGap > maxContinuousFrameGap || linearJump > maxSingleFrameLinearJump {
            lastTouchAngle = newAngle
            lastTouchPoint = pt
            lastMoveTimestamp = nowTs
            return
        }

        if let prev = lastTouchAngle {
            let deltaRad = shortestAngleDelta(from: prev, to: newAngle)
            // UIKit Y increases downward -> standard atan2 increases clockwise!
            let clockwiseDeg = deltaRad * (180.0 / .pi)
            if abs(clockwiseDeg) < maxSingleFrameAngleDeg {
                onRotateDegrees?(clockwiseDeg)
            }
        }
        lastTouchAngle = newAngle
        lastTouchPoint = pt
        lastMoveTimestamp = nowTs
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        let shouldHandle = activeTouch.map { touches.contains($0) || $0.phase == .ended || $0.phase == .cancelled } ?? true
        guard shouldHandle else { return }

        let wasTap = !hasEngagedRotation && totalDragDistance < 12.0
        let startedInHub = didStartInsideHub
        resetTouchState()

        if wasTap && startedInHub && !isDoorOpenForTurntable {
            onCenterHubTap?()
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        resetTouchState()
    }

    private func angleForPoint(_ pt: CGPoint) -> Double? {
        let dx = Double(pt.x - bounds.midX)
        let dy = Double(pt.y - bounds.midY)
        guard hypot(dx, dy) >= Double(minDialRadiusPoints) else { return nil }
        return atan2(dy, dx)
    }

    private func shortestAngleDelta(from a: Double, to b: Double) -> Double {
        var delta = b - a
        while delta > .pi { delta -= 2.0 * .pi }
        while delta < -.pi { delta += 2.0 * .pi }
        return delta
    }
}
