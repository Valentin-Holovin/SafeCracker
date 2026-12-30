import Foundation
import SwiftUI

enum AppScreen: Equatable {
    case menu
    case playing
    case trophies
    case levels
}

enum VaultConfig {
    static let tickCount: Int = 100      // 0...99
    static let totalLevels: Int = 50
    static let levelsPerChapter: Int = 10
    static let maxStarsPerLevel: Int = 3
    static let maxTotalStars: Int = totalLevels * maxStarsPerLevel // 150
    static let majorTickStep: Int = 10
    static let mediumTickStep: Int = 5
}

enum TurnDirection: Equatable {
    case clockwise
    case counterClockwise

    var symbol: String {
        switch self {
        case .clockwise: return "arrow.clockwise"
        case .counterClockwise: return "arrow.counterclockwise"
        }
    }

    var opposite: TurnDirection {
        self == .clockwise ? .counterClockwise : .clockwise
    }
}

enum LootItem: String, CaseIterable, Identifiable {
    // 4 Regular Vault Rewards (Levels 1–9, 11–19, 21–29, 31–39, 41–49)
    case cashStacks
    case coinHoard
    case silverGoldBars
    case gemsAndKey

    // 5 Rare Boss Vault Rewards (Levels 10, 20, 30, 40, 50)
    case goldenDuck       // Level 10 — Classic Bank Boss
    case obsidianCat      // Level 20 — Obsidian Vault Boss
    case emeraldDiamond   // Level 30 — Cyber Vault Boss
    case goldIngots       // Level 40 — Royal Treasury Boss
    case grandMasterCrown // Level 50 — Grand Master Final Boss

    var id: String { rawValue }

    var isRare: Bool {
        switch self {
        case .cashStacks, .coinHoard, .silverGoldBars, .gemsAndKey:
            return false
        case .goldenDuck, .obsidianCat, .emeraldDiamond, .goldIngots, .grandMasterCrown:
            return true
        }
    }

    var bossLevel: Int? {
        switch self {
        case .goldenDuck: return 10
        case .obsidianCat: return 20
        case .emeraldDiamond: return 30
        case .goldIngots: return 40
        case .grandMasterCrown: return 50
        default: return nil
        }
    }

    static let regularItems: [LootItem] = [.cashStacks, .coinHoard, .silverGoldBars, .gemsAndKey]
    static let rareItems: [LootItem] = [.goldenDuck, .obsidianCat, .emeraldDiamond, .goldIngots, .grandMasterCrown]

    static func rareReward(forBossLevel level: Int) -> LootItem? {
        switch level {
        case 10: return .goldenDuck
        case 20: return .obsidianCat
        case 30: return .emeraldDiamond
        case 40: return .goldIngots
        case 50: return .grandMasterCrown
        default: return nil
        }
    }

    var shareEmoji: String {
        switch self {
        case .cashStacks: return "💵"
        case .coinHoard: return "🪙"
        case .silverGoldBars: return "🥈"
        case .gemsAndKey: return "🔑"
        case .goldenDuck: return "🦆"
        case .obsidianCat: return "🐱"
        case .emeraldDiamond: return "💎"
        case .goldIngots: return "🏆"
        case .grandMasterCrown: return "👑"
        }
    }
}

/// 5 Chapters × 10 Levels = 50 Campaign Levels, each with its own 3D vault architecture & pin count!
enum VaultChapter: Int, CaseIterable, Identifiable {
    case classicBank = 0      // Levels 1–10  -> 1 digit
    case obsidianStealth = 1  // Levels 11–20 -> 2 digits
    case cyberVault = 2       // Levels 21–30 -> 3 digits
    case royalTreasury = 3    // Levels 31–40 -> 4 digits
    case grandMaster = 4      // Levels 41–50 -> 5 digits

    var id: Int { rawValue }

    var levelRange: ClosedRange<Int> {
        let start = rawValue * VaultConfig.levelsPerChapter + 1
        return start...(start + VaultConfig.levelsPerChapter - 1)
    }

    var rangeLabel: String {
        "\(levelRange.lowerBound)–\(levelRange.upperBound)"
    }

    var pinCount: Int {
        rawValue + 1
    }

    var maxAttempts: Int {
        pinCount >= 4 ? 4 : 3
    }

    /// Time threshold (in seconds) required to earn the speed star on this chapter's levels.
    var speedStarTimeLimit: TimeInterval {
        switch self {
        case .classicBank: return 8.0      // 1 digit
        case .obsidianStealth: return 15.0 // 2 digits
        case .cyberVault: return 22.0      // 3 digits
        case .royalTreasury: return 30.0   // 4 digits
        case .grandMaster: return 38.0     // 5 digits
        }
    }

    var accentColor: Color {
        switch self {
        case .classicBank: return Color(red: 0.96, green: 0.74, blue: 0.26)
        case .obsidianStealth: return Color(red: 0.74, green: 0.80, blue: 0.92)
        case .cyberVault: return Color(red: 0.16, green: 0.95, blue: 0.82)
        case .royalTreasury: return Color(red: 1.0, green: 0.82, blue: 0.30)
        case .grandMaster: return Color(red: 0.20, green: 0.96, blue: 0.60)
        }
    }

    var surfaceColor: Color {
        switch self {
        case .classicBank: return Color(red: 0.22, green: 0.26, blue: 0.34)
        case .obsidianStealth: return Color(red: 0.11, green: 0.12, blue: 0.16)
        case .cyberVault: return Color(red: 0.11, green: 0.17, blue: 0.24)
        case .royalTreasury: return Color(red: 0.62, green: 0.44, blue: 0.14)
        case .grandMaster: return Color(red: 0.09, green: 0.22, blue: 0.18)
        }
    }

    static func forLevel(_ level: Int) -> VaultChapter {
        let clamped = max(1, min(VaultConfig.totalLevels, level))
        let idx = (clamped - 1) / VaultConfig.levelsPerChapter
        return VaultChapter(rawValue: idx) ?? .classicBank
    }
}

enum GamePhase: Equatable {
    case playing
    case unlocking
    case cracked
    case failed
}

enum FeedbackFlash: Equatable {
    case none
    case lockSuccess
    case wrongAttempt
}

/// Gameplay mutators used on Endless Mode levels (51, 52, 53… ∞) so every vault feels fresh!
enum VaultModifier: String, CaseIterable, Identifiable, Hashable {
    case blindDial       // Dial numerals & center readout hidden — pure trackpad touch!
    case alarmTimer      // Countdown timer before security alarm trips
    case oneShot         // Only 1 attempt — zero room for error
    case noApproachTicks // Approach warning tick at ±1 removed — pinpoint precision only
    case decoyPin        // False mechanical click hidden on the dial to bait rushed locks

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .blindDial: return "eye.slash.fill"
        case .alarmTimer: return "timer"
        case .oneShot: return "exclamationmark.triangle.fill"
        case .noApproachTicks: return "scope"
        case .decoyPin: return "bolt.slash.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .blindDial: return Color(red: 0.74, green: 0.50, blue: 1.0)
        case .alarmTimer: return Color(red: 1.0, green: 0.62, blue: 0.24)
        case .oneShot: return Color(red: 1.0, green: 0.34, blue: 0.38)
        case .noApproachTicks: return Color(red: 0.30, green: 0.84, blue: 1.0)
        case .decoyPin: return Color(red: 0.99, green: 0.80, blue: 0.28)
        }
    }
}

/// Deterministic procedural blueprint for any Endless Level (51, 52, 53… ∞).
struct EndlessLevelSpec {
    let level: Int
    let chapter: VaultChapter
    let pinCount: Int
    let modifiers: [VaultModifier]
    let timeLimitSeconds: TimeInterval?
    let maxAttempts: Int
    let isBossLevel: Bool

    static func spec(forEndlessLevel level: Int) -> EndlessLevelSpec {
        let clamped = max(VaultConfig.totalLevels + 1, level)
        let step = clamped - VaultConfig.totalLevels // 1, 2, 3, ...

        // Deterministic hash mixer so each level number (51, 52, …) has a consistent identity
        var state = UInt64(clamped) &* 0x9E3779B97F4A7C15 ^ 0xBF58476D1CE4E5B9
        func nextRand() -> UInt64 {
            state &+= 0x9E3779B97F4A7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
            z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
            return z ^ (z >> 31)
        }

        // Cycle cleanly through all 5 distinct 3D safe models!
        let allChapters = VaultChapter.allCases
        let chapter = allChapters[(step - 1) % allChapters.count]
        let isBoss = (clamped % 5 == 0)

        // Pin length scales smoothly: 3–4 pins early (51–55), 4–5 pins mid (56–65), 5 pins on bosses & 66+
        let pinCount: Int
        if isBoss || step >= 16 {
            pinCount = 5
        } else if step <= 5 {
            pinCount = 3 + Int(nextRand() % 2) // 3 or 4
        } else {
            pinCount = 4 + Int(nextRand() % 2) // 4 or 5
        }

        // Pick 1 modifier on levels 51–59, and 2 non-conflicting modifiers on 60+ (or boss levels)!
        let desiredModCount = (step >= 10 || isBoss) ? 2 : 1
        var pool = VaultModifier.allCases
        var chosen: [VaultModifier] = []

        // Guarantee Blind Dial on first endless level (51) so player immediately feels the twist!
        if step == 1 {
            chosen.append(.blindDial)
        } else {
            while chosen.count < desiredModCount && !pool.isEmpty {
                let idx = Int(nextRand() % UInt64(pool.count))
                let pick = pool.remove(at: idx)
                // Avoid stacking decoyPin + noApproachTicks simultaneously (keep tactile fairness!)
                if pick == .decoyPin && chosen.contains(.noApproachTicks) { continue }
                if pick == .noApproachTicks && chosen.contains(.decoyPin) { continue }
                chosen.append(pick)
            }
        }

        let hasTimer = chosen.contains(.alarmTimer)
        let hasOneShot = chosen.contains(.oneShot)
        // Fair countdown budget: ~8.5s per digit + 6s buffer (slightly tighter at very high levels)
        let highLevelTrim = Double(min(6, step / 15))
        let timeLimit: TimeInterval? = hasTimer ? max(18.0, Double(pinCount) * 8.5 + 6.0 - highLevelTrim) : nil
        let maxAttempts = hasOneShot ? 1 : (pinCount >= 4 ? 4 : 3)

        return EndlessLevelSpec(
            level: clamped,
            chapter: chapter,
            pinCount: pinCount,
            modifiers: chosen,
            timeLimitSeconds: timeLimit,
            maxAttempts: maxAttempts,
            isBossLevel: isBoss
        )
    }
}

// MARK: - Deterministic Daily Vault Seed Generator

enum DailyVaultSeed {
    struct DailySpec {
        let dayNumber: Int
        let dateKey: String
        let combination: [Int]
        let loot: LootItem
        let chapter: VaultChapter
    }

    static func todaySpec(now: Date = Date()) -> DailySpec {
        let cal = Calendar(identifier: .gregorian)
        let comps = cal.dateComponents([.year, .month, .day], from: now)
        let year = comps.year ?? 2026
        let month = comps.month ?? 12
        let day = comps.day ?? 30
        let dateKey = String(format: "%04d-%02d-%02d", year, month, day)

        var epochComps = DateComponents()
        epochComps.year = 2026
        epochComps.month = 12
        epochComps.day = 15
        let epoch = cal.date(from: epochComps) ?? now
        let startOfToday = cal.startOfDay(for: now)
        let diffDays = cal.dateComponents([.day], from: epoch, to: startOfToday).day ?? 14
        let dayNumber = max(1, diffDays + 1)

        var state = UInt64(year * 10000 + month * 100 + day) &* 0x9E3779B97F4A7C15
        func nextRand() -> UInt64 {
            state &+= 0x9E3779B97F4A7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
            z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
            return z ^ (z >> 31)
        }

        // Daily Vault is always a crisp 3-digit challenge with rotating chapter theme!
        var combo: [Int] = []
        for _ in 0..<3 {
            var candidate = Int(nextRand() % UInt64(VaultConfig.tickCount))
            var tries = 0
            while tries < 40 {
                let prev = combo.last ?? 0
                let d = abs(prev - candidate)
                let dist = min(d, VaultConfig.tickCount - d)
                if dist >= 18 && !combo.contains(candidate) {
                    break
                }
                candidate = Int(nextRand() % UInt64(VaultConfig.tickCount))
                tries += 1
            }
            combo.append(candidate)
        }

        let allLoot = LootItem.rareItems
        let loot = allLoot[Int(nextRand() % UInt64(allLoot.count))]
        let allChapters = VaultChapter.allCases
        let chapter = allChapters[Int(nextRand() % UInt64(allChapters.count))]
        return DailySpec(dayNumber: dayNumber, dateKey: dateKey, combination: combo, loot: loot, chapter: chapter)
    }
}
