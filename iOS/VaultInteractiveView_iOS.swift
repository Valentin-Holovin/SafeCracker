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
        uiView.isDoorOpenForTurntable = (engine.screen == .playing && engine.phase == .cracked) || engine.screen == .trophies
    }
}

final class InteractiveVaultUIView: SCNView {
    var onRotateDegrees: ((Double) -> Void)?
    var onCenterHubTap: (() -> Void)?
    var onViewReady: ((SCNView) -> Void)?
    var isDoorOpenForTurntable: Bool = false

    private var activeTouch: UITouch?
    private var lastTouchAngle: Double?
    private var lastTouchX: CGFloat = 0
    private var touchStartPoint: CGPoint = .zero
    private var totalDragDistance: CGFloat = 0
    private var didStartInsideHub = false
    private var didWarmUp = false
    private var lifecycleObservers: [NSObjectProtocol] = []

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
                self?.isPlaying = false
            }
        )
        lifecycleObservers.append(
            nc.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
                self?.isPlaying = true
            }
        )
    }

    // MARK: - Direct Single-Finger Circular Dial Tracing & Center Hub Tap

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard activeTouch == nil, let touch = touches.first else { return }
        activeTouch = touch
        let pt = touch.location(in: self)
        touchStartPoint = pt
        lastTouchX = pt.x
        totalDragDistance = 0

        let distFromCenter = hypot(pt.x - bounds.midX, pt.y - bounds.midY)
        didStartInsideHub = distFromCenter <= 54.0
        lastTouchAngle = angleForPoint(pt)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = activeTouch, touches.contains(touch) else { return }
        let pt = touch.location(in: self)
        let movedFromStart = hypot(pt.x - touchStartPoint.x, pt.y - touchStartPoint.y)
        totalDragDistance = max(totalDragDistance, movedFromStart)

        // When vault is open, horizontal drag smoothly spins the 3D treasure diorama!
        if isDoorOpenForTurntable {
            let dx = Double(pt.x - lastTouchX)
            lastTouchX = pt.x
            if abs(dx) > 0.2 {
                onRotateDegrees?(dx * 0.85)
            }
            return
        }

        guard let newAngle = angleForPoint(pt) else { return }
        if let prev = lastTouchAngle {
            let deltaRad = shortestAngleDelta(from: prev, to: newAngle)
            // UIKit Y increases downward -> standard atan2 increases clockwise!
            let clockwiseDeg = deltaRad * (180.0 / .pi)
            if abs(clockwiseDeg) < 38.0 {
                onRotateDegrees?(clockwiseDeg)
            }
        }
        lastTouchAngle = newAngle
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = activeTouch, touches.contains(touch) else { return }
        let wasTap = totalDragDistance < 12.0
        activeTouch = nil
        lastTouchAngle = nil

        if wasTap && didStartInsideHub && !isDoorOpenForTurntable {
            onCenterHubTap?()
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        activeTouch = nil
        lastTouchAngle = nil
    }

    private func angleForPoint(_ pt: CGPoint) -> Double? {
        let dx = Double(pt.x - bounds.midX)
        let dy = Double(pt.y - bounds.midY)
        guard hypot(dx, dy) > 22.0 else { return nil }
        return atan2(dy, dx)
    }

    private func shortestAngleDelta(from a: Double, to b: Double) -> Double {
        var delta = b - a
        while delta > .pi { delta -= 2.0 * .pi }
        while delta < -.pi { delta += 2.0 * .pi }
        return delta
    }
}
