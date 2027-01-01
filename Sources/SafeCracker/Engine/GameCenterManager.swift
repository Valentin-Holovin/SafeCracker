import Foundation
import GameKit
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// Native Apple Game Center integration (100% public GameKit SDK).
/// Works safely with both Personal Team builds (graceful no-op when capability is not enabled yet)
/// and paid App Store Developer builds (leaderboards + achievements automatically go live once
/// the Game Center capability is toggled on in Signing & Capabilities and IDs are added in App Store Connect).
@MainActor
final class GameCenterManager: NSObject, ObservableObject {
    static let shared = GameCenterManager()

    @Published private(set) var isAuthenticated: Bool = false
    @Published private(set) var playerDisplayName: String?

    enum LeaderboardID {
        static let totalStars = "safecracker_total_stars"
        static let vaultsCracked = "safecracker_vaults_cracked"
    }

    enum AchievementID {
        static let firstCrack = "safecracker_first_crack"
        static let streak5 = "safecracker_streak_5"
        static let chapter1Boss = "safecracker_chapter1_boss"
        static let allRareRelics = "safecracker_all_rare_relics"
        static let stars100 = "safecracker_stars_100"
        static let fortKnoxMaster = "safecracker_fort_knox_master"
    }

    private var didStartAuth = false

    func authenticateIfAvailable() {
        guard !didStartAuth else { return }
        didStartAuth = true

        let localPlayer = GKLocalPlayer.local
        localPlayer.authenticateHandler = { [weak self] viewController, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let vc = viewController {
                    #if os(iOS)
                    Self.topViewController()?.present(vc, animated: true)
                    #endif
                    return
                }
                if error != nil {
                    self.isAuthenticated = false
                    self.playerDisplayName = nil
                    return
                }
                self.isAuthenticated = localPlayer.isAuthenticated
                self.playerDisplayName = localPlayer.isAuthenticated ? localPlayer.displayName : nil
            }
        }
    }

    func reportProgress(
        totalStars: Int,
        vaultsCracked: Int,
        currentStreak: Int,
        completedLevels: Set<Int>,
        discoveredLoot: Set<LootItem>
    ) {
        guard isAuthenticated, GKLocalPlayer.local.isAuthenticated else { return }

        Task {
            try? await GKLeaderboard.submitScore(
                totalStars,
                context: 0,
                player: GKLocalPlayer.local,
                leaderboardIDs: [LeaderboardID.totalStars]
            )
            try? await GKLeaderboard.submitScore(
                vaultsCracked,
                context: 0,
                player: GKLocalPlayer.local,
                leaderboardIDs: [LeaderboardID.vaultsCracked]
            )

            var toReport: [GKAchievement] = []
            func add(_ id: String, percent: Double) {
                let clamped = max(0, min(100, percent))
                guard clamped > 0 else { return }
                let ach = GKAchievement(identifier: id)
                ach.percentComplete = clamped
                ach.showsCompletionBanner = true
                toReport.append(ach)
            }

            if vaultsCracked >= 1 {
                add(AchievementID.firstCrack, percent: 100)
            }
            if currentStreak > 0 {
                add(AchievementID.streak5, percent: Double(currentStreak) / 5.0 * 100.0)
            }
            if completedLevels.contains(VaultConfig.levelsPerChapter) {
                add(AchievementID.chapter1Boss, percent: 100)
            }
            let rareFound = LootItem.rareItems.filter { discoveredLoot.contains($0) }.count
            if rareFound > 0 {
                add(AchievementID.allRareRelics, percent: Double(rareFound) / Double(LootItem.rareItems.count) * 100.0)
            }
            if totalStars > 0 {
                add(AchievementID.stars100, percent: Double(totalStars) / 100.0 * 100.0)
            }
            if completedLevels.contains(VaultConfig.totalLevels) {
                add(AchievementID.fortKnoxMaster, percent: 100)
            }

            if !toReport.isEmpty {
                try? await GKAchievement.report(toReport)
            }
        }
    }

    func presentDashboard() {
        guard isAuthenticated, GKLocalPlayer.local.isAuthenticated else { return }
        #if os(iOS)
        let gcVC = GKGameCenterViewController(state: .leaderboards)
        gcVC.gameCenterDelegate = self
        Self.topViewController()?.present(gcVC, animated: true)
        #elseif os(macOS)
        let gcVC = GKGameCenterViewController(state: .leaderboards)
        gcVC.gameCenterDelegate = self
        let dialog = GKDialogController.shared()
        dialog.parentWindow = NSApp.keyWindow
        dialog.present(gcVC)
        #endif
    }

    #if os(iOS)
    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let root = scenes.first(where: { $0.activationState == .foregroundActive })?.windows.first(where: { $0.isKeyWindow })?.rootViewController
            ?? scenes.first?.windows.first?.rootViewController
        var current = root
        while let presented = current?.presentedViewController {
            current = presented
        }
        return current
    }
    #endif
}

extension GameCenterManager: GKGameCenterControllerDelegate {
    nonisolated func gameCenterViewControllerDidFinish(_ gameCenterViewController: GKGameCenterViewController) {
        Task { @MainActor in
            #if os(iOS)
            gameCenterViewController.dismiss(animated: true)
            #elseif os(macOS)
            GKDialogController.shared().dismiss(self)
            #endif
        }
    }
}
