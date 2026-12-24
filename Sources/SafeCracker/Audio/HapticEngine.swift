import AppKit
import Foundation

@MainActor
final class HapticEngine {
    private let performer = NSHapticFeedbackManager.defaultPerformer

    /// Crisp single mechanical dial tick
    func playDialTick() {
        performer.perform(.alignment, performanceTime: .now)
    }

    /// Slightly heavier tick when approaching the target in Easy mode
    func playWarmTick() {
        performer.perform(.levelChange, performanceTime: .now)
    }

    /// Distinct heavy double-thud when passing over the secret tumbler number
    func playTargetPinDrop() {
        performer.perform(.generic, performanceTime: .now)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.036) { [weak self] in
            self?.performer.perform(.generic, performanceTime: .now)
        }
    }

    /// Crisp mechanical latch when a digit is locked in
    func playPinLocked() {
        performer.perform(.generic, performanceTime: .now)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.048) { [weak self] in
            self?.performer.perform(.levelChange, performanceTime: .now)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.092) { [weak self] in
            self?.performer.perform(.alignment, performanceTime: .now)
        }
    }

    /// Harsh alarm vibration on wrong lock attempt
    func playWrongAttempt() {
        let offsets: [TimeInterval] = [0.0, 0.055, 0.115, 0.175]
        for offset in offsets {
            DispatchQueue.main.asyncAfter(deadline: .now() + offset) { [weak self] in
                self?.performer.perform(.generic, performanceTime: .now)
            }
        }
    }

    /// Heavy mechanical cascade as vault bolts retract and the door swings open
    func playVaultUnlock() {
        let sequence: [(TimeInterval, NSHapticFeedbackManager.FeedbackPattern)] = [
            (0.00, .alignment),
            (0.08, .levelChange),
            (0.16, .generic),
            (0.26, .generic),
            (0.42, .levelChange),
            (0.50, .generic),
            (0.56, .generic)
        ]
        for (delay, pattern) in sequence {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.performer.perform(pattern, performanceTime: .now)
            }
        }
    }

    /// Subtle UI click for buttons / toggles
    func playUIClick() {
        performer.perform(.alignment, performanceTime: .now)
    }
}
