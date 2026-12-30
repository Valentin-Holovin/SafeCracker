import AppKit
import Foundation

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

        // Immediate crisp impact hit on entry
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
        // Keep fast flicks crisp without blurring into a continuous buzz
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

    /// Subtle UI click for buttons / toggles.
    func playUIClick() {
        performer.perform(.alignment, performanceTime: .now)
    }
}
