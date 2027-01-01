import Foundation

#if os(macOS)
import AppKit

/// 100% Mac App Store & App Sandbox compatible haptic engine using public AppKit NSHapticFeedbackManager.
@MainActor
final class HapticEngine {
    private let performer = NSHapticFeedbackManager.defaultPerformer
    private var rumbleTimer: DispatchSourceTimer?
    private var burstGeneration: UInt64 = 0
    private var lastRegularTickTime: CFAbsoluteTime = 0

    /// Starts a continuous ~31 Hz resonant .generic rumble while parked on the exact secret digit.
    func startTargetRumble() {
        stopTargetRumble()
        burstGeneration &+= 1

        performer.perform(.generic, performanceTime: .now)

        let timer = DispatchSource.makeTimerSource(queue: .main)
        timer.schedule(deadline: .now() + .milliseconds(32), repeating: .milliseconds(32), leeway: .milliseconds(2))
        timer.setEventHandler { [weak self] in
            self?.performer.perform(.generic, performanceTime: .now)
        }
        timer.resume()
        rumbleTimer = timer
    }

    /// Immediately halts the continuous target rumble and any pending burst pulses.
    func stopTargetRumble() {
        rumbleTimer?.cancel()
        rumbleTimer = nil
        burstGeneration &+= 1
    }

    /// Short punchy 5-pulse burst when sweeping quickly across the secret digit without stopping.
    func playTargetSweepImpact() {
        stopTargetRumble()
        let gen = burstGeneration
        let delays: [TimeInterval] = [0.000, 0.028, 0.056, 0.086, 0.118]
        for delay in delays {
            if delay == 0 {
                performer.perform(.generic, performanceTime: .now)
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                    guard let self, self.burstGeneration == gen else { return }
                    self.performer.perform(.generic, performanceTime: .now)
                }
            }
        }
    }

    /// Soft, subtle detent click on every regular dial number — noticeably lighter than target rumble.
    func playRegularDialTick() {
        let now = CFAbsoluteTimeGetCurrent()
        guard now - lastRegularTickTime >= 0.036 else { return }
        lastRegularTickTime = now
        performer.perform(.alignment, performanceTime: .default)
    }

    /// Firmer single notch click right next to the secret digit (1 notch away).
    func playApproachTick(distance: Int) {
        lastRegularTickTime = CFAbsoluteTimeGetCurrent()
        if distance <= 1 {
            performer.perform(.levelChange, performanceTime: .now)
        } else {
            performer.perform(.alignment, performanceTime: .now)
        }
    }

    /// Brief decoy double-click for the Endless 'Decoy Pin' modifier (stops immediately, unlike the true continuous rumble).
    func playDecoyTick() {
        lastRegularTickTime = CFAbsoluteTimeGetCurrent()
        let gen = burstGeneration
        performer.perform(.levelChange, performanceTime: .now)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.042) { [weak self] in
            guard let self, self.burstGeneration == gen else { return }
            self.performer.perform(.alignment, performanceTime: .now)
        }
    }

    /// Dry light double-click when spinning in the wrong direction.
    func playWrongDirectionRatchet() {
        performer.perform(.alignment, performanceTime: .now)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.024) { [weak self] in
            self?.performer.perform(.alignment, performanceTime: .now)
        }
    }

    /// Crisp mechanical latch confirmation when a digit is locked in.
    func playPinLocked() {
        stopTargetRumble()
        performer.perform(.generic, performanceTime: .now)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.055) { [weak self] in
            self?.performer.perform(.levelChange, performanceTime: .now)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.105) { [weak self] in
            self?.performer.perform(.generic, performanceTime: .now)
        }
    }

    /// Harsh alarm vibration on wrong lock attempt.
    func playWrongAttempt() {
        stopTargetRumble()
        let offsets: [TimeInterval] = [0.0, 0.050, 0.100, 0.150, 0.200]
        for offset in offsets {
            DispatchQueue.main.asyncAfter(deadline: .now() + offset) { [weak self] in
                self?.performer.perform(.generic, performanceTime: .now)
            }
        }
    }

    /// Heavy mechanical cascade as vault bolts retract and the door swings open.
    func playVaultUnlock() {
        stopTargetRumble()
        let sequence: [(TimeInterval, NSHapticFeedbackManager.FeedbackPattern)] = [
            (0.00, .alignment),
            (0.07, .levelChange),
            (0.14, .generic),
            (0.21, .generic),
            (0.32, .levelChange),
            (0.38, .generic),
            (0.42, .generic),
            (0.46, .generic)
        ]
        for (delay, pattern) in sequence {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.performer.perform(pattern, performanceTime: .now)
            }
        }
    }

    /// Subtle rhythmic heartbeat pulse during the final 5 seconds of a timed vault.
    func playTimerHeartbeat(urgent: Bool) {
        performer.perform(urgent ? .levelChange : .alignment, performanceTime: .now)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) { [weak self] in
            self?.performer.perform(.alignment, performanceTime: .now)
        }
    }

    /// Extra sparkle ripple on 3-star or Boss vault victories.
    func playCelebrationBurst() {
        for (idx, delay) in [0.0, 0.08, 0.17, 0.28].enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.performer.perform(idx == 3 ? .generic : .levelChange, performanceTime: .now)
            }
        }
    }

    /// Subtle UI click for buttons / toggles.
    func playUIClick() {
        performer.perform(.alignment, performanceTime: .now)
    }
}

#else
import CoreHaptics
import UIKit

/// High-precision iPhone Taptic Engine haptic driver built on 100% public CoreHaptics (CHHapticEngine)
/// with pre-compiled retained CHHapticPatternPlayers (zero per-tick allocation & guaranteed playback)
/// and seamless UIImpactFeedbackGenerator fallback on unsupported devices / Simulator.
@MainActor
final class HapticEngine {
    private var engine: CHHapticEngine?
    private var isEngineRunning = false
    private let supportsCoreHaptics: Bool

    // Retained pre-compiled CoreHaptics players (local players would be deallocated before playback!)
    private var regularTickPlayers: [CHHapticPatternPlayer] = []
    private var regularTickSlot = 0
    private var approachNearPlayer: CHHapticPatternPlayer?
    private var approachMidPlayer: CHHapticPatternPlayer?
    private var wrongDirectionPlayer: CHHapticPatternPlayer?
    private var decoyPlayer: CHHapticPatternPlayer?
    private var targetSweepPlayer: CHHapticPatternPlayer?
    private var pinLockedPlayer: CHHapticPatternPlayer?
    private var wrongAttemptPlayer: CHHapticPatternPlayer?
    private var vaultUnlockPlayer: CHHapticPatternPlayer?
    private var heartbeatNormalPlayer: CHHapticPatternPlayer?
    private var heartbeatUrgentPlayer: CHHapticPatternPlayer?
    private var celebrationPlayer: CHHapticPatternPlayer?
    private var rumblePlayer: CHHapticAdvancedPatternPlayer?
    private var isRumbling = false

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let selectionGen = UISelectionFeedbackGenerator()
    private let notificationGen = UINotificationFeedbackGenerator()

    private var fallbackRumbleTimer: DispatchSourceTimer?
    private var lastRegularTickTime: CFAbsoluteTime = 0
    private var lifecycleObservers: [NSObjectProtocol] = []

    init() {
        supportsCoreHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
        setupLifecycleObservers()
        setupCoreHaptics()
    }

    deinit {
        for obs in lifecycleObservers {
            NotificationCenter.default.removeObserver(obs)
        }
    }

    private func setupLifecycleObservers() {
        let nc = NotificationCenter.default
        lifecycleObservers.append(
            nc.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.stopTargetRumble()
                    try? await self.engine?.stop()
                    self.isEngineRunning = false
                }
            }
        )
        lifecycleObservers.append(
            nc.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.restartEngineIfNeeded()
                }
            }
        )
    }

    private func setupCoreHaptics() {
        guard supportsCoreHaptics else { return }
        do {
            let eng = try CHHapticEngine()
            eng.playsHapticsOnly = true
            // Keep haptic engine warm in foreground so dial ticks never suffer cold-start drop-outs.
            eng.isAutoShutdownEnabled = false
            eng.stoppedHandler = { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.isEngineRunning = false
                    self?.isRumbling = false
                }
            }
            eng.resetHandler = { [weak self] in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.isEngineRunning = false
                    self.isRumbling = false
                    self.rebuildPatternsAndStart()
                }
            }
            engine = eng
            rebuildPatternsAndStart()
        } catch {
            engine = nil
            isEngineRunning = false
        }
    }

    private func rebuildPatternsAndStart() {
        guard let eng = engine else { return }
        do {
            try eng.start()
            isEngineRunning = true
            buildAllPlayers(on: eng)
        } catch {
            isEngineRunning = false
        }
    }

    @discardableResult
    private func restartEngineIfNeeded() -> Bool {
        guard supportsCoreHaptics else { return false }
        if engine == nil {
            setupCoreHaptics()
            return isEngineRunning
        }
        guard let eng = engine else { return false }
        if !isEngineRunning {
            do {
                try eng.start()
                isEngineRunning = true
                if regularTickPlayers.isEmpty {
                    buildAllPlayers(on: eng)
                }
            } catch {
                isEngineRunning = false
                return false
            }
        }
        return true
    }

    private func buildAllPlayers(on eng: CHHapticEngine) {
        // 3-slot round-robin pool of crisp, dry, high-sharpness mechanical gear ticks on every regular number
        regularTickPlayers = (0..<3).compactMap { _ in
            makePlayer(on: eng, events: [
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        .init(parameterID: .hapticIntensity, value: 0.48),
                        .init(parameterID: .hapticSharpness, value: 0.86)
                    ],
                    relativeTime: 0.0
                )
            ])
        }

        // Whisper-subtle tension 1 tick away — barely warmer than regular ticks so it doesn't spoil the answer!
        approachNearPlayer = makePlayer(on: eng, events: [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    .init(parameterID: .hapticIntensity, value: 0.54),
                    .init(parameterID: .hapticSharpness, value: 0.70)
                ],
                relativeTime: 0.0
            )
        ])

        approachMidPlayer = makePlayer(on: eng, events: [
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    .init(parameterID: .hapticIntensity, value: 0.50),
                    .init(parameterID: .hapticSharpness, value: 0.80)
                ],
                relativeTime: 0.0
            )
        ])

        // Wrong direction dry double-click ratchet
        wrongDirectionPlayer = makePlayer(on: eng, events: [
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                .init(parameterID: .hapticIntensity, value: 0.52),
                .init(parameterID: .hapticSharpness, value: 0.90)
            ], relativeTime: 0.0),
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                .init(parameterID: .hapticIntensity, value: 0.40),
                .init(parameterID: .hapticSharpness, value: 0.92)
            ], relativeTime: 0.036)
        ])

        // Endless 'Decoy Pin' deceptive hollow notch (sharper double-tap vs the true deep low-pitched gate drop)
        decoyPlayer = makePlayer(on: eng, events: [
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                .init(parameterID: .hapticIntensity, value: 0.66),
                .init(parameterID: .hapticSharpness, value: 0.68)
            ], relativeTime: 0.0),
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                .init(parameterID: .hapticIntensity, value: 0.44),
                .init(parameterID: .hapticSharpness, value: 0.82)
            ], relativeTime: 0.042)
        ])

        // Fast sweep across the secret digit: brief subtle dull bump (easy to overshoot unless you slow down!)
        targetSweepPlayer = makePlayer(on: eng, events: [
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                .init(parameterID: .hapticIntensity, value: 0.64),
                .init(parameterID: .hapticSharpness, value: 0.32)
            ], relativeTime: 0.0)
        ])

        // Pin locked 3-step latch confirmation
        pinLockedPlayer = makePlayer(on: eng, events: [
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                .init(parameterID: .hapticIntensity, value: 0.92),
                .init(parameterID: .hapticSharpness, value: 0.70)
            ], relativeTime: 0.0),
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                .init(parameterID: .hapticIntensity, value: 0.74),
                .init(parameterID: .hapticSharpness, value: 0.85)
            ], relativeTime: 0.065),
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                .init(parameterID: .hapticIntensity, value: 0.96),
                .init(parameterID: .hapticSharpness, value: 0.48)
            ], relativeTime: 0.125)
        ])

        // Wrong attempt 4-pulse alarm
        wrongAttemptPlayer = makePlayer(on: eng, events: [0.0, 0.07, 0.14, 0.21].map { t in
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                .init(parameterID: .hapticIntensity, value: 1.0),
                .init(parameterID: .hapticSharpness, value: 0.92)
            ], relativeTime: t)
        })

        // Vault unlock mechanical bolt cascade
        vaultUnlockPlayer = makePlayer(on: eng, events: [
            CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 0.68), .init(parameterID: .hapticSharpness, value: 0.75)], relativeTime: 0.00),
            CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 0.84), .init(parameterID: .hapticSharpness, value: 0.65)], relativeTime: 0.09),
            CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 0.98), .init(parameterID: .hapticSharpness, value: 0.55)], relativeTime: 0.18),
            CHHapticEvent(eventType: .hapticContinuous, parameters: [.init(parameterID: .hapticIntensity, value: 0.85), .init(parameterID: .hapticSharpness, value: 0.22)], relativeTime: 0.30, duration: 0.36)
        ])

        // Rhythmic lub-dub heartbeat during final 5 seconds of timed vaults (never loud enough to mask dial ticks)
        heartbeatNormalPlayer = makePlayer(on: eng, events: [
            CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 0.34), .init(parameterID: .hapticSharpness, value: 0.18)], relativeTime: 0.00),
            CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 0.24), .init(parameterID: .hapticSharpness, value: 0.14)], relativeTime: 0.12)
        ])

        heartbeatUrgentPlayer = makePlayer(on: eng, events: [
            CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 0.52), .init(parameterID: .hapticSharpness, value: 0.22)], relativeTime: 0.00),
            CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 0.36), .init(parameterID: .hapticSharpness, value: 0.16)], relativeTime: 0.105)
        ])

        // Sparkling celebration cascade for 3-star & Boss victories
        celebrationPlayer = makePlayer(on: eng, events: [
            CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 0.55), .init(parameterID: .hapticSharpness, value: 0.82)], relativeTime: 0.00),
            CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 0.72), .init(parameterID: .hapticSharpness, value: 0.72)], relativeTime: 0.07),
            CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 0.90), .init(parameterID: .hapticSharpness, value: 0.58)], relativeTime: 0.15),
            CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: 0.60), .init(parameterID: .hapticSharpness, value: 0.90)], relativeTime: 0.26)
        ])

        // Authentic mechanical safe gate drop on the exact secret digit:
        // ONE-SHOT deep, heavy low-pitched tumbler clunk + tiny 55ms settle (no endless loud phone buzzer!).
        let gateDropEvents: [CHHapticEvent] = [
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                .init(parameterID: .hapticIntensity, value: 0.82),
                .init(parameterID: .hapticSharpness, value: 0.16)
            ], relativeTime: 0.0),
            CHHapticEvent(eventType: .hapticContinuous, parameters: [
                .init(parameterID: .hapticIntensity, value: 0.30),
                .init(parameterID: .hapticSharpness, value: 0.12)
            ], relativeTime: 0.008, duration: 0.055)
        ]
        if let pattern = try? CHHapticPattern(events: gateDropEvents, parameters: []),
           let advPlayer = try? eng.makeAdvancedPlayer(with: pattern) {
            advPlayer.loopEnabled = false
            rumblePlayer = advPlayer
        }
    }

    private func makePlayer(on eng: CHHapticEngine, events: [CHHapticEvent]) -> CHHapticPatternPlayer? {
        guard let pattern = try? CHHapticPattern(events: events, parameters: []) else { return nil }
        return try? eng.makePlayer(with: pattern)
    }

    @discardableResult
    private func fire(_ playerProvider: () -> CHHapticPatternPlayer?) -> Bool {
        guard restartEngineIfNeeded(), let player = playerProvider() else { return false }
        do {
            try player.start(atTime: CHHapticTimeImmediate)
            return true
        } catch {
            // Engine may have been interrupted by system audio/Siri — rebuild and retry once
            isEngineRunning = false
            rebuildPatternsAndStart()
            if isEngineRunning, let fresh = playerProvider() {
                do {
                    try fresh.start(atTime: CHHapticTimeImmediate)
                    return true
                } catch {
                    return false
                }
            }
            return false
        }
    }

    /// Deep, unmistakable continuous resonant lock-drop vibration while parked on the exact secret digit!
    func startTargetRumble() {
        stopTargetRumble()

        if restartEngineIfNeeded(), let player = rumblePlayer {
            do {
                try player.start(atTime: CHHapticTimeImmediate)
                isRumbling = true
                return
            } catch {
                isEngineRunning = false
                rebuildPatternsAndStart()
                if isEngineRunning, let fresh = rumblePlayer {
                    do {
                        try fresh.start(atTime: CHHapticTimeImmediate)
                        isRumbling = true
                        return
                    } catch {}
                }
            }
        }

        // Fallback on non-CoreHaptics hardware: single deep weighty impact (no endless buzzer)
        heavyImpact.prepare()
        heavyImpact.impactOccurred(intensity: 0.90)
    }

    func stopTargetRumble() {
        if isRumbling {
            try? rumblePlayer?.stop(atTime: CHHapticTimeImmediate)
            isRumbling = false
        }
        fallbackRumbleTimer?.cancel()
        fallbackRumbleTimer = nil
    }

    /// Punchy unmistakable thump when flicking quickly across the secret digit without stopping.
    func playTargetSweepImpact() {
        stopTargetRumble()
        if fire({ self.targetSweepPlayer }) { return }
        heavyImpact.prepare()
        heavyImpact.impactOccurred(intensity: 1.0)
    }

    /// Crisp mechanical gear-tooth detent on every regular dial number — clearly felt, yet much lighter than target rumble!
    func playRegularDialTick() {
        let now = CFAbsoluteTimeGetCurrent()
        guard now - lastRegularTickTime >= 0.024 else { return }
        lastRegularTickTime = now

        if fire({
            guard !self.regularTickPlayers.isEmpty else { return nil }
            let player = self.regularTickPlayers[self.regularTickSlot]
            self.regularTickSlot = (self.regularTickSlot + 1) % self.regularTickPlayers.count
            return player
        }) { return }

        lightImpact.prepare()
        lightImpact.impactOccurred(intensity: 0.65)
    }

    /// Firmer warning notch 1 tick away from the secret digit.
    func playApproachTick(distance: Int) {
        lastRegularTickTime = CFAbsoluteTimeGetCurrent()
        if fire({ distance <= 1 ? self.approachNearPlayer : self.approachMidPlayer }) { return }
        mediumImpact.prepare()
        mediumImpact.impactOccurred(intensity: distance <= 1 ? 0.85 : 0.65)
    }

    /// Short deceptive double-click for Endless 'Decoy Pin' modifier (stops quickly unlike true continuous rumble).
    func playDecoyTick() {
        lastRegularTickTime = CFAbsoluteTimeGetCurrent()
        if fire({ self.decoyPlayer }) { return }
        mediumImpact.prepare()
        mediumImpact.impactOccurred(intensity: 0.72)
    }

    func playWrongDirectionRatchet() {
        if fire({ self.wrongDirectionPlayer }) { return }
        lightImpact.prepare()
        lightImpact.impactOccurred(intensity: 0.70)
    }

    func playPinLocked() {
        stopTargetRumble()
        if fire({ self.pinLockedPlayer }) { return }
        notificationGen.notificationOccurred(.success)
    }

    func playWrongAttempt() {
        stopTargetRumble()
        if fire({ self.wrongAttemptPlayer }) { return }
        notificationGen.notificationOccurred(.error)
    }

    func playVaultUnlock() {
        stopTargetRumble()
        if fire({ self.vaultUnlockPlayer }) { return }
        notificationGen.notificationOccurred(.success)
    }

    func playTimerHeartbeat(urgent: Bool) {
        if fire({ urgent ? self.heartbeatUrgentPlayer : self.heartbeatNormalPlayer }) { return }
        lightImpact.prepare()
        lightImpact.impactOccurred(intensity: urgent ? 0.58 : 0.38)
    }

    func playCelebrationBurst() {
        if fire({ self.celebrationPlayer }) { return }
        notificationGen.notificationOccurred(.success)
    }

    func playUIClick() {
        selectionGen.selectionChanged()
    }
}
#endif
