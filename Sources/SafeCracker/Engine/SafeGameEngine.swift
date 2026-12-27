import AppKit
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
    @Published var isMuted: Bool = false {
        didSet { sound.isMuted = isMuted }
    }
    @Published var isPinnedOnTop: Bool = false
    @Published var flash: FeedbackFlash = .none
    @Published var wrongDirectionWarning: Bool = false
    @Published var currentLoot: LootItem = .goldenDuck
    @Published var discoveredLoot: Set<LootItem> = []
    @Published var isNewLootDiscovery: Bool = false
    @Published var showHowToPlay: Bool = false
    @Published var bestTime: TimeInterval?
    @Published var vaultsCracked: Int = 0

    let sceneController = VaultSceneController()
    private let haptics = HapticEngine()
    private let sound = SoundEngine()

    private var timer: Timer?
    private var timerStarted = false
    private var lastTickTime: Date = .distantPast
    private var lastOnTargetTime: Date = .distantPast
    private var wrongWayTicks: Int = 0
    private var engagedTargetZone: Bool = false
    private var isRumblingOnTarget: Bool = false
    private var resignObserver: NSObjectProtocol?
    private var becomeActiveObserver: NSObjectProtocol?

    private let bestTimeKey = "SafeCracker.bestTimeTactile99.v1"
    private let vaultsCrackedKey = "SafeCracker.vaultsCracked.v1"
    private let discoveredLootKey = "SafeCracker.discoveredLoot.v1"
    private let hasSeenGuideKey = "SafeCracker.hasSeenGuide.v1"

    init() {
        loadStats()
        if !UserDefaults.standard.bool(forKey: hasSeenGuideKey) {
            showHowToPlay = true
        }
        setupAppLifecycleObservers()
        startNewVault(animatedDoorClose: false)
    }

    deinit {
        if let resignObserver { NotificationCenter.default.removeObserver(resignObserver) }
        if let becomeActiveObserver { NotificationCenter.default.removeObserver(becomeActiveObserver) }
    }

    private func setupAppLifecycleObservers() {
        // Automatically pause trackpad rumble if user switches to another app
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.haptics.stopTargetRumble()
            }
        }

        // Resume target rumble cleanly if user returns while still parked on the secret digit
        becomeActiveObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.phase == .playing, self.isRumblingOnTarget,
                      let target = self.activeTarget, self.currentTick == target else { return }
                self.haptics.startTargetRumble()
            }
        }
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
        stopTargetRumble()
        timerStarted = false
        elapsedTime = 0.0
        phase = .playing
        lockedCount = 0
        attemptsLeft = VaultConfig.maxAttempts
        wrongDirectionWarning = false
        wrongWayTicks = 0
        engagedTargetZone = false
        lastOnTargetTime = .distantPast
        isNewLootDiscovery = false
        flash = .none
        forcePressure = 0.0

        // Generate 3 well-spaced hidden positions from 0 to 99 (R -> L -> R)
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
                if dist >= 18 && !combo.contains(candidate) {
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

        sceneController.setLoot(currentLoot)
        sceneController.setDoorOpen(false, animated: animatedDoorClose)
        sceneController.updateBezelFeedback(.none)
        sceneController.updateForcePressure(0.0)
        syncTickFromAngle(triggerFeedback: false, deltaDegrees: 0)
    }

    func toggleMute() {
        haptics.playUIClick()
        isMuted.toggle()
    }

    func dismissHowToPlay() {
        haptics.playUIClick()
        showHowToPlay = false
        UserDefaults.standard.set(true, forKey: hasSeenGuideKey)
    }

    func toggleHowToPlay() {
        haptics.playUIClick()
        if !showHowToPlay {
            stopTargetRumble()
        }
        showHowToPlay.toggle()
    }

    func resetVaultManually() {
        haptics.playUIClick()
        startNewVault(animatedDoorClose: phase != .playing)
    }

    func inspectLoot(_ item: LootItem) {
        guard phase == .cracked, discoveredLoot.contains(item), item != currentLoot else { return }
        haptics.playUIClick()
        currentLoot = item
        isNewLootDiscovery = false
        sceneController.setLoot(item, animatedSwap: true)
    }

    // MARK: - Dial Rotation & Pure-Vibration Navigation (100% Public App Store SDK)

    /// Rotates the dial by `deltaDegrees` while playing, or spins the 3D treasure turntable when cracked!
    func rotateDial(byDegrees deltaDegrees: Double) {
        guard !showHowToPlay, abs(deltaDegrees) > 0.001 else { return }

        if phase == .cracked {
            sceneController.rotateLootTurntable(byRadians: CGFloat(deltaDegrees * .pi / 180.0))
            return
        }
        guard phase == .playing else { return }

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
        let prevTick = currentTick
        currentTick = newTick

        guard triggerFeedback, let target = activeTarget else {
            stopTargetRumble()
            return
        }

        let turningClockwise = deltaDegrees > 0
        let matchesRequiredDirection =
            (activeDirection == .clockwise && turningClockwise) ||
            (activeDirection == .counterClockwise && !turningClockwise)

        let dist = circularDistance(from: newTick, to: target, total: total)
        let sweptTarget = didSweepOver(target: target, from: prevTick, to: newTick, clockwise: turningClockwise, total: total)

        if matchesRequiredDirection {
            wrongWayTicks = 0
            if wrongDirectionWarning {
                wrongDirectionWarning = false
            }
            if dist <= 6 || sweptTarget {
                engagedTargetZone = true
            }
        } else {
            // Allow gentle micro-nudging back within ±5 ticks after passing the pin
            if dist > 5 {
                engagedTargetZone = false
                wrongWayTicks += 1
                if wrongWayTicks >= 4 {
                    wrongDirectionWarning = true
                }
            }
        }

        let now = Date()
        let canPlayUniformClick = now.timeIntervalSince(lastTickTime) >= 0.018

        // Case A: Landed directly on the secret digit -> start unmistakable 31 Hz continuous rumble!
        if newTick == target && (matchesRequiredDirection || engagedTargetZone) {
            lastTickTime = now
            lastOnTargetTime = now
            isRumblingOnTarget = true
            haptics.startTargetRumble()
            sound.playDialTick()
            return
        }

        // Moved off the exact digit -> immediately return to dead silence!
        stopTargetRumble()

        // Case B: Fast spin swept right over the secret digit -> fire unmistakable burst so you feel it!
        if sweptTarget && (matchesRequiredDirection || engagedTargetZone) {
            lastTickTime = now
            haptics.playTargetSweepImpact()
            sound.playDialTick()
            return
        }

        guard canPlayUniformClick else { return }
        lastTickTime = now

        // Case C: Spinning the wrong direction -> subtle dry ratchet tells your hand to reverse
        if wrongDirectionWarning && !matchesRequiredDirection {
            if wrongWayTicks % 4 == 0 {
                haptics.playWrongDirectionRatchet()
                sound.playDialTick()
            }
            return
        }

        // Case D: Maximum Contrast — Pure Silence vs Target!
        // - Non-matching positions (>2 ticks away): 100% SILENT on the trackpad (glass-smooth!)
        // - Immediate 1..2 tick approach: single subtle tick so you know to slow down
        if dist <= 2 && (matchesRequiredDirection || engagedTargetZone) {
            haptics.playApproachTick(distance: dist)
            sound.playDialTick()
        } else {
            // Uniform quiet audio tick only (zero trackpad vibration!)
            sound.playDialTick()
        }
    }

    // MARK: - Pin Locking

    func attemptLock() {
        guard phase == .playing, !showHowToPlay, let target = activeTarget else { return }
        if !timerStarted {
            startTimer()
        }

        // Refresh on-target timestamp while actively rumbling on target
        if isRumblingOnTarget && currentTick == target {
            lastOnTargetTime = Date()
        }

        // Accept exact hit, OR 140ms anti-slip grace if fingertip wiggled ±1 tick in the instant of pressing
        let dist = circularDistance(from: currentTick, to: target, total: VaultConfig.tickCount)
        let recentlyOnTarget = Date().timeIntervalSince(lastOnTargetTime) <= 0.14 && dist <= 1

        if currentTick == target || recentlyOnTarget {
            stopTargetRumble()
            lockedCount += 1
            wrongDirectionWarning = false
            wrongWayTicks = 0
            engagedTargetZone = false
            lastOnTargetTime = .distantPast

            if lockedCount >= combination.count {
                triggerVaultCrackSuccess()
            } else {
                haptics.playPinLocked()
                sound.playPinLocked()
                triggerOutcomeFlash(.lockSuccess, duration: 0.36)
            }
        } else {
            attemptsLeft = max(0, attemptsLeft - 1)
            haptics.playWrongAttempt()
            sound.playWrongAttempt()
            sceneController.playErrorShake()
            triggerOutcomeFlash(.wrongAttempt, duration: 0.42)

            if attemptsLeft == 0 {
                stopTimer()
                stopTargetRumble()
                phase = .failed
            }
        }
    }

    private func triggerVaultCrackSuccess() {
        stopTimer()
        stopTargetRumble()
        phase = .unlocking
        haptics.playVaultUnlock()
        sound.playVaultOpen()
        sceneController.updateBezelFeedback(.lockSuccess)
        sceneController.setDoorOpen(true, animated: true)

        vaultsCracked += 1
        isNewLootDiscovery = !discoveredLoot.contains(currentLoot)
        discoveredLoot.insert(currentLoot)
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

    private func triggerOutcomeFlash(_ newFlash: FeedbackFlash, duration: TimeInterval) {
        flash = newFlash
        sceneController.updateBezelFeedback(newFlash)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            guard let self, self.flash == newFlash else { return }
            self.flash = .none
            if self.phase == .playing {
                self.sceneController.updateBezelFeedback(.none)
            }
        }
    }

    private func stopTargetRumble() {
        isRumblingOnTarget = false
        haptics.stopTargetRumble()
    }

    // MARK: - Helpers & Persistence

    private func didSweepOver(target: Int, from prev: Int, to next: Int, clockwise: Bool, total: Int) -> Bool {
        let step = clockwise ? -1 : 1
        var cursor = prev
        var steps = 0
        while cursor != next && steps < 12 {
            cursor = (cursor + step + total) % total
            steps += 1
            if cursor == target {
                return true
            }
        }
        return false
    }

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
        if let rawList = UserDefaults.standard.stringArray(forKey: discoveredLootKey) {
            discoveredLoot = Set(rawList.compactMap { LootItem(rawValue: $0) })
        }
    }

    private func saveStats() {
        UserDefaults.standard.set(vaultsCracked, forKey: vaultsCrackedKey)
        if let bestTime {
            UserDefaults.standard.set(bestTime, forKey: bestTimeKey)
        }
        UserDefaults.standard.set(discoveredLoot.map(\.rawValue), forKey: discoveredLootKey)
    }
}
