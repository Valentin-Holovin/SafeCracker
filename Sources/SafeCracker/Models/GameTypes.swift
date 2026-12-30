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
    case goldenDuck
    case goldIngots
    case emeraldDiamond
    case obsidianCat

    var id: String { rawValue }

    var shareEmoji: String {
        switch self {
        case .goldenDuck: return "🦆"
        case .goldIngots: return "🪙"
        case .emeraldDiamond: return "💎"
        case .obsidianCat: return "🐱"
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

        let allLoot = LootItem.allCases
        let loot = allLoot[Int(nextRand() % UInt64(allLoot.count))]
        let allChapters = VaultChapter.allCases
        let chapter = allChapters[Int(nextRand() % UInt64(allChapters.count))]
        return DailySpec(dayNumber: dayNumber, dateKey: dateKey, combination: combo, loot: loot, chapter: chapter)
    }
}
