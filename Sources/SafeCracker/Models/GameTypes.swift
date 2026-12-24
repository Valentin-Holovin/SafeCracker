import Foundation
import SwiftUI

enum VaultConfig {
    static let tickCount: Int = 100      // 0...99
    static let pinCount: Int = 3         // 3 secret numbers
    static let maxAttempts: Int = 3
    static let majorLabelStep: Int = 10  // 0, 10, 20 ... 90
    static let mediumTickStep: Int = 5   // 5, 15, 25 ... 95
}

enum TurnDirection: Equatable {
    case clockwise
    case counterClockwise

    var label: String {
        switch self {
        case .clockwise: return "TURN CLOCKWISE"
        case .counterClockwise: return "TURN COUNTER-CLOCKWISE"
        }
    }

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

    var title: String {
        switch self {
        case .goldenDuck: return "GOLDEN DUCKY"
        case .goldIngots: return "BULLION STACK"
        case .emeraldDiamond: return "VAULT CRYSTAL"
        case .obsidianCat: return "LUCKY VAULT CAT"
        }
    }

    var subtitle: String {
        switch self {
        case .goldenDuck: return "24K Squeaky Legend"
        case .goldIngots: return "999.9 Pure Low-Poly Gold"
        case .emeraldDiamond: return "Priceless Faceted Gem"
        case .obsidianCat: return "Purrs at 25.75 Hz"
        }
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
    case warm
    case hotPin
}
