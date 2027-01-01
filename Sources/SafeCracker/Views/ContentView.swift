import SwiftUI

struct ContentView: View {
    @ObservedObject var engine: SafeGameEngine

    var body: some View {
        let l = engine.l10n
        ZStack {
            // Deep low-poly studio slate background
            LinearGradient(
                colors: [
                    Color(red: 0.11, green: 0.13, blue: 0.19),
                    Color(red: 0.08, green: 0.10, blue: 0.15),
                    Color(red: 0.06, green: 0.07, blue: 0.12)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // Subtle faceted geometric studio pattern
            LowPolyBackdropView()
                .ignoresSafeArea()

            // Subtle ambient radial spotlight behind the 3D vault
            RadialGradient(
                colors: [
                    glowBackdropColor.opacity(0.22),
                    Color.clear
                ],
                center: UnitPoint(x: 0.5, y: 0.50),
                startRadius: 20,
                endRadius: 230
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.3), value: engine.screen)
            .animation(.easeInOut(duration: 0.3), value: engine.phase)
            .animation(.easeInOut(duration: 0.2), value: engine.flash)

            VStack(spacing: 0) {
                // Top Header adapts cleanly per screen
                topHeaderBar(l: l)
                    .padding(.top, 10)
                    .padding(.horizontal, 18)

                // Screen-specific upper header content
                if engine.screen == .menu {
                    menuTitleSection(l: l)
                        .padding(.top, 14)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                } else if engine.screen == .playing && (engine.phase == .playing || engine.phase == .unlocking) {
                    tumblerRow
                        .padding(.top, 14)
                        .transition(.opacity.combined(with: .move(edge: .top)))

                    directionBanner(l: l)
                        .padding(.top, 10)
                        .transition(.opacity)

                    if !engine.activeModifiers.isEmpty {
                        endlessModifiersRow(l: l)
                            .padding(.top, 6)
                            .transition(.opacity)
                    }
                }

                // Single persistent live 3D SceneKit Vault Viewport across ALL screens!
                ZStack {
                    VaultInteractiveView(engine: engine)
                        .frame(maxWidth: .infinity)
                        .frame(height: viewportHeight)

                    if engine.screen == .playing && engine.phase == .playing {
                        CenterHubHUDView(readout: engine.dialReadout, isBlind: engine.isBlindModeActive)
                            .transition(.opacity)
                    }
                }
                .padding(.top, engine.screen == .playing && engine.phase == .cracked ? 12 : 2)

                // Screen-specific bottom controls
                switch engine.screen {
                case .menu:
                    menuButtonsSection(l: l)
                        .padding(.horizontal, 18)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))

                    Spacer(minLength: 10)

                    menuFooterBar(l: l)
                        .padding(.horizontal, 18)
                        .padding(.bottom, 14)

                case .playing:
                    if engine.phase == .cracked {
                        victoryOverlay(l: l)
                            .padding(.top, 2)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    } else if engine.phase == .failed {
                        failedOverlay(l: l)
                            .padding(.top, 4)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }

                    Spacer(minLength: 8)

                    Rectangle()
                        .fill(Color.white.opacity(0.07))
                        .frame(height: 1)
                        .padding(.horizontal, 18)
                        .padding(.bottom, 10)

                    gameplayFooterBar(l: l)
                        .padding(.horizontal, 18)
                        .padding(.bottom, 14)

                case .trophies:
                    TrophiesBottomPanel(engine: engine, compact: true)
                        .padding(.top, 4)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    Spacer(minLength: 10)

                case .levels:
                    LevelsBottomPanel(engine: engine)
                        .padding(.top, 4)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    Spacer(minLength: 12)
                }
            }

            // Pulsing crimson edge warning in the final 5 seconds of timed levels (keeps haptics 100% pure!)
            UrgentTimerVignetteView(
                timerModel: engine.timerModel,
                isPlayingActive: engine.screen == .playing && engine.phase == .playing
            )
            .ignoresSafeArea()

            // Low-poly diamond confetti burst on 3-star & Boss victories
            if engine.screen == .playing,
               (engine.phase == .unlocking || engine.phase == .cracked),
               let burstID = engine.celebrationBurstID {
                VictoryConfettiView(burstID: burstID, isBoss: engine.isCurrentLevelBoss || engine.currentLoot.isRare)
                    .ignoresSafeArea()
            }

            // Modals (Settings + 8 Languages & How-To-Play Guide)
            if engine.showSettings {
                SettingsOverlayView(engine: engine)
                    .transition(.opacity)
            } else if engine.showHowToPlay {
                HowToPlayOverlayView(l10n: l) {
                    engine.dismissHowToPlay()
                }
                .transition(.opacity)
            }
        }
        .frame(width: 440, height: 620)
        // Strictly bounded timing curves prevent macOS SwiftUI FluidSpringAnimation from endlessly re-interpolating LinearGradients!
        .animation(.timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.30), value: engine.screen)
        .animation(.timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.28), value: engine.phase)
        .animation(.easeInOut(duration: 0.18), value: engine.showSettings)
        .animation(.easeInOut(duration: 0.18), value: engine.showHowToPlay)
    }

    // MARK: - Top Header Bar

    @ViewBuilder
    private func topHeaderBar(l: L10n) -> some View {
        HStack(spacing: 8) {
            switch engine.screen {
            case .menu:
                // Total Stars & Streak pill
                HStack(spacing: 10) {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color(red: 0.99, green: 0.80, blue: 0.28))
                        Text("\(engine.totalStarsEarned)/\(VaultConfig.maxTotalStars)")
                            .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.92))
                    }
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color(red: 1.0, green: 0.48, blue: 0.22))
                        Text("\(engine.currentStreak)")
                            .font(.system(size: 11.5, weight: .heavy, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.92))
                    }
                }
                .padding(.horizontal, 10)
                .frame(height: 28)
                .background(CutCornerShape(cut: 5).fill(Color.white.opacity(0.06)))
                .overlay(CutCornerShape(cut: 5).strokeBorder(Color.white.opacity(0.13), lineWidth: 1))

            case .playing:
                HStack(spacing: 6) {
                    FacetedIconButton(
                        systemName: "house.fill",
                        isActive: false,
                        activeColor: Color(red: 0.96, green: 0.74, blue: 0.26),
                        tooltip: l.backToMenu
                    ) {
                        engine.returnToMenu()
                    }

                    Text("SAFECRACKER")
                        .font(.system(size: 13.5, weight: .heavy, design: .rounded))
                        .tracking(1.0)
                        .foregroundStyle(Color.white.opacity(0.95))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)

                    if engine.isDailyMode {
                        Text("#\(engine.dailyDayNumber)")
                            .font(.system(size: 10, weight: .black, design: .monospaced))
                            .foregroundStyle(Color(red: 0.08, green: 0.11, blue: 0.14))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(CutCornerShape(cut: 4).fill(Color(red: 0.18, green: 0.94, blue: 0.62)))
                    } else if engine.isEndlessMode {
                        let isBoss = engine.isCurrentLevelBoss
                        let tint = isBoss ? Color(red: 0.99, green: 0.82, blue: 0.30) : Color(red: 0.76, green: 0.54, blue: 1.0)
                        HStack(spacing: 4) {
                            if isBoss {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(Color(red: 0.99, green: 0.82, blue: 0.30))
                            }
                            Text("∞ \(engine.currentLevel)")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundStyle(tint)
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(CutCornerShape(cut: 4).fill(tint.opacity(0.16)))
                        .overlay(CutCornerShape(cut: 4).strokeBorder(tint.opacity(0.65), lineWidth: 1))
                    } else {
                        let isBoss = LootItem.rareReward(forBossLevel: engine.currentLevel) != nil
                        let isTimed = VaultConfig.isTimedLevel(engine.currentLevel)
                        let isOneShot = VaultConfig.isOneShotLevel(engine.currentLevel)
                        let badgeTint = isBoss
                            ? Color(red: 0.99, green: 0.84, blue: 0.36)
                            : (isTimed
                                ? Color(red: 1.0, green: 0.64, blue: 0.26)
                                : (isOneShot ? VaultModifier.oneShot.accentColor : engine.activeChapter.accentColor))
                        HStack(spacing: 4) {
                            if isBoss {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(Color(red: 0.99, green: 0.82, blue: 0.30))
                            }
                            if isTimed {
                                Image(systemName: "timer")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(Color(red: 1.0, green: 0.62, blue: 0.24))
                            }
                            if isOneShot {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(VaultModifier.oneShot.accentColor)
                            }
                            Text(l.levelShort(engine.currentLevel))
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundStyle(badgeTint)
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(CutCornerShape(cut: 4).fill(badgeTint.opacity(0.16)))
                        .overlay(CutCornerShape(cut: 4).strokeBorder(badgeTint.opacity(0.65), lineWidth: 1))
                    }
                }

            case .trophies, .levels:
                HStack(spacing: 8) {
                    Button(action: { engine.returnToMenu() }) {
                        HStack(spacing: 5) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 11, weight: .bold))
                            Text(l.backToMenu)
                                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                .tracking(0.8)
                        }
                        .foregroundStyle(Color.white.opacity(0.88))
                        .padding(.horizontal, 10)
                        .frame(height: 28)
                        .background(CutCornerShape(cut: 5).fill(Color.white.opacity(0.07)))
                        .overlay(CutCornerShape(cut: 5).strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Text(engine.screen == .trophies ? l.trophies : l.levelsButton)
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .tracking(1.4)
                        .foregroundStyle(Color(red: 0.99, green: 0.80, blue: 0.30))

                    if engine.screen == .levels || (engine.screen == .trophies && engine.showcaseTab == .dialStyles) {
                        HStack(spacing: 3) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 9, weight: .bold))
                            Text("\(engine.totalStarsEarned)/\(VaultConfig.maxTotalStars)")
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        }
                        .foregroundStyle(Color(red: 0.99, green: 0.80, blue: 0.30))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(CutCornerShape(cut: 4).fill(Color(red: 0.99, green: 0.80, blue: 0.30).opacity(0.14)))
                    } else if engine.screen == .trophies {
                        HStack(spacing: 3) {
                            Image(systemName: "trophy.fill")
                                .font(.system(size: 9, weight: .bold))
                            Text("\(engine.discoveredLoot.count)/\(LootItem.allCases.count)")
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        }
                        .foregroundStyle(Color(red: 0.99, green: 0.80, blue: 0.30))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(CutCornerShape(cut: 4).fill(Color(red: 0.99, green: 0.80, blue: 0.30).opacity(0.14)))
                    }
                }
            }

            Spacer()

            HStack(spacing: 5) {
                if engine.screen == .menu {
                    FacetedIconButton(
                        systemName: "trophy.fill",
                        isActive: true,
                        activeColor: Color(red: 0.99, green: 0.80, blue: 0.30),
                        tooltip: l.trophies
                    ) {
                        engine.enterTrophies()
                    }
                } else if engine.screen == .playing {
                    FacetedIconButton(
                        systemName: "arrow.counterclockwise",
                        isActive: false,
                        activeColor: Color(red: 0.96, green: 0.74, blue: 0.26),
                        tooltip: l.nextVaultButton
                    ) {
                        engine.resetVaultManually()
                    }
                }

                FacetedIconButton(
                    systemName: engine.isMuted ? "iphone.radiowaves.left.and.right" : "speaker.wave.2.fill",
                    isActive: engine.isMuted,
                    activeColor: Color(red: 0.96, green: 0.74, blue: 0.26),
                    tooltip: l.soundEffectsLabel
                ) {
                    engine.toggleMute()
                }

                FacetedIconButton(
                    systemName: "questionmark",
                    isActive: engine.showHowToPlay,
                    activeColor: Color(red: 0.45, green: 0.78, blue: 1.0),
                    tooltip: l.guideTitle
                ) {
                    engine.toggleHowToPlay()
                }

                FacetedIconButton(
                    systemName: "gearshape.fill",
                    isActive: engine.showSettings,
                    activeColor: Color(red: 0.98, green: 0.78, blue: 0.30),
                    tooltip: l.settingsTitle
                ) {
                    engine.toggleSettings()
                }

                FacetedIconButton(
                    systemName: engine.isPinnedOnTop ? "pin.fill" : "pin",
                    isActive: engine.isPinnedOnTop,
                    activeColor: Color(red: 0.18, green: 0.90, blue: 0.62),
                    tooltip: l.keepOnTopLabel
                ) {
                    engine.isPinnedOnTop.toggle()
                }
            }
        }
    }

    // MARK: - Main Menu Sections

    private func menuTitleSection(l: L10n) -> some View {
        VStack(spacing: 8) {
            Text("SAFECRACKER")
                .font(.system(size: 32, weight: .black, design: .rounded))
                .tracking(2.4)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.white, Color(white: 0.84)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: Color.black.opacity(0.45), radius: 6, y: 2)

            Text(l.subtitlePill)
                .font(.system(size: 10.5, weight: .black, design: .monospaced))
                .tracking(1.3)
                .foregroundStyle(Color(red: 0.10, green: 0.12, blue: 0.17))
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(
                    CutCornerShape(cut: 5)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.99, green: 0.84, blue: 0.38),
                                    Color(red: 0.88, green: 0.64, blue: 0.18)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .shadow(color: Color(red: 0.96, green: 0.72, blue: 0.20).opacity(0.32), radius: 8)
        }
    }

    private func menuButtonsSection(l: L10n) -> some View {
        VStack(spacing: 11) {
            FacetedHeroPlayButton(
                title: l.playButton,
                subtitleBadge: l.levelShort(engine.highestUnlockedLevel)
            ) {
                engine.enterCurrentCampaignLevel()
            }

            MenuSecondaryButton(
                iconName: "square.grid.3x3.fill",
                iconColor: engine.activeChapter.accentColor,
                title: l.levelsButton,
                badgeText: "\(engine.completedLevels.count)/\(VaultConfig.totalLevels)",
                badgeColor: engine.activeChapter.accentColor
            ) {
                engine.enterLevels()
            }
        }
    }

    private func menuFooterBar(l: L10n) -> some View {
        let chapter = engine.activeChapter
        return VStack(spacing: 10) {
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 1)

            HStack {
                HStack(spacing: 8) {
                    Text(l.bestLabel)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.45))

                    Text(engine.bestTime.map(formattedTime) ?? "--:--.-")
                        .font(.system(size: 13.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(Color(red: 0.98, green: 0.80, blue: 0.34))
                }

                Spacer()

                HStack(spacing: 6) {
                    DiamondShape()
                        .fill(chapter.accentColor)
                        .frame(width: 7, height: 7)
                    Text(l.chapterName(chapter).uppercased())
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.70))
                    Text(l.pinCountLabel(chapter.pinCount))
                        .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(chapter.accentColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(CutCornerShape(cut: 3).fill(chapter.accentColor.opacity(0.14)))
                }
            }
        }
    }

    // MARK: - Gameplay Subviews

    private var tumblerRow: some View {
        let count = engine.combination.count
        let spacing: CGFloat = count >= 5 ? 4 : (count == 4 ? 5 : 8)
        return HStack(spacing: spacing) {
            ForEach(Array(engine.combination.enumerated()), id: \.offset) { idx, digit in
                if idx > 0 {
                    Image(systemName: "chevron.right")
                        .font(.system(size: count >= 4 ? 8 : 10, weight: .bold))
                        .foregroundStyle(
                            idx <= engine.lockedCount
                                ? engine.activeChapter.accentColor.opacity(0.85)
                                : Color.white.opacity(0.18)
                        )
                }
                let dir: TurnDirection = idx < engine.directions.count ? engine.directions[idx] : .clockwise
                TumblerTileView(
                    stepIndex: idx,
                    value: digit,
                    direction: dir,
                    isLocked: idx < engine.lockedCount,
                    isActive: idx == engine.lockedCount && engine.phase == .playing,
                    totalPins: count,
                    accentColor: engine.activeChapter.accentColor
                )
            }
        }
    }

    private func directionBanner(l: L10n) -> some View {
        HStack(spacing: 7) {
            Image(systemName: engine.activeDirection.symbol)
                .font(.system(size: 12, weight: .heavy))
            Text(l.directionLabel(engine.activeDirection, wrongWay: engine.wrongDirectionWarning))
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .tracking(1.0)
        }
        .foregroundStyle(
            engine.wrongDirectionWarning
                ? Color(red: 1.0, green: 0.44, blue: 0.38)
                : Color(red: 0.98, green: 0.84, blue: 0.48).opacity(0.92)
        )
        .padding(.horizontal, 14)
        .padding(.vertical, 5)
        .background(
            CutCornerShape(cut: 6)
                .fill(engine.wrongDirectionWarning ? Color.red.opacity(0.16) : Color.white.opacity(0.05))
        )
        .overlay(
            CutCornerShape(cut: 6)
                .strokeBorder(
                    engine.wrongDirectionWarning ? Color.red.opacity(0.55) : Color.white.opacity(0.12),
                    lineWidth: 1
                )
        )
        .animation(.easeInOut(duration: 0.18), value: engine.activeDirection)
        .animation(.easeInOut(duration: 0.18), value: engine.wrongDirectionWarning)
    }

    private func endlessModifiersRow(l: L10n) -> some View {
        HStack(spacing: 6) {
            ForEach(engine.activeModifiers) { mod in
                HStack(spacing: 4) {
                    Image(systemName: mod.symbol)
                        .font(.system(size: 9, weight: .bold))
                    Text(l.modifierLabel(mod, timeLimit: engine.roundTimeLimit))
                        .font(.system(size: 9, weight: .black, design: .monospaced))
                        .tracking(0.5)
                }
                .foregroundStyle(mod.accentColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(CutCornerShape(cut: 4).fill(mod.accentColor.opacity(0.14)))
                .overlay(CutCornerShape(cut: 4).strokeBorder(mod.accentColor.opacity(0.50), lineWidth: 1))
            }
        }
    }

    private func victoryOverlay(l: L10n) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Text(l.vaultWord)
                    .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.28))
                Text(l.crackedWord)
                    .foregroundStyle(Color(red: 0.18, green: 0.94, blue: 0.62))
            }
            .font(.system(size: 21, weight: .black, design: .rounded))
            .tracking(1.8)

            if !engine.isDailyMode && !engine.isEndlessMode {
                VictoryStarsRowView(
                    stars: engine.lastRoundStars,
                    noMistakes: engine.lastRoundNoMistakes,
                    fastEnough: engine.lastRoundFastEnough,
                    speedLimitSeconds: Int(engine.currentSpeedStarLimit),
                    l10n: l
                )
            } else if engine.isEndlessMode && !engine.activeModifiers.isEmpty {
                endlessModifiersRow(l: l)
            }

            VStack(spacing: 3) {
                HStack(spacing: 6) {
                    if engine.currentLoot.isRare {
                        HStack(spacing: 3) {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 8, weight: .black))
                            Text(l.rareBadge)
                                .font(.system(size: 9, weight: .black, design: .monospaced))
                        }
                        .foregroundStyle(Color(red: 0.09, green: 0.10, blue: 0.14))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.86, blue: 0.38), Color(red: 0.94, green: 0.68, blue: 0.18)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                    if engine.isNewLootDiscovery {
                        Text(l.newBadge)
                            .font(.system(size: 9, weight: .black, design: .monospaced))
                            .foregroundStyle(Color(red: 0.08, green: 0.10, blue: 0.14))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color(red: 0.18, green: 0.94, blue: 0.62))
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                    Text("\(l.lootTitle(engine.currentLoot))  •  \(l.lootSubtitle(engine.currentLoot))")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 1.0, green: 0.88, blue: 0.52))
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }

                Text("\(l.timeLabel): \(formattedTime(engine.timerModel.elapsedTime))   |   \(l.codeLabel): \(formattedCombo)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.70))
            }

            LootCollectionBadgeRow(
                items: engine.currentLoot.isRare ? LootItem.rareItems : LootItem.regularItems,
                discovered: engine.discoveredLoot,
                current: engine.currentLoot,
                isRareGroup: engine.currentLoot.isRare,
                l10n: l
            ) { item in
                engine.inspectLoot(item)
            }
            .padding(.top, 2)

            HStack(spacing: 10) {
                if engine.isDailyMode {
                    FacetedGoldButton(
                        title: engine.copiedDailyShare ? l.copiedLabel : l.shareResultButton,
                        tint: Color(red: 0.18, green: 0.94, blue: 0.62)
                    ) {
                        engine.copyDailyResult()
                    }
                }

                if !engine.isDailyMode {
                    Button(action: { engine.resetVaultManually() }) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 13.5, weight: .heavy))
                            .foregroundStyle(Color.white.opacity(0.88))
                            .frame(width: 40, height: 38)
                            .background(CutCornerShape(cut: 8).fill(Color.white.opacity(0.08)))
                            .overlay(CutCornerShape(cut: 8).strokeBorder(Color.white.opacity(0.20), lineWidth: 1.2))
                    }
                    .buttonStyle(.plain)
                    .help(l.replayForStarsTooltip)
                }

                if engine.isDailyMode {
                    FacetedGoldButton(
                        title: l.backToMenu,
                        tint: Color(red: 0.96, green: 0.74, blue: 0.26)
                    ) {
                        engine.returnToMenu()
                    }
                } else if !engine.isEndlessMode && engine.currentLevel >= VaultConfig.totalLevels {
                    FacetedGoldButton(
                        title: "\(l.endlessUnlockedNext) (\(max(VaultConfig.totalLevels + 1, engine.endlessCurrentLevel)) ∞)",
                        tint: Color(red: 0.76, green: 0.54, blue: 1.0)
                    ) {
                        engine.advanceToNextLevel()
                    }
                } else {
                    FacetedGoldButton(
                        title: "\(l.nextLevelButton) (\(engine.currentLevel + 1)\(engine.isEndlessMode ? " ∞" : ""))",
                        tint: engine.isEndlessMode ? Color(red: 0.76, green: 0.54, blue: 1.0) : Color(red: 0.96, green: 0.74, blue: 0.26)
                    ) {
                        engine.advanceToNextLevel()
                    }
                }
            }
            .padding(.top, 2)

            if !engine.isDailyMode && !engine.isEndlessMode && engine.currentLevel >= VaultConfig.totalLevels {
                Text(l.allLevelsClearedBadge)
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .foregroundStyle(Color(red: 0.18, green: 0.94, blue: 0.62))
            }
        }
    }

    private func failedOverlay(l: L10n) -> some View {
        VStack(spacing: 8) {
            Text(engine.failedByTimeout ? l.timeExpiredTitle : l.alarmTriggered)
                .font(.system(size: 20, weight: .black, design: .rounded))
                .tracking(1.6)
                .foregroundStyle(Color(red: 1.0, green: 0.36, blue: 0.38))

            Text("\(l.combinationWas): \(formattedCombo)")
                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.68))

            FacetedGoldButton(
                title: l.tryAgainButton,
                tint: Color(red: 1.0, green: 0.42, blue: 0.42)
            ) {
                engine.resetVaultManually()
            }
            .padding(.top, 4)
        }
    }

    private func gameplayFooterBar(l: L10n) -> some View {
        VStack(spacing: 9) {
            HStack {
                HStack(spacing: 8) {
                    LiveTimerTextView(timerModel: engine.timerModel, fontSize: 16)

                    if let best = engine.bestTime {
                        Text("\(l.bestLabel) \(formattedTime(best))")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.30).opacity(0.88))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(CutCornerShape(cut: 4).fill(Color.white.opacity(0.06)))
                            .overlay(CutCornerShape(cut: 4).strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
                    }
                }

                Spacer()

                HStack(spacing: 7) {
                    Text(l.triesLabel)
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(Color.white.opacity(0.42))

                    HStack(spacing: 5) {
                        ForEach(0..<engine.maxAttemptsForRound, id: \.self) { idx in
                            AttemptCrystalView(isLit: idx < engine.attemptsLeft)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(CutCornerShape(cut: 5).fill(Color.white.opacity(0.04)))
                .overlay(CutCornerShape(cut: 5).strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
            }

            HStack(spacing: 8) {
                Label(l.hintRotate, systemImage: "hand.draw")
                Text("•").foregroundStyle(Color.white.opacity(0.22))
                Label(l.hintLock, systemImage: "hand.tap")
                Spacer()
                if engine.totalStarsEarned > 0 {
                    Text("★ \(engine.totalStarsEarned)/\(VaultConfig.maxTotalStars)")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.30).opacity(0.88))
                }
            }
            .font(.system(size: 10.5, weight: .medium, design: .rounded))
            .foregroundStyle(Color.white.opacity(0.44))
        }
    }

    // MARK: - Helpers

    private var viewportHeight: CGFloat {
        switch engine.screen {
        case .menu: return 278
        case .playing:
            if engine.phase == .cracked { return engine.isEndlessMode ? 268 : 240 }
            return !engine.activeModifiers.isEmpty ? 310 : 334
        case .trophies: return 316
        case .levels: return 216
        }
    }

    private var glowBackdropColor: Color {
        if engine.screen == .menu || engine.screen == .levels {
            return engine.activeChapter.accentColor
        }
        if engine.screen == .trophies {
            if engine.showcaseTab == .dialStyles {
                return engine.previewedDialStyle.accentColor
            }
            return engine.discoveredLoot.contains(engine.trophyInspectItem)
                ? Color(red: 0.98, green: 0.75, blue: 0.22)
                : Color(red: 0.30, green: 0.48, blue: 0.88)
        }
        if engine.phase == .cracked || engine.phase == .unlocking {
            return Color(red: 0.98, green: 0.75, blue: 0.22)
        }
        switch engine.flash {
        case .lockSuccess: return Color(red: 0.18, green: 0.95, blue: 0.58)
        case .wrongAttempt: return Color(red: 1.0, green: 0.22, blue: 0.25)
        case .none: return engine.activeChapter.accentColor
        }
    }

    private var formattedCombo: String {
        engine.combination.map { String(format: "%02d", $0) }.joined(separator: " — ")
    }

    private func formattedTime(_ t: TimeInterval) -> String {
        let minutes = Int(t) / 60
        let seconds = Int(t) % 60
        let tenths = Int((t * 10).truncatingRemainder(dividingBy: 10))
        return String(format: "%02d:%02d.%d", minutes, seconds, tenths)
    }
}
