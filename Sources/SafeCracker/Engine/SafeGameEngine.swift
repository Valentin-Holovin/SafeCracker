import Combine
import Foundation
import SwiftUI

@MainActor
final class SafeGameEngine: ObservableObject {
    @Published var phase: GamePhase = .playing
    @Published var dialAngleDegrees: Double = 0.0
    @Published var currentTick: Int = 0
    @Published var combination: [Int] = []
    @Published var directions: [TurnDirection] = []
    @Published var lockedCount: Int = 0
    @Published var attemptsLeft: Int = VaultConfig.maxAttempts
    @Published var elapsedTime: TimeInterval = 0.0
    @Published var forcePressure: Double = 0.0
    @Published var isBlindMode: Bool = false
    @Published var isMuted: Bool = false {
        didSet { sound.isMuted = isMuted }
    }
    @Published var isPinnedOnTop: Bool = false
    @Published var flash: FeedbackFlash = .none
    @Published var wrongDirectionWarning: Bool = false
    @Published var currentLoot: LootItem = .goldenDuck
    @Published var bestTime: TimeInterval?
    @Published var vaultsCracked: Int = 0

    let sceneController = VaultSceneController()
    private let haptics = HapticEngine()
    private let sound = SoundEngine()

    private var timer: Timer?
    private var timerStarted = false
    private var lastTickTime: Date = .distantPast
    private var wrongWayTicks: Int = 0
    private var passedTargetInCorrectDir: Bool = false

    private let bestTimeKey = "SafeCracker.bestTime99.v1"
    private let vaultsCrackedKey = "SafeCracker.vaultsCracked.v1"

    init() {
        loadStats()
        startNewVault(animatedDoorClose: false)
    }

    var activeDirection: TurnDirection {
        guard lockedCount < directions.count else { return .clockwise }
        return directions[lockedCount]
    }

    var activeTarget: Int? {
        guard lockedCount < combination.count else { return nil }
        return combination[lockedCount]
    }

    // MARK: - Vault Lifecycle

    func startNewVault(animatedDoorClose: Bool = true) {
        stopTimer()
        timerStarted = false
        elapsedTime = 0.0
        phase = .playing
        lockedCount = 0
        attemptsLeft = VaultConfig.maxAttempts
        wrongDirectionWarning = false
        wrongWayTicks = 0
        passedTargetInCorrectDir = false
        flash = .none
        forcePressure = 0.0

        // Generate 3 well-spaced secret numbers from 0 to 99 (R -> L -> R)
        let count = VaultConfig.pinCount
        let ticks = VaultConfig.tickCount
        var combo: [Int] = []
        var dirs: [TurnDirection] = []

        for idx in 0..<count {
            let dir: TurnDirection = (idx % 2 == 0) ? .clockwise : .counterClockwise
            dirs.append(dir)

            var candidate = Int.random(in: 0..<ticks)
            var tries = 0
            while tries < 40 {
                let prev = combo.last ?? currentTick
                let dist = circularDistance(from: prev, to: candidate, total: ticks)
                if dist >= 14 && !combo.contains(candidate) {
                    break
                }
                candidate = Int.random(in: 0..<ticks)
                tries += 1
            }
            combo.append(candidate)
        }

        combination = combo
        directions = dirs
        let nextCandidates = LootItem.allCases.filter { $0 != currentLoot }
        currentLoot = nextCandidates.randomElement() ?? .goldenDuck

        sceneController.updateDialTextureIfNeeded(isBlindMode: isBlindMode)
        sceneController.setLoot(currentLoot)
        sceneController.setDoorOpen(false, animated: animatedDoorClose)
        sceneController.updateBezelFeedback(.none, warmIntensity: 0.0)
        sceneController.updateForcePressure(0.0)
        syncTickFromAngle(triggerFeedback: false, deltaDegrees: 0)
    }

    func toggleBlindMode() {
        haptics.playUIClick()
        isBlindMode.toggle()
        sceneController.updateDialTextureIfNeeded(isBlindMode: isBlindMode)
    }

    func toggleMute() {
        haptics.playUIClick()
        isMuted.toggle()
    }

    // MARK: - Dial Rotation & Haptics

    /// Rotates the dial by `deltaDegrees` (positive = clockwise, negative = counter-clockwise).
    func rotateDial(byDegrees deltaDegrees: Double) {
        guard phase == .playing, abs(deltaDegrees) > 0.001 else { return }

        if !timerStarted {
            startTimer()
        }

        dialAngleDegrees += deltaDegrees
        sceneController.updateDialAngle(dialAngleDegrees)
        syncTickFromAngle(triggerFeedback: true, deltaDegrees: deltaDegrees)
    }

    func nudgeByTicks(_ ticks: Int) {
        let degreesPerTick = 360.0 / Double(VaultConfig.tickCount)
        rotateDial(byDegrees: Double(ticks) * degreesPerTick)
    }

    func updateForcePressure(_ pressure: Double) {
        guard phase == .playing else {
            if forcePressure != 0 {
                forcePressure = 0
                sceneController.updateForcePressure(0)
            }
            return
        }
        forcePressure = pressure
        sceneController.updateForcePressure(pressure)
    }

    private func syncTickFromAngle(triggerFeedback: Bool, deltaDegrees: Double) {
        let total = VaultConfig.tickCount
        let degreesPerTick = 360.0 / Double(total)
        let rawSteps = Int(round(dialAngleDegrees / degreesPerTick))
        let newTick = ((-rawSteps) % total + total) % total

        guard newTick != currentTick else { return }
        currentTick = newTick

        guard triggerFeedback, let target = activeTarget else { return }

        let turningClockwise = deltaDegrees > 0
        let matchesRequiredDirection =
            (activeDirection == .clockwise && turningClockwise) ||
            (activeDirection == .counterClockwise && !turningClockwise)

        let dist = circularDistance(from: newTick, to: target, total: total)

        if matchesRequiredDirection {
            wrongWayTicks = 0
            if wrongDirectionWarning {
                wrongDirectionWarning = false
            }
        } else {
            // Allow gentle micro-nudging back within 4 ticks of target without nagging
            if dist > 4 {
                wrongWayTicks += 1
                if wrongWayTicks >= 6 {
                    wrongDirectionWarning = true
                }
            }
        }

        // Never throttle the secret target pin so fast spinning through 0..99 never misses it!
        if newTick == target && (matchesRequiredDirection || passedTargetInCorrectDir || dist == 0) {
            if matchesRequiredDirection {
                passedTargetInCorrectDir = true
            }
            lastTickTime = Date()
            haptics.playTargetPinDrop()
            sound.playTargetPin()
            triggerTransientFlash(.hotPin, duration: 0.25)
            return
        }

        // Throttle regular ticks slightly on ultra-fast spins
        let now = Date()
        guard now.timeIntervalSince(lastTickTime) >= 0.014 else { return }
        lastTickTime = now

        if dist <= 2 {
            haptics.playWarmTick()
            sound.playWarmTick()
            let warmth = dist == 1 ? 0.80 : 0.40
            sceneController.updateBezelFeedback(.warm, warmIntensity: warmth)
        } else {
            haptics.playDialTick()
            sound.playDialTick()
            sceneController.updateBezelFeedback(.none, warmIntensity: 0.0)
        }
    }

    // MARK: - Pin Locking

    func attemptLock() {
        guard phase == .playing, let target = activeTarget else { return }
        if !timerStarted {
            startTimer()
        }

        if currentTick == target {
            lockedCount += 1
            wrongDirectionWarning = false
            wrongWayTicks = 0
            passedTargetInCorrectDir = false

            if lockedCount >= combination.count {
                triggerVaultCrackSuccess()
            } else {
                haptics.playPinLocked()
                sound.playPinLocked()
                triggerTransientFlash(.lockSuccess, duration: 0.36)
            }
        } else {
            attemptsLeft = max(0, attemptsLeft - 1)
            haptics.playWrongAttempt()
            sound.playWrongAttempt()
            sceneController.playErrorShake()
            triggerTransientFlash(.wrongAttempt, duration: 0.42)

            if attemptsLeft == 0 {
                stopTimer()
                phase = .failed
            }
        }
    }

    private func triggerVaultCrackSuccess() {
        stopTimer()
        phase = .unlocking
        haptics.playVaultUnlock()
        sound.playVaultOpen()
        sceneController.updateBezelFeedback(.lockSuccess, warmIntensity: 1.0)
        sceneController.setDoorOpen(true, animated: true)

        vaultsCracked += 1
        if let prevBest = bestTime {
            if elapsedTime < prevBest {
                bestTime = elapsedTime
            }
        } else {
            bestTime = elapsedTime
        }
        saveStats()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.72) { [weak self] in
            guard let self, self.phase == .unlocking else { return }
            self.phase = .cracked
        }
    }

    private func triggerTransientFlash(_ newFlash: FeedbackFlash, duration: TimeInterval) {
        flash = newFlash
        sceneController.updateBezelFeedback(newFlash, warmIntensity: newFlash == .hotPin ? 1.0 : 0.0)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            guard let self, self.flash == newFlash else { return }
            self.flash = .none
            if self.phase == .playing {
                self.sceneController.updateBezelFeedback(.none, warmIntensity: 0.0)
            }
        }
    }

    // MARK: - Timer & Persistence

    private func startTimer() {
        timerStarted = true
        let startDate = Date().addingTimeInterval(-elapsedTime)
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.phase == .playing else { return }
                self.elapsedTime = Date().timeIntervalSince(startDate)
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func circularDistance(from a: Int, to b: Int, total: Int) -> Int {
        let d = abs(a - b)
        return min(d, total - d)
    }

    private func loadStats() {
        vaultsCracked = UserDefaults.standard.integer(forKey: vaultsCrackedKey)
        let savedBest = UserDefaults.standard.double(forKey: bestTimeKey)
        bestTime = savedBest > 0 ? savedBest : nil
    }

    private func saveStats() {
        UserDefaults.standard.set(vaultsCracked, forKey: vaultsCrackedKey)
        if let bestTime {
            UserDefaults.standard.set(bestTime, forKey: bestTimeKey)
        }
    }
}
