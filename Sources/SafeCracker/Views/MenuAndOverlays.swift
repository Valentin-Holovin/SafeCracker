import SwiftUI

/// Chunky low-poly 24K gold hero PLAY button with subtle faceted triangle shading.
struct FacetedHeroPlayButton: View {
    let title: String
    let subtitleBadge: String?
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            ZStack {
                // Rich gold gradient base
                CutCornerShape(cut: 11)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 1.0, green: 0.86, blue: 0.44),
                                Color(red: 0.94, green: 0.70, blue: 0.21),
                                Color(red: 0.79, green: 0.54, blue: 0.14)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                // Subtle low-poly diagonal diamond facet triangles inside the gold surface
                Canvas { ctx, size in
                    let cols = 6
                    let step = size.width / CGFloat(cols)
                    for i in 0..<cols {
                        let x0 = CGFloat(i) * step
                        let x1 = x0 + step
                        let xm = (x0 + x1) * 0.5
                        var topTri = Path()
                        topTri.move(to: CGPoint(x: x0, y: 0))
                        topTri.addLine(to: CGPoint(x: x1, y: 0))
                        topTri.addLine(to: CGPoint(x: xm, y: size.height * 0.55))
                        topTri.closeSubpath()
                        ctx.fill(topTri, with: .color(Color.white.opacity(i % 2 == 0 ? 0.14 : 0.06)))

                        var botTri = Path()
                        botTri.move(to: CGPoint(x: x0, y: size.height))
                        botTri.addLine(to: CGPoint(x: x1, y: size.height))
                        botTri.addLine(to: CGPoint(x: xm, y: size.height * 0.45))
                        botTri.closeSubpath()
                        ctx.fill(botTri, with: .color(Color.black.opacity(i % 2 == 0 ? 0.05 : 0.11)))
                    }
                }
                .clipShape(CutCornerShape(cut: 11))
                .drawingGroup(opaque: false)

                // Bevel rim border
                CutCornerShape(cut: 11)
                    .strokeBorder(
                        Color(red: 1.0, green: 0.94, blue: 0.70).opacity(isHovered ? 0.95 : 0.70),
                        lineWidth: 1.5
                    )

                HStack(spacing: 10) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 16, weight: .black))
                    Text(title)
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .tracking(2.0)
                    if let badge = subtitleBadge {
                        Text(badge)
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                            .foregroundStyle(Color(red: 0.99, green: 0.84, blue: 0.40))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(CutCornerShape(cut: 4).fill(Color(red: 0.10, green: 0.12, blue: 0.17).opacity(0.88)))
                    }
                }
                .foregroundStyle(Color(red: 0.10, green: 0.12, blue: 0.17))
            }
            .frame(height: 52)
            .shadow(color: Color(red: 0.96, green: 0.72, blue: 0.20).opacity(isHovered ? 0.52 : 0.28), radius: isHovered ? 16 : 9, y: 4)
            .scaleEffect(isHovered ? 1.018 : 1.0)
        }
        .buttonStyle(.plain)
        .macHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.14), value: isHovered)
    }
}

/// Sleek dark chamfered secondary menu button (DAILY VAULT / TROPHIES).
struct MenuSecondaryButton: View {
    let iconName: String
    let iconColor: Color
    let title: String
    let badgeText: String
    let badgeColor: Color
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: iconName)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(iconColor)
                    .shadow(color: iconColor.opacity(0.5), radius: 4)

                Text(title)
                    .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                    .tracking(0.4)
                    .foregroundStyle(Color.white.opacity(0.92))
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)

                Spacer(minLength: 3)

                Text(badgeText)
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Color(red: 0.08, green: 0.10, blue: 0.14))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 5.5)
                    .padding(.vertical, 3)
                    .background(CutCornerShape(cut: 3).fill(badgeColor))
            }
            .padding(.horizontal, 9.5)
            .frame(height: 44)
            .background(
                CutCornerShape(cut: 9)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.19, green: 0.22, blue: 0.30).opacity(isHovered ? 1.0 : 0.90),
                                Color(red: 0.12, green: 0.14, blue: 0.20)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                CutCornerShape(cut: 9)
                    .strokeBorder(
                        isHovered ? badgeColor.opacity(0.65) : Color.white.opacity(0.14),
                        lineWidth: 1.2
                    )
            )
            .scaleEffect(isHovered ? 1.015 : 1.0)
        }
        .buttonStyle(.plain)
        .macHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.13), value: isHovered)
    }
}

/// Sleek chamfered settings modal with 2x4 8-language grid + Sound & Pin switches (matches approved showcase!).
struct SettingsOverlayView: View {
    @ObservedObject var engine: SafeGameEngine

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        let l = engine.l10n
        ZStack {
            Color(red: 0.04, green: 0.05, blue: 0.09)
                .opacity(0.76)
                .ignoresSafeArea()
                .onTapGesture { engine.toggleSettings() }

            VStack(spacing: 16) {
                // Header with close button
                ZStack {
                    Text(l.settingsTitle)
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .tracking(2.0)
                        .foregroundStyle(Color(red: 0.99, green: 0.80, blue: 0.30))

                    HStack {
                        Spacer()
                        Button(action: { engine.toggleSettings() }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color.white.opacity(0.65))
                                .frame(width: 26, height: 26)
                                .background(Color.white.opacity(0.06))
                                .clipShape(CutCornerShape(cut: 4))
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Language section
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "globe")
                            .font(.system(size: 12, weight: .semibold))
                        Text(l.languageHeader)
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .tracking(1.2)
                    }
                    .foregroundStyle(Color.white.opacity(0.55))

                    LazyVGrid(columns: columns, spacing: 8) {
                        ForEach(AppLanguage.allCases) { lang in
                            let isSelected = (engine.language == lang)
                            Button(action: { engine.setLanguage(lang) }) {
                                HStack(spacing: 6) {
                                    Text(lang.displayName)
                                        .font(.system(size: 12.5, weight: isSelected ? .bold : .medium, design: .rounded))
                                        .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.78))
                                    if isSelected {
                                        DiamondShape()
                                            .fill(Color(red: 0.18, green: 0.95, blue: 0.62))
                                            .frame(width: 7, height: 7)
                                            .shadow(color: Color(red: 0.18, green: 0.95, blue: 0.62).opacity(0.85), radius: 4)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 36)
                                .background(
                                    CutCornerShape(cut: 6)
                                        .fill(
                                            isSelected
                                                ? Color(red: 0.96, green: 0.74, blue: 0.26).opacity(0.18)
                                                : Color(red: 0.16, green: 0.19, blue: 0.26).opacity(0.85)
                                        )
                                )
                                .overlay(
                                    CutCornerShape(cut: 6)
                                        .strokeBorder(
                                            isSelected
                                                ? Color(red: 0.99, green: 0.80, blue: 0.30).opacity(0.95)
                                                : Color.white.opacity(0.12),
                                            lineWidth: isSelected ? 1.6 : 1.0
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Rectangle()
                    .fill(Color.white.opacity(0.08))
                    .frame(height: 1)

                // Clean sleek toggles
                VStack(spacing: 10) {
                    settingsToggleRow(
                        label: l.soundEffectsLabel,
                        isOn: Binding(
                            get: { !engine.isMuted },
                            set: { newVal in
                                if engine.isMuted == newVal {
                                    engine.toggleMute()
                                }
                            }
                        )
                    )
                    #if os(macOS)
                    settingsToggleRow(
                        label: l.keepOnTopLabel,
                        isOn: $engine.isPinnedOnTop
                    )
                    #endif

                    if engine.gameCenter.isAuthenticated {
                        Button(action: { engine.gameCenter.presentDashboard() }) {
                            HStack(spacing: 8) {
                                Image(systemName: "trophy.fill")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(Color(red: 0.99, green: 0.80, blue: 0.30))
                                Text(l.gameCenterButtonLabel)
                                    .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                                    .tracking(0.8)
                                    .foregroundStyle(Color.white.opacity(0.92))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(Color.white.opacity(0.45))
                            }
                            .padding(.horizontal, 12)
                            .frame(height: 36)
                            .background(CutCornerShape(cut: 6).fill(Color.white.opacity(0.06)))
                            .overlay(CutCornerShape(cut: 6).strokeBorder(Color(red: 0.99, green: 0.80, blue: 0.30).opacity(0.45), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }

                FacetedGoldButton(
                    title: l.doneButton,
                    tint: Color(red: 0.96, green: 0.74, blue: 0.26)
                ) {
                    engine.toggleSettings()
                }
                .padding(.top, 2)
            }
            .padding(20)
            .frame(maxWidth: 348)
            .background(
                CutCornerShape(cut: 16)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.14, green: 0.17, blue: 0.24),
                                Color(red: 0.09, green: 0.11, blue: 0.17)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                CutCornerShape(cut: 16)
                    .strokeBorder(Color(red: 0.98, green: 0.76, blue: 0.28).opacity(0.62), lineWidth: 1.5)
            )
            .shadow(color: Color.black.opacity(0.72), radius: 30, y: 12)
            .padding(.horizontal, 16)
        }
    }

    private func settingsToggleRow(label: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                .tracking(0.6)
                .foregroundStyle(Color.white.opacity(0.78))
            Spacer()
            Toggle("", isOn: isOn)
                .toggleStyle(.switch)
                .labelsHidden()
                .tint(Color(red: 0.18, green: 0.92, blue: 0.60))
                .controlSize(.small)
        }
    }
}

/// Compact localized How-To-Play guide modal.
struct HowToPlayOverlayView: View {
    let l10n: L10n
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.06, blue: 0.10)
                .opacity(0.80)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text(l10n.guideTitle)
                        .font(.system(size: 15, weight: .black, design: .rounded))
                        .tracking(1.4)
                        .foregroundStyle(Color(red: 0.99, green: 0.82, blue: 0.34))
                        .multilineTextAlignment(.center)

                    #if os(iOS)
                    Text(l10n.iosGuideSubtitle)
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.62))
                        .multilineTextAlignment(.center)
                    #else
                    Text(l10n.guideSubtitle)
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.62))
                        .multilineTextAlignment(.center)
                    #endif
                }

                VStack(alignment: .leading, spacing: 12) {
                    #if os(iOS)
                    guideRow(
                        icon: "arrow.triangle.2.circlepath",
                        tint: Color(red: 0.45, green: 0.78, blue: 1.0),
                        title: l10n.guideStep1Title,
                        detail: l10n.iosGuideStep1Detail
                    )
                    #else
                    guideRow(
                        icon: "arrow.triangle.2.circlepath",
                        tint: Color(red: 0.45, green: 0.78, blue: 1.0),
                        title: l10n.guideStep1Title,
                        detail: l10n.guideStep1Detail
                    )
                    #endif

                    guideRow(
                        icon: "waveform.path.ecg",
                        tint: Color(red: 0.98, green: 0.78, blue: 0.26),
                        title: l10n.guideStep2Title,
                        detail: l10n.guideStep2Detail
                    )

                    #if os(iOS)
                    guideRow(
                        icon: "hand.tap.fill",
                        tint: Color(red: 0.18, green: 0.94, blue: 0.62),
                        title: l10n.guideStep3Title,
                        detail: l10n.iosGuideStep3Detail
                    )
                    #else
                    guideRow(
                        icon: "hand.tap.fill",
                        tint: Color(red: 0.18, green: 0.94, blue: 0.62),
                        title: l10n.guideStep3Title,
                        detail: l10n.guideStep3Detail
                    )
                    #endif
                }
                .padding(.vertical, 4)

                FacetedGoldButton(
                    title: l10n.startCrackingButton,
                    tint: Color(red: 0.96, green: 0.74, blue: 0.26),
                    action: onDismiss
                )
            }
            .padding(22)
            .frame(maxWidth: 364)
            .background(
                CutCornerShape(cut: 16)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.15, green: 0.18, blue: 0.26),
                                Color(red: 0.10, green: 0.12, blue: 0.18)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                CutCornerShape(cut: 16)
                    .strokeBorder(Color(red: 0.98, green: 0.76, blue: 0.28).opacity(0.55), lineWidth: 1.5)
            )
            .shadow(color: Color.black.opacity(0.65), radius: 28, y: 12)
            .padding(.horizontal, 16)
        }
    }

    private func guideRow(icon: String, tint: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                CutCornerShape(cut: 6)
                    .fill(tint.opacity(0.16))
                    .overlay(CutCornerShape(cut: 6).strokeBorder(tint.opacity(0.45), lineWidth: 1))
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(tint)
            }
            .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.95))
                Text(detail)
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.62))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Bottom 2-tab panel for the dedicated 3D Showcase screen:
/// Tab 1: All 9 3D Trophies (4 regular + 5 boss relics with live 360° spin!)
/// Tab 2: 5 Star-Unlocked 3D Dial Styles (0★ / 30★ / 75★ / 150★ / 250★ with live 3D close-up & test-spin!)
struct TrophiesBottomPanel: View {
    @ObservedObject var engine: SafeGameEngine
    var compact: Bool = false

    var body: some View {
        let l = engine.l10n
        VStack(spacing: compact ? 8 : 11) {
            // 2-Tab Selector: TROPHIES (0/9) | DIAL STYLES (1/5)
            HStack(spacing: 8) {
                showcaseTabButton(
                    icon: "trophy.fill",
                    title: l.showcaseTabTrophies,
                    badge: "\(engine.discoveredLoot.count)/\(LootItem.allCases.count)",
                    tint: Color(red: 0.99, green: 0.80, blue: 0.30),
                    isSelected: engine.showcaseTab == .trophies
                ) {
                    engine.selectShowcaseTab(.trophies)
                }

                showcaseTabButton(
                    icon: "dial.medium.fill",
                    title: l.showcaseTabDials,
                    badge: "\(engine.unlockedDialStylesCount)/\(DialStyle.allCases.count)",
                    tint: Color(red: 0.20, green: 0.94, blue: 0.82),
                    isSelected: engine.showcaseTab == .dialStyles
                ) {
                    engine.selectShowcaseTab(.dialStyles)
                }
            }

            if engine.showcaseTab == .trophies {
                trophiesContent(l: l)
            } else {
                dialStylesContent(l: l)
            }
        }
        .padding(.horizontal, compact ? 14 : 18)
    }

    private func showcaseTabButton(
        icon: String,
        title: String,
        badge: String,
        tint: Color,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(isSelected ? tint : Color.white.opacity(0.45))

                Text(title)
                    .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                    .tracking(0.6)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.56))

                Spacer(minLength: 2)

                Text(badge)
                    .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                    .foregroundStyle(isSelected ? Color(red: 0.08, green: 0.10, blue: 0.14) : Color.white.opacity(0.62))
                    .fixedSize(horizontal: true, vertical: false)
                    .padding(.horizontal, 5.5)
                    .padding(.vertical, 2)
                    .background(CutCornerShape(cut: 3).fill(isSelected ? tint : Color.white.opacity(0.10)))
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(height: compact ? 32 : 35)
            .background(CutCornerShape(cut: 7).fill(isSelected ? tint.opacity(0.16) : Color.white.opacity(0.05)))
            .overlay(
                CutCornerShape(cut: 7)
                    .strokeBorder(isSelected ? tint.opacity(0.85) : Color.white.opacity(0.12), lineWidth: isSelected ? 1.4 : 1.0)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func trophiesContent(l: L10n) -> some View {
        let item = engine.trophyInspectItem
        let isUnlocked = engine.discoveredLoot.contains(item)
        let cardH: CGFloat = compact ? 44 : 50

        VStack(spacing: compact ? 7 : 10) {
            VStack(spacing: 3) {
                HStack(spacing: 6) {
                    if item.isRare {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 11, weight: .black))
                            .foregroundStyle(Color(red: 0.99, green: 0.80, blue: 0.30))
                    }
                    Text(isUnlocked ? l.lootTitle(item) : l.lockedTreasureTitle)
                        .font(.system(size: compact ? 14.5 : 16, weight: .black, design: .rounded))
                        .tracking(1.1)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(
                            isUnlocked
                                ? (item.isRare ? Color(red: 0.99, green: 0.80, blue: 0.30) : Color(red: 0.45, green: 0.84, blue: 1.0))
                                : Color.white.opacity(0.58)
                        )
                }

                Text(isUnlocked ? "\(l.lootSubtitle(item))  •  \(l.inspect3DHint)" : l.lockedLootHint(for: item))
                    .font(.system(size: compact ? 10 : 10.5, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.60))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .multilineTextAlignment(.center)
            }

            // Row 1: 4 Regular Vault Treasures
            VStack(alignment: .leading, spacing: 4) {
                Text(l.regularTreasuresHeader)
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(Color.white.opacity(0.42))

                HStack(spacing: compact ? 6 : 8) {
                    ForEach(LootItem.regularItems) { candidate in
                        trophyTile(candidate, selected: candidate == item, height: cardH)
                    }
                }
            }

            // Row 2: 5 Rare Boss Relics
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Color(red: 0.99, green: 0.80, blue: 0.30).opacity(0.85))
                    Text(l.rareBossRelicsHeader)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(1.0)
                        .foregroundStyle(Color(red: 0.99, green: 0.80, blue: 0.30).opacity(0.78))
                }

                HStack(spacing: compact ? 5 : 7) {
                    ForEach(LootItem.rareItems) { candidate in
                        trophyTile(candidate, selected: candidate == item, height: cardH)
                    }
                }
            }
        }
    }

    private func trophyTile(_ candidate: LootItem, selected: Bool, height: CGFloat) -> some View {
        let unlocked = engine.discoveredLoot.contains(candidate)
        let accent = candidate.isRare
            ? Color(red: 0.99, green: 0.80, blue: 0.30)
            : Color(red: 0.42, green: 0.82, blue: 1.0)

        return Button(action: { engine.selectTrophyInGallery(candidate) }) {
            VStack(spacing: 2) {
                if unlocked {
                    Text(candidate.shareEmoji)
                        .font(.system(size: compact ? 16 : 18))
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: compact ? 11 : 12.5, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.30))
                }

                if let bossLv = candidate.bossLevel {
                    Text("\(bossLv)")
                        .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(unlocked ? accent : Color.white.opacity(0.36))
                } else {
                    DiamondShape()
                        .fill(unlocked ? accent : Color.white.opacity(0.14))
                        .frame(width: 5, height: 5)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(
                CutCornerShape(cut: 7)
                    .fill(
                        selected
                            ? accent.opacity(0.18)
                            : Color(red: 0.14, green: 0.17, blue: 0.24)
                    )
            )
            .overlay(
                CutCornerShape(cut: 7)
                    .strokeBorder(
                        selected
                            ? accent.opacity(0.95)
                            : Color.white.opacity(unlocked ? 0.22 : 0.10),
                        lineWidth: selected ? 1.7 : 1.0
                    )
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func dialStylesContent(l: L10n) -> some View {
        let style = engine.previewedDialStyle
        let unlocked = engine.isDialStyleUnlocked(style)
        let equipped = (engine.selectedDialStyle == style)

        VStack(spacing: compact ? 9 : 12) {
            VStack(spacing: 4) {
                HStack(spacing: 6) {
                    Text(l.dialStyleName(style).uppercased())
                        .font(.system(size: compact ? 14.5 : 16, weight: .black, design: .rounded))
                        .tracking(1.1)
                        .foregroundStyle(style.accentColor)

                    if equipped {
                        Text(l.dialEquippedLabel)
                            .font(.system(size: 8.5, weight: .black, design: .monospaced))
                            .foregroundStyle(Color(red: 0.08, green: 0.10, blue: 0.14))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(CutCornerShape(cut: 3).fill(Color(red: 0.18, green: 0.94, blue: 0.62)))
                    }
                }

                Text(unlocked ? l.inspect3DHint : l.unlockAtStarsLabel(style.requiredStars))
                    .font(.system(size: compact ? 10 : 10.5, weight: .medium, design: .rounded))
                    .foregroundStyle(unlocked ? Color.white.opacity(0.62) : Color(red: 0.99, green: 0.80, blue: 0.30).opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            HStack(spacing: compact ? 6 : 8) {
                ForEach(DialStyle.allCases) { candidate in
                    let isUnlocked = engine.isDialStyleUnlocked(candidate)
                    let isEquipped = (engine.selectedDialStyle == candidate)
                    let isPreviewed = (engine.previewedDialStyle == candidate)

                    Button(action: { engine.selectDialStyleInShowcase(candidate) }) {
                        VStack(spacing: compact ? 4 : 6) {
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: candidate.swatchColors,
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: compact ? 28 : 32, height: compact ? 28 : 32)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(candidate.accentColor.opacity(isUnlocked ? 0.95 : 0.45), lineWidth: 1.8)
                                    )
                                    .shadow(color: isPreviewed ? candidate.accentColor.opacity(0.55) : .clear, radius: 6)

                                if isEquipped {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 11, weight: .black))
                                        .foregroundStyle(Color.white)
                                        .shadow(color: Color.black.opacity(0.7), radius: 2)
                                } else if !isUnlocked {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(Color.white.opacity(0.78))
                                }
                            }

                            HStack(spacing: 2) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 7.5, weight: .bold))
                                Text("\(candidate.requiredStars)")
                                    .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                            }
                            .foregroundStyle(
                                isUnlocked
                                    ? Color(red: 0.99, green: 0.80, blue: 0.30)
                                    : Color.white.opacity(0.45)
                            )
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: compact ? 64 : 74)
                        .background(
                            CutCornerShape(cut: 8)
                                .fill(
                                    isPreviewed
                                        ? candidate.accentColor.opacity(0.16)
                                        : Color(red: 0.14, green: 0.17, blue: 0.24)
                                )
                        )
                        .overlay(
                            CutCornerShape(cut: 8)
                                .strokeBorder(
                                    isPreviewed
                                        ? candidate.accentColor.opacity(0.95)
                                        : Color.white.opacity(isUnlocked ? 0.20 : 0.10),
                                    lineWidth: isPreviewed ? 1.8 : 1.0
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

/// Layout density tiers for the 5x5 campaign level grid across macOS, iPhone SE 3, iPhone 13 mini, and larger iPhones.
enum LevelsGridDensity {
    case regular
    case mini
    case ultraCompact
}

/// 125-Level Campaign selector: 5 Chapter tabs (1–25 .. 101–125) + crisp 5x5 chamfered level grid!
struct LevelsBottomPanel: View {
    @ObservedObject var engine: SafeGameEngine
    var density: LevelsGridDensity = .regular

    private var gridSpacing: CGFloat {
        #if os(macOS)
        return 6
        #else
        switch density {
        case .ultraCompact: return 5.5
        case .mini: return 7
        case .regular: return 8
        }
        #endif
    }

    private var tileHeight: CGFloat {
        #if os(macOS)
        return 46
        #else
        switch density {
        case .ultraCompact: return 48
        case .mini: return 53
        case .regular: return 56
        }
        #endif
    }

    private var sectionSpacing: CGFloat {
        switch density {
        case .ultraCompact: return 7
        case .mini: return 9
        case .regular: return 11
        }
    }

    private var horizontalPadding: CGFloat {
        density == .regular ? 18 : 14
    }

    private var gridColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: gridSpacing), count: 5)
    }

    var body: some View {
        let l = engine.l10n
        let chapter = engine.selectedChapterTab
        let levels = Array(chapter.levelRange)

        VStack(spacing: sectionSpacing) {
            // Chapter title + digit count badge
            HStack(spacing: 8) {
                DiamondShape()
                    .fill(chapter.accentColor)
                    .frame(width: 9, height: 9)
                    .shadow(color: chapter.accentColor.opacity(0.8), radius: 4)

                Text(l.chapterName(chapter).uppercased())
                    .font(.system(size: 13.5, weight: .black, design: .rounded))
                    .tracking(1.1)
                    .foregroundStyle(Color.white.opacity(0.95))
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)

                Text(l.pinCountLabel(chapter.pinCount))
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Color(red: 0.08, green: 0.10, blue: 0.14))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(CutCornerShape(cut: 4).fill(chapter.accentColor))

                HStack(spacing: 3) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 9, weight: .bold))
                    Text("\(engine.starsForChapter(chapter))/\(VaultConfig.levelsPerChapter * VaultConfig.maxStarsPerLevel)")
                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                }
                .foregroundStyle(Color(red: 0.99, green: 0.80, blue: 0.30))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(CutCornerShape(cut: 4).fill(Color(red: 0.99, green: 0.80, blue: 0.30).opacity(0.14)))
            }

            // 5 Chapter Tabs (1–25, 26–50, 51–75, 76–100, 101–125)
            HStack(spacing: 6) {
                ForEach(VaultChapter.allCases) { tab in
                    let isSelected = (tab == chapter)
                    let tabUnlocked = engine.highestUnlockedLevel >= tab.levelRange.lowerBound
                    Button(action: { engine.selectChapterTab(tab) }) {
                        VStack(spacing: 3) {
                            Text(tab.rangeLabel)
                                .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                                .padding(.horizontal, 2)
                                .foregroundStyle(
                                    isSelected
                                        ? Color.white
                                        : (tabUnlocked ? Color.white.opacity(0.66) : Color.white.opacity(0.32))
                                )

                            // Tiny chapter accent underline indicator
                            Rectangle()
                                .fill(isSelected ? tab.accentColor : Color.clear)
                                .frame(height: 2)
                                .padding(.horizontal, 6)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: density == .ultraCompact ? 27 : 30)
                        .background(
                            CutCornerShape(cut: 5)
                                .fill(isSelected ? tab.accentColor.opacity(0.18) : Color.white.opacity(0.05))
                        )
                        .overlay(
                            CutCornerShape(cut: 5)
                                .strokeBorder(
                                    isSelected ? tab.accentColor.opacity(0.85) : Color.white.opacity(0.11),
                                    lineWidth: isSelected ? 1.4 : 1.0
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // 5x5 Level Tile Grid (bosses 25/50/75/100/125, every 10th timed, every non-boss x5 one-shot!)
            LazyVGrid(columns: gridColumns, spacing: gridSpacing) {
                ForEach(levels, id: \.self) { lv in
                    let completed = engine.completedLevels.contains(lv)
                    let unlocked = engine.isLevelUnlocked(lv)
                    let isNextUp = (lv == engine.highestUnlockedLevel && !completed)
                    let isBoss = (LootItem.rareReward(forBossLevel: lv) != nil)
                    let isTimed = VaultConfig.isTimedLevel(lv)
                    let isOneShot = VaultConfig.isOneShotLevel(lv)
                    let timedOrange = Color(red: 1.0, green: 0.62, blue: 0.24)
                    let oneShotRed = VaultModifier.oneShot.accentColor

                    Button(action: {
                        if unlocked {
                            engine.startCampaignLevel(lv, animatedDoorClose: false)
                        }
                    }) {
                        VStack(spacing: 2) {
                            if isBoss && isTimed {
                                HStack(spacing: 3) {
                                    Image(systemName: "crown.fill")
                                        .font(.system(size: 8.5, weight: .black))
                                        .foregroundStyle(
                                            completed
                                                ? Color(red: 0.14, green: 0.16, blue: 0.20)
                                                : (unlocked ? Color(red: 1.0, green: 0.84, blue: 0.30) : Color(red: 0.98, green: 0.78, blue: 0.28).opacity(0.45))
                                        )
                                    Image(systemName: "timer")
                                        .font(.system(size: 8.5, weight: .black))
                                        .foregroundStyle(
                                            completed
                                                ? Color(red: 0.14, green: 0.16, blue: 0.20)
                                                : (unlocked ? timedOrange : timedOrange.opacity(0.45))
                                        )
                                }
                            } else if isBoss {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 9.5, weight: .black))
                                    .foregroundStyle(
                                        completed
                                            ? Color(red: 0.14, green: 0.16, blue: 0.20)
                                            : (unlocked ? Color(red: 1.0, green: 0.84, blue: 0.30) : Color(red: 0.98, green: 0.78, blue: 0.28).opacity(0.45))
                                    )
                                    .shadow(color: (!completed && unlocked) ? Color(red: 1.0, green: 0.82, blue: 0.24).opacity(0.75) : .clear, radius: 3)
                            } else if isTimed {
                                Image(systemName: "timer")
                                    .font(.system(size: 9.5, weight: .black))
                                    .foregroundStyle(
                                        completed
                                            ? Color(red: 0.14, green: 0.16, blue: 0.20)
                                            : (unlocked ? timedOrange : timedOrange.opacity(0.48))
                                    )
                                    .shadow(color: (!completed && unlocked) ? timedOrange.opacity(0.75) : .clear, radius: 3)
                            } else if isOneShot {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.system(size: 9.0, weight: .black))
                                    .foregroundStyle(
                                        completed
                                            ? Color(red: 0.14, green: 0.16, blue: 0.20)
                                            : (unlocked ? oneShotRed : oneShotRed.opacity(0.48))
                                    )
                                    .shadow(color: (!completed && unlocked) ? oneShotRed.opacity(0.75) : .clear, radius: 3)
                            } else if completed {
                                DiamondShape()
                                    .fill(Color(red: 0.16, green: 0.96, blue: 0.60))
                                    .frame(width: 6, height: 6)
                                    .shadow(color: Color(red: 0.16, green: 0.96, blue: 0.60).opacity(0.9), radius: 3)
                            } else if !unlocked {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(Color.white.opacity(0.28))
                            } else {
                                DiamondShape()
                                    .fill(chapter.accentColor)
                                    .frame(width: 6, height: 6)
                            }

                            Text("\(lv)")
                                .font(.system(size: tileHeight < 50 ? 14.5 : 15.5, weight: .heavy, design: .monospaced))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .foregroundStyle(
                                    completed
                                        ? Color(red: 0.10, green: 0.12, blue: 0.17)
                                        : (unlocked
                                            ? (isBoss
                                                ? Color(red: 1.0, green: 0.88, blue: 0.44)
                                                : (isTimed
                                                    ? Color(red: 1.0, green: 0.78, blue: 0.50)
                                                    : (isOneShot ? Color(red: 1.0, green: 0.62, blue: 0.64) : Color.white)))
                                            : (isTimed
                                                ? timedOrange.opacity(0.40)
                                                : (isOneShot ? oneShotRed.opacity(0.40) : Color.white.opacity(0.28))))
                                )

                            if completed {
                                MiniLevelStarsView(stars: engine.starsForLevel(lv))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: tileHeight)
                        .background(
                            CutCornerShape(cut: 7)
                                .fill(
                                    completed
                                        ? LinearGradient(
                                            colors: [
                                                Color(red: 0.99, green: 0.85, blue: 0.42),
                                                Color(red: 0.86, green: 0.63, blue: 0.16)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                        : LinearGradient(
                                            colors: [
                                                (isBoss
                                                    ? Color(red: 0.24, green: 0.21, blue: 0.16)
                                                    : (isTimed
                                                        ? Color(red: 0.24, green: 0.17, blue: 0.15)
                                                        : (isOneShot ? Color(red: 0.25, green: 0.14, blue: 0.17) : Color(red: 0.17, green: 0.20, blue: 0.28)))).opacity(unlocked ? 1.0 : 0.52),
                                                Color(red: 0.11, green: 0.13, blue: 0.19).opacity(unlocked ? 1.0 : 0.52)
                                            ],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                )
                        )
                        .overlay(
                            CutCornerShape(cut: 7)
                                .strokeBorder(
                                    completed
                                        ? Color(red: 1.0, green: 0.92, blue: 0.62).opacity(0.85)
                                        : (isNextUp
                                            ? chapter.accentColor.opacity(0.95)
                                            : (isBoss
                                                ? Color(red: 0.99, green: 0.80, blue: 0.30).opacity(unlocked ? 0.72 : 0.32)
                                                : (isTimed
                                                    ? timedOrange.opacity(unlocked ? 0.72 : 0.30)
                                                    : (isOneShot ? oneShotRed.opacity(unlocked ? 0.72 : 0.30) : Color.white.opacity(unlocked ? 0.18 : 0.08))))),
                                    lineWidth: (isNextUp || ((isBoss || isTimed || isOneShot) && unlocked)) ? 1.6 : 1.0
                                )
                        )
                        .shadow(
                            color: isNextUp
                                ? chapter.accentColor.opacity(0.32)
                                : ((isBoss || isTimed || isOneShot) && unlocked && !completed
                                    ? (isBoss ? Color(red: 0.98, green: 0.76, blue: 0.24) : (isTimed ? timedOrange : oneShotRed)).opacity(0.24)
                                    : .clear),
                            radius: 7
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(!unlocked)
                    .platformTooltip(engine.levelBestTimes[lv].map { String(format: "%@: %.1fs", l.bestLabel, $0) } ?? "")
                }
            }
        }
        .padding(.horizontal, horizontalPadding)
    }
}
