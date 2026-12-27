import SwiftUI

struct ContentView: View {
    @ObservedObject var engine: SafeGameEngine

    var body: some View {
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

            // Subtle ambient radial spotlight behind vault
            RadialGradient(
                colors: [
                    glowBackdropColor.opacity(0.22),
                    Color.clear
                ],
                center: UnitPoint(x: 0.5, y: 0.55),
                startRadius: 20,
                endRadius: 230
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.3), value: engine.phase)
            .animation(.easeInOut(duration: 0.2), value: engine.flash)

            VStack(spacing: 0) {
                headerBar
                    .padding(.top, 10)
                    .padding(.horizontal, 18)

                if engine.phase == .playing || engine.phase == .unlocking {
                    tumblerRow
                        .padding(.top, 14)
                        .transition(.opacity.combined(with: .move(edge: .top)))

                    directionBanner
                        .padding(.top, 11)
                        .transition(.opacity)
                }

                // Main 3D Low-Poly Safe Viewport
                ZStack {
                    VaultInteractiveView(engine: engine)
                        .frame(maxWidth: .infinity)
                        .frame(height: engine.phase == .cracked ? 276 : 334)

                    // Center hub numeric readout + pure Force-Touch pressure gauge
                    if engine.phase == .playing {
                        ZStack {
                            ForcePressRingView(pressure: engine.forcePressure)
                            centerReadoutOverlay
                        }
                        .allowsHitTesting(false)
                        .transition(.opacity)
                    }
                }
                .padding(.top, engine.phase == .cracked ? 14 : 2)

                if engine.phase == .cracked {
                    victoryOverlay
                        .padding(.top, 2)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                } else if engine.phase == .failed {
                    failedOverlay
                        .padding(.top, 4)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                Spacer(minLength: 8)

                // Clean subtle hairline separator above footer
                Rectangle()
                    .fill(Color.white.opacity(0.07))
                    .frame(height: 1)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 10)

                bottomStatusBar
                    .padding(.horizontal, 18)
                    .padding(.bottom, 14)
            }

            // First-launch / `?` visual How-To-Play guide overlay
            if engine.showHowToPlay {
                HowToPlayOverlayView {
                    engine.dismissHowToPlay()
                }
                .transition(.opacity)
            }
        }
        .frame(width: 440, height: 620)
        .animation(.spring(response: 0.42, dampingFraction: 0.84), value: engine.phase)
        .animation(.easeInOut(duration: 0.2), value: engine.showHowToPlay)
    }

    // MARK: - Subviews

    private var headerBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Text("SAFECRACKER")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .tracking(1.6)
                    .foregroundStyle(Color.white.opacity(0.95))

                Text("00–99")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.30))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        CutCornerShape(cut: 4)
                            .fill(Color(red: 0.96, green: 0.74, blue: 0.26).opacity(0.13))
                    )
                    .overlay(
                        CutCornerShape(cut: 4)
                            .strokeBorder(Color(red: 0.96, green: 0.74, blue: 0.26).opacity(0.45), lineWidth: 1)
                    )
            }

            Spacer()

            HStack(spacing: 6) {
                FacetedIconButton(
                    systemName: "arrow.counterclockwise",
                    isActive: false,
                    activeColor: Color(red: 0.96, green: 0.74, blue: 0.26),
                    tooltip: "New Safe"
                ) {
                    engine.resetVaultManually()
                }

                FacetedIconButton(
                    systemName: engine.isMuted ? "iphone.radiowaves.left.and.right" : "speaker.wave.2.fill",
                    isActive: engine.isMuted,
                    activeColor: Color(red: 0.96, green: 0.74, blue: 0.26),
                    tooltip: engine.isMuted ? "Vibrate Only (Sound Off)" : "Sound + Haptics On"
                ) {
                    engine.toggleMute()
                }

                FacetedIconButton(
                    systemName: "questionmark",
                    isActive: engine.showHowToPlay,
                    activeColor: Color(red: 0.45, green: 0.78, blue: 1.0),
                    tooltip: "How to Play"
                ) {
                    engine.toggleHowToPlay()
                }

                FacetedIconButton(
                    systemName: engine.isPinnedOnTop ? "pin.fill" : "pin",
                    isActive: engine.isPinnedOnTop,
                    activeColor: Color(red: 0.18, green: 0.90, blue: 0.62),
                    tooltip: engine.isPinnedOnTop ? "Pinned Above Windows" : "Keep Window on Top"
                ) {
                    engine.isPinnedOnTop.toggle()
                }
            }
        }
    }

    private var tumblerRow: some View {
        HStack(spacing: 8) {
            ForEach(Array(engine.combination.enumerated()), id: \.offset) { idx, digit in
                if idx > 0 {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(
                            idx <= engine.lockedCount
                                ? Color(red: 0.98, green: 0.78, blue: 0.28).opacity(0.85)
                                : Color.white.opacity(0.18)
                        )
                }
                let dir: TurnDirection = idx < engine.directions.count ? engine.directions[idx] : .clockwise
                TumblerTileView(
                    stepIndex: idx,
                    value: digit,
                    direction: dir,
                    isLocked: idx < engine.lockedCount,
                    isActive: idx == engine.lockedCount && engine.phase == .playing
                )
            }
        }
    }

    private var directionBanner: some View {
        HStack(spacing: 7) {
            Image(systemName: engine.activeDirection.symbol)
                .font(.system(size: 12, weight: .heavy))
            Text(engine.wrongDirectionWarning ? "WRONG WAY — \(engine.activeDirection.label)" : engine.activeDirection.label)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .tracking(1.1)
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

    private var centerReadoutOverlay: some View {
        let scale = 1.0 - engine.forcePressure * 0.08
        return Text(String(format: "%02d", engine.currentTick))
            .font(.system(size: 32, weight: .heavy, design: .monospaced))
            .foregroundStyle(Color.white.opacity(0.95))
            .shadow(color: Color.black.opacity(0.60), radius: 3, y: 1)
            .scaleEffect(scale)
            .offset(y: 1)
    }

    private var victoryOverlay: some View {
        VStack(spacing: 7) {
            HStack(spacing: 8) {
                Text("VAULT")
                    .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.28))
                Text("CRACKED")
                    .foregroundStyle(Color(red: 0.18, green: 0.94, blue: 0.62))
            }
            .font(.system(size: 23, weight: .black, design: .rounded))
            .tracking(2.0)

            VStack(spacing: 4) {
                HStack(spacing: 6) {
                    if engine.isNewLootDiscovery {
                        Text("NEW")
                            .font(.system(size: 9, weight: .black, design: .monospaced))
                            .foregroundStyle(Color(red: 0.08, green: 0.10, blue: 0.14))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color(red: 0.18, green: 0.94, blue: 0.62))
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                    Text("\(engine.currentLoot.title)  •  \(engine.currentLoot.subtitle)")
                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 1.0, green: 0.88, blue: 0.52))
                }

                Text("TIME: \(formattedTime(engine.elapsedTime))   |   CODE: \(formattedCombo)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.70))
            }

            LootCollectionBadgeRow(discovered: engine.discoveredLoot, current: engine.currentLoot) { item in
                engine.inspectLoot(item)
            }
            .padding(.top, 2)

            FacetedGoldButton(
                title: "NEXT VAULT",
                tint: Color(red: 0.96, green: 0.74, blue: 0.26)
            ) {
                engine.startNewVault(animatedDoorClose: true)
            }
            .padding(.top, 4)
        }
    }

    private var failedOverlay: some View {
        VStack(spacing: 8) {
            Text("ALARM TRIGGERED")
                .font(.system(size: 21, weight: .black, design: .rounded))
                .tracking(1.8)
                .foregroundStyle(Color(red: 1.0, green: 0.36, blue: 0.38))

            Text("COMBINATION WAS: \(formattedCombo)")
                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.68))

            FacetedGoldButton(
                title: "TRY AGAIN",
                tint: Color(red: 1.0, green: 0.42, blue: 0.42)
            ) {
                engine.startNewVault(animatedDoorClose: false)
            }
            .padding(.top, 4)
        }
    }

    private var bottomStatusBar: some View {
        VStack(spacing: 9) {
            HStack {
                HStack(spacing: 8) {
                    Text(formattedTime(engine.elapsedTime))
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.92))

                    if let best = engine.bestTime {
                        Text("BEST \(formattedTime(best))")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.30).opacity(0.88))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(CutCornerShape(cut: 4).fill(Color.white.opacity(0.06)))
                            .overlay(CutCornerShape(cut: 4).strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
                    }
                }

                Spacer()

                // Framed Attempts Crystal Tray
                HStack(spacing: 7) {
                    Text("TRIES")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(Color.white.opacity(0.42))

                    HStack(spacing: 5) {
                        ForEach(0..<VaultConfig.maxAttempts, id: \.self) { idx in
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
                Label("Circle / Scroll", systemImage: "hand.draw")
                Text("•").foregroundStyle(Color.white.opacity(0.22))
                Label("Force Press / Space", systemImage: "hand.tap")
                Spacer()
                if engine.vaultsCracked > 0 {
                    Text("★ \(engine.vaultsCracked)")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.30).opacity(0.85))
                }
            }
            .font(.system(size: 10.5, weight: .medium, design: .rounded))
            .foregroundStyle(Color.white.opacity(0.44))
        }
    }

    // MARK: - Helpers

    private var glowBackdropColor: Color {
        if engine.phase == .cracked || engine.phase == .unlocking {
            return Color(red: 0.98, green: 0.75, blue: 0.22)
        }
        switch engine.flash {
        case .lockSuccess: return Color(red: 0.18, green: 0.95, blue: 0.58)
        case .wrongAttempt: return Color(red: 1.0, green: 0.22, blue: 0.25)
        case .none: return Color(red: 0.30, green: 0.48, blue: 0.88)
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
