#if os(macOS)
import AppKit
#else
import UIKit
#endif
import Combine
import Foundation
import SwiftUI

/// Isolated observable so 10 Hz timer ticks only redraw the tiny timer text (zero ContentView invalidation!).
@MainActor
final class TimerDisplayModel: ObservableObject {
    @Published var elapsedTime: TimeInterval = 0.0
    @Published var countdownRemaining: TimeInterval? = nil
}

/// Isolated observable so 60–120 Hz dial ticks & Force Touch pressure only redraw the tiny center hub HUD!
@MainActor
final class DialReadoutModel: ObservableObject {
    @Published var currentTick: Int = 0
    @Published var forcePressure: Double = 0.0
}

@MainActor
final class SafeGameEngine: ObservableObject {
    @Published var screen: AppScreen = .menu
    @Published var language: AppLanguage = AppLanguage.systemDefault()
    @Published var showSettings: Bool = false
    @Published var showHowToPlay: Bool = false

    // 50-Level Campaign progression
    @Published var currentLevel: Int = 1
    @Published var highestUnlockedLevel: Int = 1
    @Published var completedLevels: Set<Int> = []
    @Published var levelBestTimes: [Int: TimeInterval] = [:]
    @Published var levelStars: [Int: Int] = [:]
    @Published var lastRoundStars: Int = 0
    @Published var lastRoundNoMistakes: Bool = false
    @Published var lastRoundFastEnough: Bool = false
    @Published var selectedChapterTab: VaultChapter = .classicBank

    // Endless Mode (Levels 51+ ∞ with procedural mutators)
    @Published var isEndlessMode: Bool = false
    @Published var endlessCurrentLevel: Int = VaultConfig.totalLevels + 1
    @Published var activeModifiers: [VaultModifier] = []
    @Published var roundTimeLimit: TimeInterval? = nil
    @Published var failedByTimeout: Bool = false
    private var activeEndlessChapter: VaultChapter = .classicBank
    private var decoyTicks: [Int] = []

    // Daily Vault state
    @Published var isDailyMode: Bool = false
    @Published var dailyDayNumber: Int = DailyVaultSeed.todaySpec().dayNumber
    @Published var dailyCompletedToday: Bool = false
    @Published var dailyChapter: VaultChapter = DailyVaultSeed.todaySpec().chapter
    @Published var copiedDailyShare: Bool = false

    // Round state (non-high-frequency properties only!)
    @Published var phase: GamePhase = .playing
    @Published var combination: [Int] = []
    @Published var directions: [TurnDirection] = []
    @Published var lockedCount: Int = 0
    @Published var maxAttemptsForRound: Int = 3
    @Published var attemptsLeft: Int = 3
    @Published var isMuted: Bool = false {
        didSet {
            sound.isMuted = isMuted
            UserDefaults.standard.set(isMuted, forKey: mutedKey)
        }
    }
    @Published var isPinnedOnTop: Bool = false {
        didSet { UserDefaults.standard.set(isPinnedOnTop, forKey: pinnedKey) }
    }
    @Published var flash: FeedbackFlash = .none
    @Published var wrongDirectionWarning: Bool = false
    @Published var currentLoot: LootItem = .cashStacks
    @Published var trophyInspectItem: LootItem = .cashStacks
    @Published var discoveredLoot: Set<LootItem> = []
    @Published var isNewLootDiscovery: Bool = false
    @Published var showcaseTab: ShowcaseTab = .trophies
    @Published var selectedDialStyle: DialStyle = .classic
    @Published var previewedDialStyle: DialStyle = .classic
    @Published var celebrationBurstID: UUID? = nil
    @Published var bestTime: TimeInterval?
    @Published var vaultsCracked: Int = 0
    @Published var currentStreak: Int = 0

    // Isolated high-frequency display models & non-published physics state
    let timerModel = TimerDisplayModel()
    let dialReadout = DialReadoutModel()
    let gameCenter = GameCenterManager.shared
    private var dialAngleDegrees: Double = 0.0
    private var currentTick: Int = 0
    private var elapsedTime: TimeInterval = 0.0
    private var forcePressure: Double = 0.0
    private var roundStartDate: Date = Date()
    private var lastHeartbeatSlot: Int = -1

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
    private let streakKey = "SafeCracker.currentStreak.v1"
    private let discoveredLootKey = "SafeCracker.discoveredLoot.v1"
    private let hasSeenGuideKey = "SafeCracker.hasSeenGuide.v1"
    private let languageKey = "SafeCracker.language.v1"
    private let dailyCompletedDateKey = "SafeCracker.dailyCompletedDate.v1"
    private let mutedKey = "SafeCracker.isMuted.v1"
    private let pinnedKey = "SafeCracker.isPinned.v1"
    private let highestLevelKey = "SafeCracker.highestUnlockedLevel.v1"
    private let completedLevelsKey = "SafeCracker.completedLevels.v1"
    private let levelBestTimesKey = "SafeCracker.levelBestTimes.v1"
    private let levelStarsKey = "SafeCracker.levelStars.v1"
    private let endlessLevelKey = "SafeCracker.endlessCurrentLevel.v1"
    private let dialStyleKey = "SafeCracker.selectedDialStyle.v1"

    var l10n: L10n { L10n(lang: language) }

    var activeChapter: VaultChapter {
        switch screen {
        case .menu:
            return VaultChapter.forLevel(highestUnlockedLevel)
        case .levels:
            return selectedChapterTab
        case .playing:
            if isEndlessMode { return activeEndlessChapter }
            return isDailyMode ? dailyChapter : VaultChapter.forLevel(currentLevel)
        case .trophies:
            return VaultChapter.forLevel(highestUnlockedLevel)
        }
    }

    var isBlindModeActive: Bool {
        activeModifiers.contains(.blindDial)
    }

    var isCurrentLevelBoss: Bool {
        if isEndlessMode {
            return EndlessLevelSpec.spec(forEndlessLevel: currentLevel).isBossLevel
        }
        return !isDailyMode && LootItem.rareReward(forBossLevel: currentLevel) != nil
    }

    var activeDirection: TurnDirection {
        guard lockedCount < directions.count else { return .clockwise }
        return directions[lockedCount]
    }

    var activeTarget: Int? {
        guard lockedCount < combination.count else { return nil }
        return combination[lockedCount]
    }

    var allCampaignLevelsCompleted: Bool {
        completedLevels.count >= VaultConfig.totalLevels
    }

    var totalStarsEarned: Int {
        levelStars.values.reduce(0, +)
    }

    func starsForLevel(_ level: Int) -> Int {
        levelStars[level] ?? 0
    }

    func starsForChapter(_ chapter: VaultChapter) -> Int {
        chapter.levelRange.reduce(0) { $0 + (levelStars[$1] ?? 0) }
    }

    var currentSpeedStarLimit: TimeInterval {
        activeChapter.speedStarTimeLimit
    }

    func isDialStyleUnlocked(_ style: DialStyle) -> Bool {
        totalStarsEarned >= style.requiredStars
    }

    var unlockedDialStylesCount: Int {
        DialStyle.allCases.filter { isDialStyleUnlocked($0) }.count
    }

    init() {
        loadStats()
        refreshDailyStatus()
        setupAppLifecycleObservers()
        selectedChapterTab = VaultChapter.forLevel(highestUnlockedLevel)
        previewedDialStyle = selectedDialStyle
        sceneController.setDialStyle(selectedDialStyle)
        sceneController.applyChapterTheme(activeChapter)
        sceneController.setPresentationMode(.menuHero, animated: false)
        gameCenter.authenticateIfAvailable()
    }

    deinit {
        if let resignObserver { NotificationCenter.default.removeObserver(resignObserver) }
        if let becomeActiveObserver { NotificationCenter.default.removeObserver(becomeActiveObserver) }
    }

    private func setupAppLifecycleObservers() {
        #if os(macOS)
        let resignName = NSApplication.didResignActiveNotification
        let activeName = NSApplication.didBecomeActiveNotification
        #else
        let resignName = UIApplication.willResignActiveNotification
        let activeName = UIApplication.didBecomeActiveNotification
        #endif

        resignObserver = NotificationCenter.default.addObserver(
            forName: resignName,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.haptics.stopTargetRumble()
                self?.sound.pauseAudioHardware()
            }
        }

        becomeActiveObserver = NotificationCenter.default.addObserver(
            forName: activeName,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.screen == .playing, self.phase == .playing,
                      !self.showSettings, !self.showHowToPlay,
                      self.isRumblingOnTarget,
                      let target = self.activeTarget, self.currentTick == target else { return }
                self.haptics.startTargetRumble()
            }
        }
    }

    func isLevelUnlocked(_ level: Int) -> Bool {
        level >= 1 && level <= highestUnlockedLevel
    }

    // MARK: - Navigation

    func enterCurrentCampaignLevel() {
        startCampaignLevel(highestUnlockedLevel, animatedDoorClose: false)
    }

    func startCampaignLevel(_ level: Int, animatedDoorClose: Bool = true) {
        let clamped = max(1, min(VaultConfig.totalLevels, level))
        guard isLevelUnlocked(clamped) else { return }

        haptics.playUIClick()
        isDailyMode = false
        isEndlessMode = false
        activeModifiers = []
        roundTimeLimit = nil
        decoyTicks = []
        currentLevel = clamped
        let chapter = VaultChapter.forLevel(clamped)
        screen = .playing
        sceneController.setBlindDial(false)
        sceneController.applyChapterTheme(chapter)
        sceneController.setPresentationMode(.gameplay, animated: true)

        buildCampaignRound(level: clamped, chapter: chapter, animatedDoorClose: animatedDoorClose)
        if !UserDefaults.standard.bool(forKey: hasSeenGuideKey) {
            showHowToPlay = true
        }
    }

    func enterEndlessMode() {
        startEndlessLevel(endlessCurrentLevel, animatedDoorClose: false)
    }

    func startEndlessLevel(_ level: Int, animatedDoorClose: Bool = true) {
        let spec = EndlessLevelSpec.spec(forEndlessLevel: level)
        haptics.playUIClick()
        isDailyMode = false
        isEndlessMode = true
        currentLevel = spec.level
        activeEndlessChapter = spec.chapter
        activeModifiers = spec.modifiers
        roundTimeLimit = spec.timeLimitSeconds
        screen = .playing
        sceneController.setBlindDial(spec.modifiers.contains(.blindDial))
        sceneController.applyChapterTheme(spec.chapter)
        sceneController.setPresentationMode(.gameplay, animated: true)

        buildEndlessRound(spec: spec, animatedDoorClose: animatedDoorClose)
        if !UserDefaults.standard.bool(forKey: hasSeenGuideKey) {
            showHowToPlay = true
        }
    }

    func advanceToNextLevel() {
        if isEndlessMode {
            startEndlessLevel(currentLevel + 1, animatedDoorClose: true)
        } else if currentLevel >= VaultConfig.totalLevels {
            startEndlessLevel(max(VaultConfig.totalLevels + 1, endlessCurrentLevel), animatedDoorClose: true)
        } else {
            startCampaignLevel(currentLevel + 1, animatedDoorClose: true)
        }
    }

    func enterDailyVault() {
        haptics.playUIClick()
        refreshDailyStatus()
        isDailyMode = true
        isEndlessMode = false
        activeModifiers = []
        roundTimeLimit = nil
        decoyTicks = []
        screen = .playing
        sceneController.setBlindDial(false)
        sceneController.applyChapterTheme(dailyChapter)
        sceneController.setPresentationMode(.gameplay, animated: true)
        startDailyVault(animatedDoorClose: false)
        if !UserDefaults.standard.bool(forKey: hasSeenGuideKey) {
            showHowToPlay = true
        }
    }

    func enterLevels() {
        haptics.playUIClick()
        stopTimer()
        stopTargetRumble()
        isEndlessMode = false
        activeModifiers = []
        roundTimeLimit = nil
        selectedChapterTab = VaultChapter.forLevel(highestUnlockedLevel)
        screen = .levels
        sceneController.setBlindDial(false)
        sceneController.applyChapterTheme(selectedChapterTab)
        sceneController.setPresentationMode(.menuHero, animated: true)
    }

    func selectChapterTab(_ chapter: VaultChapter) {
        haptics.playUIClick()
        selectedChapterTab = chapter
        sceneController.applyChapterTheme(chapter)
    }

    func enterTrophies() {
        haptics.playUIClick()
        stopTimer()
        stopTargetRumble()
        showcaseTab = .trophies
        previewedDialStyle = selectedDialStyle
        screen = .trophies
        sceneController.setBlindDial(false)
        sceneController.setDialStyle(selectedDialStyle)
        sceneController.applyChapterTheme(VaultChapter.forLevel(highestUnlockedLevel))
        let initial = LootItem.allCases.first(where: { discoveredLoot.contains($0) }) ?? .cashStacks
        selectTrophyInGallery(initial, animated: true)
    }

    func selectShowcaseTab(_ tab: ShowcaseTab) {
        guard tab != showcaseTab else { return }
        haptics.playUIClick()
        showcaseTab = tab
        switch tab {
        case .trophies:
            previewedDialStyle = selectedDialStyle
            sceneController.setDialStyle(selectedDialStyle)
            selectTrophyInGallery(trophyInspectItem, animated: true)
        case .dialStyles:
            previewedDialStyle = selectedDialStyle
            sceneController.setDialStyle(selectedDialStyle)
            sceneController.setPresentationMode(.dialPreview, animated: true)
        }
    }

    func selectDialStyleInShowcase(_ style: DialStyle) {
        previewedDialStyle = style
        sceneController.setDialStyle(style)
        if isDialStyleUnlocked(style) {
            selectedDialStyle = style
            UserDefaults.standard.set(style.rawValue, forKey: dialStyleKey)
            haptics.playPinLocked()
            sound.playPinLocked()
        } else {
            haptics.playUIClick()
        }
    }

    func selectTrophyInGallery(_ item: LootItem, animated: Bool = true) {
        haptics.playUIClick()
        trophyInspectItem = item
        if discoveredLoot.contains(item) {
            sceneController.setLoot(item, animatedSwap: animated)
            sceneController.setPresentationMode(.trophiesOpen, animated: animated)
        } else {
            sceneController.setPresentationMode(.trophiesLocked, animated: animated)
        }
    }

    func returnToMenu() {
        haptics.playUIClick()
        stopTimer()
        stopTargetRumble()
        showSettings = false
        showHowToPlay = false
        refreshDailyStatus()
        isEndlessMode = false
        activeModifiers = []
        roundTimeLimit = nil
        decoyTicks = []
        dialAngleDegrees = 0.0
        currentTick = 0
        dialReadout.currentTick = 0
        previewedDialStyle = selectedDialStyle
        screen = .menu
        sceneController.setBlindDial(false)
        sceneController.setDialStyle(selectedDialStyle)
        sceneController.applyChapterTheme(VaultChapter.forLevel(highestUnlockedLevel))
        sceneController.updateDialAngle(0.0)
        sceneController.setPresentationMode(.menuHero, animated: true)
    }

    // MARK: - Settings & Localization

    func setLanguage(_ newLang: AppLanguage) {
        haptics.playUIClick()
        language = newLang
        UserDefaults.standard.set(newLang.rawValue, forKey: languageKey)
    }

    func toggleSettings() {
        haptics.playUIClick()
        if !showSettings {
            stopTargetRumble()
        }
        showSettings.toggle()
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
        if isEndlessMode {
            startEndlessLevel(currentLevel, animatedDoorClose: phase != .playing)
        } else if isDailyMode {
            startDailyVault(animatedDoorClose: phase != .playing)
        } else {
            let chapter = VaultChapter.forLevel(currentLevel)
            buildCampaignRound(level: currentLevel, chapter: chapter, animatedDoorClose: phase != .playing)
        }
    }

    func inspectLoot(_ item: LootItem) {
        guard screen == .playing, phase == .cracked, discoveredLoot.contains(item), item != currentLoot else { return }
        haptics.playUIClick()
        currentLoot = item
        isNewLootDiscovery = false
        sceneController.setLoot(item, animatedSwap: true)
    }

    func copyDailyResult() {
        haptics.playUIClick()
        let triesStr = String(repeating: "♦", count: attemptsLeft) + String(repeating: "◇", count: max(0, maxAttemptsForRound - attemptsLeft))
        let minutes = Int(elapsedTime) / 60
        let seconds = Int(elapsedTime) % 60
        let tenths = Int((elapsedTime * 10).truncatingRemainder(dividingBy: 10))
        let timeStr = String(format: "%02d:%02d.%d", minutes, seconds, tenths)
        let summary = """
        SafeCracker Daily #\(dailyDayNumber) 🔒
        ⏱ \(timeStr)  \(triesStr)  \(currentLoot.shareEmoji)
        github.com/Valentin-Holovin/SafeCracker
        """
        PlatformClipboard.copy(summary)

        copiedDailyShare = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { [weak self] in
            self?.copiedDailyShare = false
        }
    }

    // MARK: - Round Construction (1–5 Digits by Chapter!)

    private func buildCampaignRound(level: Int, chapter: VaultChapter, animatedDoorClose: Bool) {
        let isOneShot = VaultConfig.isOneShotLevel(level)
        let isTimed = VaultConfig.isTimedLevel(level)
        resetRoundState(maxAttempts: isOneShot ? 1 : chapter.maxAttempts)
        var mods: [VaultModifier] = []
        if isTimed {
            let limit = chapter.timedChallengeLimit
            mods.append(.alarmTimer)
            roundTimeLimit = limit
            timerModel.countdownRemaining = limit
        } else {
            roundTimeLimit = nil
        }
        if isOneShot {
            mods.append(.oneShot)
        }
        activeModifiers = mods

        let count = chapter.pinCount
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
                if dist >= 16 && !combo.contains(candidate) {
                    break
                }
                candidate = Int.random(in: 0..<ticks)
                tries += 1
            }
            combo.append(candidate)
        }

        combination = combo
        directions = dirs

        // Boss levels (10, 20, 30, 40, 50) guarantee their signature Rare 3D diorama;
        // regular levels rotate cleanly across the 4 regular vault rewards!
        if let bossRare = LootItem.rareReward(forBossLevel: level) {
            currentLoot = bossRare
        } else {
            let regulars = LootItem.regularItems
            let undiscoveredRegulars = regulars.filter { !discoveredLoot.contains($0) }
            if let firstNew = undiscoveredRegulars.first {
                currentLoot = firstNew
            } else {
                let idx = (level - 1) % regulars.count
                let candidate = regulars[idx]
                currentLoot = (candidate == currentLoot) ? regulars[(idx + 1) % regulars.count] : candidate
            }
        }

        prepareSceneForRound(animatedDoorClose: animatedDoorClose)
    }

    private func buildEndlessRound(spec: EndlessLevelSpec, animatedDoorClose: Bool) {
        resetRoundState(maxAttempts: spec.maxAttempts)
        roundTimeLimit = spec.timeLimitSeconds
        timerModel.countdownRemaining = spec.timeLimitSeconds

        let ticks = VaultConfig.tickCount
        var combo: [Int] = []
        var dirs: [TurnDirection] = []
        var decoys: [Int] = []

        for idx in 0..<spec.pinCount {
            let dir: TurnDirection = (idx % 2 == 0) ? .clockwise : .counterClockwise
            dirs.append(dir)

            var candidate = Int.random(in: 0..<ticks)
            var tries = 0
            while tries < 40 {
                let prev = combo.last ?? 0
                let dist = circularDistance(from: prev, to: candidate, total: ticks)
                if dist >= 16 && !combo.contains(candidate) {
                    break
                }
                candidate = Int.random(in: 0..<ticks)
                tries += 1
            }
            combo.append(candidate)

            if spec.modifiers.contains(.decoyPin) {
                var decoy = (candidate + Int.random(in: 18...42)) % ticks
                if circularDistance(from: decoy, to: candidate, total: ticks) < 12 {
                    decoy = (candidate + 30) % ticks
                }
                decoys.append(decoy)
            }
        }

        combination = combo
        directions = dirs
        decoyTicks = decoys

        // Every 5th Endless level (55, 60, 65…) awards one of the 5 Rare 3D dioramas; others rotate regular loot!
        if spec.isBossLevel {
            let rares = LootItem.rareItems
            let bossIdx = ((spec.level / 5) - 1) % rares.count
            currentLoot = rares[max(0, bossIdx)]
        } else {
            let regulars = LootItem.regularItems
            let idx = (spec.level - 1) % regulars.count
            let candidate = regulars[idx]
            currentLoot = (candidate == currentLoot) ? regulars[(idx + 1) % regulars.count] : candidate
        }

        prepareSceneForRound(animatedDoorClose: animatedDoorClose)
    }

    func startDailyVault(animatedDoorClose: Bool = true) {
        isDailyMode = true
        resetRoundState(maxAttempts: 3)

        let spec = DailyVaultSeed.todaySpec()
        dailyDayNumber = spec.dayNumber
        dailyChapter = spec.chapter
        combination = spec.combination
        directions = [.clockwise, .counterClockwise, .clockwise]
        currentLoot = spec.loot
        sceneController.applyChapterTheme(spec.chapter)

        prepareSceneForRound(animatedDoorClose: animatedDoorClose)
    }

    private func resetRoundState(maxAttempts: Int) {
        stopTimer()
        stopTargetRumble()
        timerStarted = false
        elapsedTime = 0.0
        timerModel.elapsedTime = 0.0
        timerModel.countdownRemaining = nil
        failedByTimeout = false
        phase = .playing
        lockedCount = 0
        maxAttemptsForRound = maxAttempts
        attemptsLeft = maxAttempts
        wrongDirectionWarning = false
        wrongWayTicks = 0
        engagedTargetZone = false
        lastOnTargetTime = .distantPast
        isNewLootDiscovery = false
        copiedDailyShare = false
        lastRoundStars = 0
        lastRoundNoMistakes = false
        lastRoundFastEnough = false
        celebrationBurstID = nil
        lastHeartbeatSlot = -1
        flash = .none
        dialAngleDegrees = 0.0
        currentTick = 0
        dialReadout.currentTick = 0
        forcePressure = 0.0
        dialReadout.forcePressure = 0.0
    }

    private func prepareSceneForRound(animatedDoorClose: Bool) {
        sceneController.setLoot(currentLoot)
        sceneController.setDoorOpen(false, animated: animatedDoorClose)
        sceneController.updateDialAngle(0.0)
        sceneController.updateBezelFeedback(.none)
        sceneController.updateForcePressure(0.0)
        syncTickFromAngle(triggerFeedback: false, deltaDegrees: 0)
    }

    private func refreshDailyStatus() {
        let spec = DailyVaultSeed.todaySpec()
        dailyDayNumber = spec.dayNumber
        dailyChapter = spec.chapter
        dailyCompletedToday = (UserDefaults.standard.string(forKey: dailyCompletedDateKey) == spec.dateKey)
    }

    // MARK: - Dial Rotation & Pure-Vibration Navigation (100% Public App Store SDK)

    func rotateDial(byDegrees deltaDegrees: Double) {
        guard !showHowToPlay, !showSettings, abs(deltaDegrees) > 0.001 else { return }

        if screen == .trophies {
            if showcaseTab == .dialStyles {
                dialAngleDegrees += deltaDegrees
                sceneController.updateDialAngle(dialAngleDegrees)
                let total = VaultConfig.tickCount
                let rawSteps = Int(round(dialAngleDegrees / (360.0 / Double(total))))
                let newTick = ((-rawSteps) % total + total) % total
                if newTick != currentTick {
                    currentTick = newTick
                    haptics.playRegularDialTick()
                    sound.playDialTick()
                }
            } else if discoveredLoot.contains(trophyInspectItem) {
                sceneController.rotateLootTurntable(byRadians: CGFloat(deltaDegrees * .pi / 180.0))
            }
            return
        }

        guard screen == .playing else { return }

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
        guard screen == .playing else { return }
        let degreesPerTick = 360.0 / Double(VaultConfig.tickCount)
        rotateDial(byDegrees: Double(ticks) * degreesPerTick)
    }

    func updateForcePressure(_ pressure: Double) {
        guard screen == .playing, phase == .playing, !showHowToPlay, !showSettings else {
            if forcePressure != 0 {
                forcePressure = 0
                dialReadout.forcePressure = 0
                sceneController.updateForcePressure(0)
            }
            return
        }
        guard abs(pressure - forcePressure) > 0.008 || (pressure == 0 && forcePressure != 0) else { return }
        forcePressure = pressure
        dialReadout.forcePressure = pressure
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
        dialReadout.currentTick = newTick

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

        if newTick == target && (matchesRequiredDirection || engagedTargetZone) {
            lastTickTime = now
            lastOnTargetTime = now
            isRumblingOnTarget = true
            haptics.startTargetRumble()
            sound.playDialTick()
            return
        }

        stopTargetRumble()

        if sweptTarget && (matchesRequiredDirection || engagedTargetZone) {
            lastTickTime = now
            haptics.playTargetSweepImpact()
            sound.playDialTick()
            return
        }

        guard canPlayUniformClick else { return }
        lastTickTime = now

        if wrongDirectionWarning && !matchesRequiredDirection {
            if wrongWayTicks % 4 == 0 {
                haptics.playWrongDirectionRatchet()
                sound.playDialTick()
            }
            return
        }

        // Endless 'Decoy Pin' mutator: brief false click clearly distinguishable from the true continuous rumble!
        if activeModifiers.contains(.decoyPin),
           lockedCount < decoyTicks.count,
           newTick == decoyTicks[lockedCount],
           (matchesRequiredDirection || engagedTargetZone) {
            haptics.playDecoyTick()
            sound.playDialTick()
            return
        }

        if dist <= 1 && !activeModifiers.contains(.noApproachTicks) && (matchesRequiredDirection || engagedTargetZone) {
            haptics.playApproachTick(distance: dist)
            sound.playDialTick()
        } else {
            haptics.playRegularDialTick()
            sound.playDialTick()
        }
    }

    // MARK: - Pin Locking

    func attemptLock() {
        guard screen == .playing, phase == .playing, !showHowToPlay, !showSettings, let target = activeTarget else { return }
        if !timerStarted {
            startTimer()
        }

        if isRumblingOnTarget && currentTick == target {
            lastOnTargetTime = Date()
        }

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
                currentStreak = 0
                saveStats()
                phase = .failed
            }
        }
    }

    private func triggerVaultCrackSuccess() {
        if timerStarted {
            elapsedTime = Date().timeIntervalSince(roundStartDate)
            timerModel.elapsedTime = elapsedTime
        }
        stopTimer()
        stopTargetRumble()
        phase = .unlocking
        haptics.playVaultUnlock()
        sound.playVaultOpen()
        sceneController.updateBezelFeedback(.lockSuccess)
        sceneController.setDoorOpen(true, animated: true)

        vaultsCracked += 1
        currentStreak += 1
        isNewLootDiscovery = !discoveredLoot.contains(currentLoot)
        discoveredLoot.insert(currentLoot)

        if isDailyMode {
            let spec = DailyVaultSeed.todaySpec()
            UserDefaults.standard.set(spec.dateKey, forKey: dailyCompletedDateKey)
            dailyCompletedToday = true
        } else if isEndlessMode {
            if currentLevel >= endlessCurrentLevel {
                endlessCurrentLevel = currentLevel + 1
            }
        } else {
            // Compute 1–3 star rating: 1★ clear + 1★ zero mistakes + 1★ under chapter speed target!
            let noMistakes = (attemptsLeft == maxAttemptsForRound)
            let targetSec = VaultChapter.forLevel(currentLevel).speedStarTimeLimit
            let fastEnough = (elapsedTime <= targetSec)
            let earned = 1 + (noMistakes ? 1 : 0) + (fastEnough ? 1 : 0)

            lastRoundNoMistakes = noMistakes
            lastRoundFastEnough = fastEnough
            lastRoundStars = earned

            completedLevels.insert(currentLevel)
            if earned > (levelStars[currentLevel] ?? 0) {
                levelStars[currentLevel] = earned
            }
            if currentLevel >= highestUnlockedLevel && highestUnlockedLevel < VaultConfig.totalLevels {
                highestUnlockedLevel = currentLevel + 1
            }
            if let prev = levelBestTimes[currentLevel] {
                if elapsedTime < prev {
                    levelBestTimes[currentLevel] = elapsedTime
                }
            } else {
                levelBestTimes[currentLevel] = elapsedTime
            }
        }

        if let prevBest = bestTime {
            if elapsedTime < prevBest {
                bestTime = elapsedTime
            }
        } else {
            bestTime = elapsedTime
        }
        saveStats()

        // Report progress & unlock achievements cleanly in Apple Game Center (if authenticated)
        gameCenter.reportProgress(
            totalStars: totalStarsEarned,
            vaultsCracked: vaultsCracked,
            currentStreak: currentStreak,
            completedLevels: completedLevels,
            discoveredLoot: discoveredLoot
        )

        let shouldCelebrate = (lastRoundStars >= 3) || currentLoot.isRare || isCurrentLevelBoss
        if shouldCelebrate {
            celebrationBurstID = UUID()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.56) { [weak self] in
                guard let self, self.screen == .playing, self.phase == .unlocking || self.phase == .cracked else { return }
                self.haptics.playCelebrationBurst()
                self.sound.playCelebrationChime()
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.72) { [weak self] in
            guard let self, self.screen == .playing, self.phase == .unlocking else { return }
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
        lastHeartbeatSlot = -1
        roundStartDate = Date().addingTimeInterval(-elapsedTime)
        let startDate = roundStartDate
        let limit = roundTimeLimit
        timer?.invalidate()
        // 10 Hz matches the 0.1s display precision with zero wasted main-thread work!
        let t = Timer.scheduledTimer(withTimeInterval: 0.10, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.screen == .playing, self.phase == .playing else { return }
                let nowElapsed = Date().timeIntervalSince(startDate)
                self.elapsedTime = nowElapsed
                self.timerModel.elapsedTime = nowElapsed
                if let limit {
                    let remaining = max(0.0, limit - nowElapsed)
                    self.timerModel.countdownRemaining = remaining
                    if remaining <= 0.0 {
                        self.triggerTimeoutFailure()
                    } else if remaining <= 5.0 {
                        // Subtle audio clock tick ONLY (zero competing haptics so dial feel stays 100% pure!);
                        // visual urgency is driven by the pulsing crimson edge vignette!
                        let isFinal = remaining <= 2.5
                        let slot = isFinal ? Int(floor(remaining * 2.0)) : Int(floor(remaining))
                        if slot != self.lastHeartbeatSlot {
                            self.lastHeartbeatSlot = slot
                            self.sound.playTimerUrgentTick(finalSeconds: isFinal)
                        }
                    }
                }
            }
        }
        t.tolerance = 0.015
        timer = t
    }

    private func triggerTimeoutFailure() {
        stopTimer()
        stopTargetRumble()
        failedByTimeout = true
        attemptsLeft = 0
        currentStreak = 0
        haptics.playWrongAttempt()
        sound.playWrongAttempt()
        sceneController.playErrorShake()
        triggerOutcomeFlash(.wrongAttempt, duration: 0.45)
        saveStats()
        phase = .failed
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
        currentStreak = UserDefaults.standard.integer(forKey: streakKey)
        isMuted = UserDefaults.standard.bool(forKey: mutedKey)
        isPinnedOnTop = UserDefaults.standard.bool(forKey: pinnedKey)

        let savedHighest = UserDefaults.standard.integer(forKey: highestLevelKey)
        highestUnlockedLevel = max(1, min(VaultConfig.totalLevels, savedHighest == 0 ? 1 : savedHighest))

        let savedEndless = UserDefaults.standard.integer(forKey: endlessLevelKey)
        endlessCurrentLevel = max(VaultConfig.totalLevels + 1, savedEndless)

        if let savedCompleted = UserDefaults.standard.array(forKey: completedLevelsKey) as? [Int] {
            completedLevels = Set(savedCompleted)
        }
        if let savedTimes = UserDefaults.standard.dictionary(forKey: levelBestTimesKey) as? [String: TimeInterval] {
            var dict: [Int: TimeInterval] = [:]
            for (k, v) in savedTimes {
                if let lv = Int(k) { dict[lv] = v }
            }
            levelBestTimes = dict
        }
        if let savedStars = UserDefaults.standard.dictionary(forKey: levelStarsKey) as? [String: Int] {
            var dict: [Int: Int] = [:]
            for (k, v) in savedStars {
                if let lv = Int(k) { dict[lv] = max(1, min(VaultConfig.maxStarsPerLevel, v)) }
            }
            levelStars = dict
        }
        // Backfill stars cleanly for any previously cleared levels from v1.3/v1.4 saves
        for lv in completedLevels where levelStars[lv] == nil {
            if let best = levelBestTimes[lv] {
                let limit = VaultChapter.forLevel(lv).speedStarTimeLimit
                levelStars[lv] = best <= limit ? 3 : 2
            } else {
                levelStars[lv] = 1
            }
        }

        let savedBest = UserDefaults.standard.double(forKey: bestTimeKey)
        bestTime = savedBest > 0 ? savedBest : nil

        if let rawList = UserDefaults.standard.stringArray(forKey: discoveredLootKey) {
            discoveredLoot = Set(rawList.compactMap { LootItem(rawValue: $0) })
        }
        if let styleRaw = UserDefaults.standard.string(forKey: dialStyleKey),
           let savedStyle = DialStyle(rawValue: styleRaw),
           totalStarsEarned >= savedStyle.requiredStars {
            selectedDialStyle = savedStyle
        } else {
            selectedDialStyle = .classic
        }
        if let langRaw = UserDefaults.standard.string(forKey: languageKey),
           let savedLang = AppLanguage(rawValue: langRaw) {
            language = savedLang
        } else {
            language = AppLanguage.systemDefault()
        }
    }

    private func saveStats() {
        UserDefaults.standard.set(vaultsCracked, forKey: vaultsCrackedKey)
        UserDefaults.standard.set(currentStreak, forKey: streakKey)
        UserDefaults.standard.set(highestUnlockedLevel, forKey: highestLevelKey)
        UserDefaults.standard.set(endlessCurrentLevel, forKey: endlessLevelKey)
        UserDefaults.standard.set(Array(completedLevels), forKey: completedLevelsKey)
        var timeRaw: [String: TimeInterval] = [:]
        for (k, v) in levelBestTimes {
            timeRaw[String(k)] = v
        }
        UserDefaults.standard.set(timeRaw, forKey: levelBestTimesKey)
        var starsRaw: [String: Int] = [:]
        for (k, v) in levelStars {
            starsRaw[String(k)] = v
        }
        UserDefaults.standard.set(starsRaw, forKey: levelStarsKey)
        if let bestTime {
            UserDefaults.standard.set(bestTime, forKey: bestTimeKey)
        }
        UserDefaults.standard.set(discoveredLoot.map(\.rawValue), forKey: discoveredLootKey)
    }
}
