import SwiftUI

struct ContentView_iOS: View {
    @ObservedObject var engine: SafeGameEngine

    var body: some View {
        let l = engine.l10n
        GeometryReader { geo in
            let isSE = geo.size.height < 690
            let isCompactWidth = geo.size.width <= 385
            let isMini = !isSE && (geo.size.height < 745 || isCompactWidth)
            let hPad: CGFloat = isCompactWidth ? 14 : 18
            let vpHeight = viewportHeight(for: geo.size, isSE: isSE, isMini: isMini)
            let hubScale = min(1.0, max(0.70, vpHeight / 305.0))
            let gridDensity: LevelsGridDensity = isSE ? .ultraCompact : (isMini ? .mini : .regular)

            ZStack {
                // Deep low-poly studio slate background
                LinearGradient(
                    colors: [
                        Color(red: 0.11, green: 0.13, blue: 0.19),
                        Color(red: 0.08, green: 0.10, blue: 0.15),
                        Color(red: 0.05, green: 0.06, blue: 0.10)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                LowPolyBackdropView()
                    .ignoresSafeArea()

                RadialGradient(
                    colors: [glowBackdropColor.opacity(0.24), Color.clear],
                    center: UnitPoint(x: 0.5, y: 0.46),
                    startRadius: 24,
                    endRadius: geo.size.width * 0.65
                )
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.3), value: engine.screen)
                .animation(.easeInOut(duration: 0.3), value: engine.phase)
                .animation(.easeInOut(duration: 0.2), value: engine.flash)

                VStack(spacing: 0) {
                    topHeaderBar(l: l, isCompactWidth: isCompactWidth)
                        .padding(.top, isSE ? 4 : (isMini ? 6 : 10))
                        .padding(.horizontal, hPad)

                    if engine.screen == .menu {
                        menuTitleSection(l: l, isSE: isSE, isMini: isMini)
                            .padding(.top, isSE ? 8 : (isMini ? 14 : 20))
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    } else if engine.screen == .playing && (engine.phase == .playing || engine.phase == .unlocking) {
                        tumblerRow(availableWidth: geo.size.width, isSE: isSE)
                            .padding(.top, isSE ? 8 : (isMini ? 10 : 16))
                            .transition(.opacity.combined(with: .move(edge: .top)))

                        directionBanner(l: l, isSE: isSE)
                            .padding(.top, isSE ? 6 : (isMini ? 8 : 11))
                            .transition(.opacity)

                        if !engine.activeModifiers.isEmpty {
                            endlessModifiersRow(l: l)
                                .padding(.top, isSE ? 4 : 6)
                                .transition(.opacity)
                        }
                    }

                    // Persistent live 3D SceneKit Safe Viewport across all screens!
                    ZStack {
                        VaultInteractiveView_iOS(engine: engine)
                            .frame(maxWidth: .infinity)
                            .frame(height: vpHeight)

                        if engine.screen == .playing && engine.phase == .playing {
                            CenterHubHUDView(readout: engine.dialReadout, isBlind: engine.isBlindModeActive)
                                .scaleEffect(hubScale)
                                .transition(.opacity)
                        }
                    }
                    .padding(.top, engine.screen == .playing && engine.phase == .cracked ? (isSE ? 4 : 8) : 2)

                    switch engine.screen {
                    case .menu:
                        Spacer(minLength: isSE ? 4 : 8)
                        menuButtonsSection(l: l, isSE: isSE)
                            .padding(.horizontal, hPad)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))

                        Spacer(minLength: isSE ? 6 : 10)
                        menuFooterBar(l: l, isCompactWidth: isCompactWidth)
                            .padding(.horizontal, hPad)
                            .padding(.bottom, isSE ? 8 : 12)

                    case .playing:
                        if engine.phase == .cracked {
                            victoryOverlay(l: l, isSE: isSE)
                                .padding(.horizontal, hPad)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        } else if engine.phase == .failed {
                            failedOverlay(l: l)
                                .padding(.horizontal, hPad)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }

                        Spacer(minLength: isSE ? 4 : 6)

                        if engine.phase == .playing {
                            mobileThumbControls(l: l, isSE: isSE)
                                .padding(.horizontal, hPad)
                                .padding(.bottom, isSE ? 6 : (isMini ? 10 : 14))
                        }

                        Rectangle()
                            .fill(Color.white.opacity(0.07))
                            .frame(height: 1)
                            .padding(.horizontal, hPad)
                            .padding(.bottom, isSE ? 6 : 8)

                        gameplayFooterBar(l: l, isCompactWidth: isCompactWidth)
                            .padding(.horizontal, hPad)
                            .padding(.bottom, isSE ? 8 : 10)

                    case .levels:
                        LevelsBottomPanel(engine: engine, density: gridDensity)
                            .padding(.top, isSE ? 2 : 4)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                        Spacer(minLength: isSE ? 4 : 10)

                    case .trophies:
                        TrophiesBottomPanel(engine: engine, compact: isSE || isMini)
                            .padding(.top, isSE ? 2 : 4)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                        Spacer(minLength: isSE ? 4 : 10)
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
            .animation(.timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.28), value: engine.screen)
            .animation(.timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.26), value: engine.phase)
            .animation(.easeInOut(duration: 0.18), value: engine.showSettings)
            .animation(.easeInOut(duration: 0.18), value: engine.showHowToPlay)
        }
    }

    // MARK: - Top Header Bar

    @ViewBuilder
    private func topHeaderBar(l: L10n, isCompactWidth: Bool) -> some View {
        HStack(spacing: 6) {
            switch engine.screen {
            case .menu:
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
                .frame(height: 30)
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

                    // On 375pt iPhone 13 mini / SE 3, keep gameplay bar ultra-clean without crowding the level badge!
                    if !isCompactWidth {
                        Text("SAFECRACKER")
                            .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                            .tracking(0.4)
                            .foregroundStyle(Color.white.opacity(0.95))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }

                    if engine.isEndlessMode {
                        let isBoss = engine.isCurrentLevelBoss
                        let tint = isBoss ? Color(red: 0.99, green: 0.82, blue: 0.30) : Color(red: 0.76, green: 0.54, blue: 1.0)
                        HStack(spacing: 3) {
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
                        HStack(spacing: 3) {
                            if isBoss {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(Color(red: 0.99, green: 0.82, blue: 0.30))
                            }
                            if isTimed {
                                Image(systemName: "timer")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(Color(red: 1.0, green: 0.62, blue: 0.24))
                            }
                            if isOneShot {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.system(size: 8.5, weight: .bold))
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
                HStack(spacing: isCompactWidth ? 5 : 7) {
                    Button(action: { engine.returnToMenu() }) {
                        HStack(spacing: 3.5) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 10.5, weight: .bold))
                            Text(l.backToMenu)
                                .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                                .lineLimit(1)
                        }
                        .foregroundStyle(Color.white.opacity(0.88))
                        .padding(.horizontal, isCompactWidth ? 8 : 9)
                        .frame(height: 28)
                        .background(CutCornerShape(cut: 5).fill(Color.white.opacity(0.07)))
                        .overlay(CutCornerShape(cut: 5).strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Text(engine.screen == .trophies ? l.trophies : l.levelsButton)
                        .font(.system(size: isCompactWidth ? 12.5 : 13.5, weight: .heavy, design: .rounded))
                        .tracking(0.6)
                        .foregroundStyle(Color(red: 0.99, green: 0.80, blue: 0.30))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)

                    if engine.screen == .levels || (engine.screen == .trophies && engine.showcaseTab == .dialStyles) {
                        HStack(spacing: 3) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 8.5, weight: .bold))
                            Text("\(engine.totalStarsEarned)/\(VaultConfig.maxTotalStars)")
                                .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                                .lineLimit(1)
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundStyle(Color(red: 0.99, green: 0.80, blue: 0.30))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(CutCornerShape(cut: 4).fill(Color(red: 0.99, green: 0.80, blue: 0.30).opacity(0.14)))
                    } else if engine.screen == .trophies {
                        HStack(spacing: 3) {
                            Image(systemName: "trophy.fill")
                                .font(.system(size: 8.5, weight: .bold))
                            Text("\(engine.discoveredLoot.count)/\(LootItem.allCases.count)")
                                .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                                .lineLimit(1)
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        .foregroundStyle(Color(red: 0.99, green: 0.80, blue: 0.30))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(CutCornerShape(cut: 4).fill(Color(red: 0.99, green: 0.80, blue: 0.30).opacity(0.14)))
                    }
                }
            }

            Spacer(minLength: 4)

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
            }
        }
    }

    // MARK: - Main Menu

    private func menuTitleSection(l: L10n, isSE: Bool, isMini: Bool) -> some View {
        VStack(spacing: isSE ? 5 : 8) {
            Text("SAFECRACKER")
                .font(.system(size: isSE ? 27 : (isMini ? 30 : 32), weight: .black, design: .rounded))
                .tracking(isSE ? 1.8 : 2.4)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.white, Color(white: 0.84)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: Color.black.opacity(0.45), radius: 6, y: 2)

            Text(l.subtitlePill)
                .font(.system(size: isSE ? 9.5 : 10.5, weight: .black, design: .monospaced))
                .tracking(1.1)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(Color(red: 0.10, green: 0.12, blue: 0.17))
                .padding(.horizontal, 12)
                .padding(.vertical, isSE ? 4 : 5)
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

    private func menuButtonsSection(l: L10n, isSE: Bool) -> some View {
        VStack(spacing: isSE ? 9 : 12) {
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

    private func menuFooterBar(l: L10n, isCompactWidth: Bool) -> some View {
        let chapter = engine.activeChapter
        return VStack(spacing: 8) {
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 1)

            HStack(spacing: 6) {
                HStack(spacing: 6) {
                    Text(l.bestLabel)
                        .font(.system(size: isCompactWidth ? 10 : 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.45))

                    Text(engine.bestTime.map(formattedTime) ?? "--:--.-")
                        .font(.system(size: isCompactWidth ? 12 : 13.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(Color(red: 0.98, green: 0.80, blue: 0.34))
                        .fixedSize(horizontal: true, vertical: false)
                }

                Spacer(minLength: 4)

                HStack(spacing: 5) {
                    DiamondShape()
                        .fill(chapter.accentColor)
                        .frame(width: 7, height: 7)
                    Text(l.chapterName(chapter).uppercased())
                        .font(.system(size: isCompactWidth ? 9.5 : 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.70))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(l.pinCountLabel(chapter.pinCount))
                        .font(.system(size: 9, weight: .heavy, design: .monospaced))
                        .foregroundStyle(chapter.accentColor)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(CutCornerShape(cut: 3).fill(chapter.accentColor.opacity(0.14)))
                }
            }
        }
    }

    // MARK: - Gameplay Thumb Controls (◀ -1 | LOCK PIN | +1 ▶)

    private func mobileThumbControls(l: L10n, isSE: Bool) -> some View {
        let btnHeight: CGFloat = isSE ? 48 : 54
        return HStack(spacing: isSE ? 8 : 10) {
            nudgeButton(systemName: "chevron.left", size: btnHeight) {
                engine.nudgeByTicks(-1)
            }

            Button {
                engine.updateForcePressure(0.85)
                engine.attemptLock()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                    engine.updateForcePressure(0.0)
                }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "lock.open.fill")
                        .font(.system(size: isSE ? 13.5 : 15, weight: .black))
                    Text(l.lockPinButton)
                        .font(.system(size: isSE ? 13.5 : 15, weight: .black, design: .rounded))
                        .tracking(isSE ? 1.0 : 1.4)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .foregroundStyle(Color(red: 0.09, green: 0.11, blue: 0.16))
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity)
                .frame(height: btnHeight)
                .background(
                    CutCornerShape(cut: 10)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 1.0, green: 0.86, blue: 0.44),
                                    Color(red: 0.93, green: 0.69, blue: 0.20)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .overlay(
                    CutCornerShape(cut: 10)
                        .strokeBorder(Color(red: 1.0, green: 0.95, blue: 0.72).opacity(0.75), lineWidth: 1.4)
                )
                .shadow(color: Color(red: 0.96, green: 0.72, blue: 0.20).opacity(0.32), radius: 10, y: 3)
            }
            .buttonStyle(.plain)

            nudgeButton(systemName: "chevron.right", size: btnHeight) {
                engine.nudgeByTicks(1)
            }
        }
    }

    private func nudgeButton(systemName: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size < 50 ? 16 : 18, weight: .black))
                .foregroundStyle(Color.white.opacity(0.88))
                .frame(width: size, height: size)
                .background(
                    CutCornerShape(cut: 10)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.20, green: 0.24, blue: 0.33), Color(red: 0.12, green: 0.15, blue: 0.22)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .overlay(CutCornerShape(cut: 10).strokeBorder(Color.white.opacity(0.18), lineWidth: 1.2))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Tumblers, Direction, Modifiers & Overlays

    private func tumblerRow(availableWidth: CGFloat, isSE: Bool) -> some View {
        let count = max(1, engine.combination.count)
        let spacing: CGFloat = count >= 5 ? 2.5 : (count == 4 ? 4 : 7)
        let chevronWidth: CGFloat = count >= 4 ? 8 : 10
        let outerPad: CGFloat = 12
        let usable = max(220, availableWidth - outerPad * 2)
        let overhead = CGFloat(max(0, count - 1)) * (chevronWidth + spacing * 2)
        let maxTileW = floor((usable - overhead) / CGFloat(count))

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
                    accentColor: engine.activeChapter.accentColor,
                    maxTileWidth: maxTileW,
                    compactHeight: isSE
                )
            }
        }
        .padding(.horizontal, outerPad)
    }

    private func directionBanner(l: L10n, isSE: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: engine.activeDirection.symbol)
                .font(.system(size: isSE ? 11 : 12, weight: .heavy))
            Text(l.directionLabel(engine.activeDirection, wrongWay: engine.wrongDirectionWarning))
                .font(.system(size: isSE ? 10 : 11, weight: .bold, design: .monospaced))
                .tracking(0.8)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(
            engine.wrongDirectionWarning
                ? Color(red: 1.0, green: 0.44, blue: 0.38)
                : Color(red: 0.98, green: 0.84, blue: 0.48).opacity(0.92)
        )
        .padding(.horizontal, 12)
        .padding(.vertical, isSE ? 4 : 5)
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

    private func victoryOverlay(l: L10n, isSE: Bool) -> some View {
        VStack(spacing: isSE ? 5 : 7) {
            HStack(spacing: 8) {
                Text(l.vaultWord)
                    .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.28))
                Text(l.crackedWord)
                    .foregroundStyle(Color(red: 0.18, green: 0.94, blue: 0.62))
            }
            .font(.system(size: isSE ? 19 : 21, weight: .black, design: .rounded))
            .tracking(1.4)
            .lineLimit(1)
            .minimumScaleFactor(0.8)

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
                        .minimumScaleFactor(0.75)
                }

                Text("\(l.timeLabel): \(formattedTime(engine.timerModel.elapsedTime))   |   \(l.codeLabel): \(formattedCombo)")
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.70))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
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
                Button(action: { engine.resetVaultManually() }) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(Color.white.opacity(0.88))
                        .frame(width: 44, height: 42)
                        .background(CutCornerShape(cut: 8).fill(Color.white.opacity(0.08)))
                        .overlay(CutCornerShape(cut: 8).strokeBorder(Color.white.opacity(0.20), lineWidth: 1.2))
                }
                .buttonStyle(.plain)

                if !engine.isEndlessMode && engine.currentLevel >= VaultConfig.totalLevels {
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
            .padding(.top, 4)
        }
    }

    private func failedOverlay(l: L10n) -> some View {
        VStack(spacing: 10) {
            Text(engine.failedByTimeout ? l.timeExpiredTitle : l.alarmTriggered)
                .font(.system(size: 20, weight: .black, design: .rounded))
                .tracking(1.6)
                .foregroundStyle(Color(red: 1.0, green: 0.36, blue: 0.38))

            Text("\(l.combinationWas): \(formattedCombo)")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.70))

            FacetedGoldButton(
                title: l.tryAgainButton,
                tint: Color(red: 1.0, green: 0.42, blue: 0.42)
            ) {
                engine.resetVaultManually()
            }
            .padding(.top, 4)
        }
    }

    private func gameplayFooterBar(l: L10n, isCompactWidth: Bool) -> some View {
        let hideTriesWord = isCompactWidth && engine.maxAttemptsForRound >= 4 && engine.bestTime != nil
        return HStack(spacing: 6) {
            HStack(spacing: isCompactWidth ? 5 : 8) {
                LiveTimerTextView(timerModel: engine.timerModel, fontSize: isCompactWidth ? 14.5 : 16)
                    .fixedSize(horizontal: true, vertical: false)

                if let best = engine.bestTime {
                    Text("\(l.bestLabel) \(formattedTime(best))")
                        .font(.system(size: isCompactWidth ? 9 : 10, weight: .bold, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                        .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.30).opacity(0.88))
                        .padding(.horizontal, isCompactWidth ? 5.5 : 7)
                        .padding(.vertical, 3)
                        .background(CutCornerShape(cut: 4).fill(Color.white.opacity(0.06)))
                        .overlay(CutCornerShape(cut: 4).strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
                }
            }

            Spacer(minLength: 4)

            HStack(spacing: isCompactWidth ? 4 : 6) {
                if !hideTriesWord {
                    Text(l.triesLabel)
                        .font(.system(size: isCompactWidth ? 8.5 : 9.5, weight: .bold, design: .monospaced))
                        .lineLimit(1)
                        .foregroundStyle(Color.white.opacity(0.42))
                }

                HStack(spacing: isCompactWidth ? 4 : 5) {
                    ForEach(0..<engine.maxAttemptsForRound, id: \.self) { idx in
                        AttemptCrystalView(isLit: idx < engine.attemptsLeft, size: isCompactWidth ? 12 : 14)
                    }
                }
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, isCompactWidth ? 8 : 10)
            .padding(.vertical, 5)
            .background(CutCornerShape(cut: 5).fill(Color.white.opacity(0.04)))
            .overlay(CutCornerShape(cut: 5).strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
        }
    }

    // MARK: - Responsive Geometry Helpers

    private func viewportHeight(for size: CGSize, isSE: Bool, isMini: Bool) -> CGFloat {
        let h = size.height
        switch engine.screen {
        case .menu:
            if isSE { return max(210, min(275, h * 0.41)) }
            if isMini { return max(260, min(325, h * 0.43)) }
            return max(280, min(370, h * 0.44))
        case .playing:
            if engine.phase == .cracked {
                if isSE { return max(175, min(215, h * 0.31)) }
                if isMini { return max(215, min(260, h * 0.34)) }
                return max(225, min(300, h * 0.34))
            }
            if engine.phase == .failed {
                if isSE { return max(195, min(240, h * 0.35)) }
                if isMini { return max(245, min(295, h * 0.39)) }
                return max(255, min(330, h * 0.39))
            }
            let modPenalty: CGFloat = !engine.activeModifiers.isEmpty ? (isSE ? 20 : 24) : 0
            if isSE { return max(205, min(280, h * 0.41) - modPenalty) }
            if isMini { return max(255, min(340, h * 0.44) - modPenalty) }
            return max(265, min(365, h * 0.44) - modPenalty)
        case .levels:
            if isSE { return max(175, min(210, h * 0.31)) }
            if isMini { return max(220, min(258, h * 0.34)) }
            return max(225, min(285, h * 0.34))
        case .trophies:
            if isSE { return max(215, min(280, h * 0.42)) }
            if isMini { return max(255, min(325, h * 0.44)) }
            return max(285, min(385, h * 0.46))
        }
    }

    private var glowBackdropColor: Color {
        if engine.screen == .trophies {
            if engine.showcaseTab == .dialStyles {
                return engine.previewedDialStyle.accentColor
            }
            return engine.discoveredLoot.contains(engine.trophyInspectItem)
                ? Color(red: 0.98, green: 0.75, blue: 0.22)
                : Color(red: 0.30, green: 0.48, blue: 0.88)
        }
        if engine.screen == .menu || engine.screen == .levels {
            return engine.activeChapter.accentColor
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
