import SwiftUI

struct ContentView: View {
    @ObservedObject var engine: SafeGameEngine

    var body: some View {
        ZStack {
            // Deep low-poly studio slate background
            LinearGradient(
                colors: [
                    Color(red: 0.11, green: 0.13, blue: 0.19),
                    Color(red: 0.08, green: 0.10, blue: 0.15)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // Subtle ambient radial spotlight behind vault
            RadialGradient(
                colors: [
                    glowBackdropColor.opacity(0.20),
                    Color.clear
                ],
                center: UnitPoint(x: 0.5, y: 0.55),
                startRadius: 20,
                endRadius: 220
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
                        .padding(.top, 10)
                        .transition(.opacity)
                }

                // Main 3D Low-Poly Safe Viewport
                ZStack {
                    VaultInteractiveView(engine: engine)
                        .frame(maxWidth: .infinity)
                        .frame(height: engine.phase == .cracked ? 280 : 326)

                    // Center hub numeric readout overlaid right on the 3D octagonal center button
                    if engine.phase == .playing {
                        centerReadoutOverlay
                            .allowsHitTesting(false)
                            .transition(.opacity)
                    }
                }
                .padding(.top, engine.phase == .cracked ? 16 : 2)

                if engine.phase == .cracked {
                    victoryOverlay
                        .padding(.top, 4)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                } else if engine.phase == .failed {
                    failedOverlay
                        .padding(.top, 4)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                Spacer(minLength: 8)

                bottomStatusBar
                    .padding(.horizontal, 18)
                    .padding(.bottom, 14)
            }
        }
        .frame(width: 430, height: 590)
        .animation(.spring(response: 0.42, dampingFraction: 0.84), value: engine.phase)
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
                    .foregroundStyle(Color(red: 0.96, green: 0.74, blue: 0.26).opacity(0.85))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        CutCornerShape(cut: 4)
                            .fill(Color(red: 0.96, green: 0.74, blue: 0.26).opacity(0.12))
                    )
                    .overlay(
                        CutCornerShape(cut: 4)
                            .strokeBorder(Color(red: 0.96, green: 0.74, blue: 0.26).opacity(0.40), lineWidth: 1)
                    )
            }

            Spacer()

            HStack(spacing: 6) {
                FacetedIconButton(
                    systemName: engine.isMuted ? "iphone.radiowaves.left.and.right" : "speaker.wave.2.fill",
                    isActive: engine.isMuted,
                    activeColor: Color(red: 0.96, green: 0.74, blue: 0.26),
                    tooltip: engine.isMuted ? "Vibrate Only (Sound Off)" : "Sound + Haptics On"
                ) {
                    engine.toggleMute()
                }

                FacetedIconButton(
                    systemName: engine.isBlindMode ? "eye.slash.fill" : "eye.fill",
                    isActive: engine.isBlindMode,
                    activeColor: Color(red: 0.45, green: 0.78, blue: 1.0),
                    tooltip: engine.isBlindMode ? "Blind Mode On (Pure Feel!)" : "Toggle Blind Mode"
                ) {
                    engine.toggleBlindMode()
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
        let isCompact = engine.combination.count >= 4
        return HStack(spacing: isCompact ? 8 : 12) {
            ForEach(Array(engine.combination.enumerated()), id: \.offset) { idx, digit in
                TumblerTileView(
                    value: digit,
                    isLocked: idx < engine.lockedCount,
                    isActive: idx == engine.lockedCount && engine.phase == .playing,
                    isCompact: isCompact
                )
            }
        }
    }

    private var directionBanner: some View {
        HStack(spacing: 6) {
            Image(systemName: engine.activeDirection.symbol)
                .font(.system(size: 11, weight: .bold))
            Text(engine.wrongDirectionWarning ? "REVERSE! \(engine.activeDirection.label)" : engine.activeDirection.label)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .tracking(1.1)
        }
        .foregroundStyle(
            engine.wrongDirectionWarning
                ? Color(red: 1.0, green: 0.45, blue: 0.35)
                : Color.white.opacity(0.58)
        )
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(engine.wrongDirectionWarning ? Color.red.opacity(0.14) : Color.white.opacity(0.04))
        )
        .animation(.easeInOut(duration: 0.18), value: engine.activeDirection)
        .animation(.easeInOut(duration: 0.18), value: engine.wrongDirectionWarning)
    }

    private var centerReadoutOverlay: some View {
        let scale = 1.0 - engine.forcePressure * 0.08
        return Group {
            if engine.isBlindMode {
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.28 + engine.forcePressure * 0.45))
            } else {
                Text(String(format: "%02d", engine.currentTick))
                    .font(.system(size: 32, weight: .heavy, design: .monospaced))
                    .foregroundStyle(
                        engine.flash == .hotPin
                            ? Color(red: 1.0, green: 0.86, blue: 0.42)
                            : Color.white.opacity(0.94)
                    )
                    .shadow(color: Color.black.opacity(0.55), radius: 3, y: 1)
            }
        }
        .scaleEffect(scale)
        .offset(y: 1)
    }

    private var victoryOverlay: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Text("VAULT")
                    .foregroundStyle(Color(red: 0.98, green: 0.78, blue: 0.28))
                Text("CRACKED")
                    .foregroundStyle(Color(red: 0.18, green: 0.94, blue: 0.62))
            }
            .font(.system(size: 22, weight: .black, design: .rounded))
            .tracking(2.0)

            VStack(spacing: 3) {
                Text("\(engine.currentLoot.title)  •  \(engine.currentLoot.subtitle)")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 1.0, green: 0.87, blue: 0.50))

                Text("TIME: \(formattedTime(engine.elapsedTime))   |   CODE: \(formattedCombo)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.68))
            }

            FacetedGoldButton(
                title: "NEXT VAULT",
                tint: Color(red: 0.96, green: 0.74, blue: 0.26)
            ) {
                engine.startNewVault(animatedDoorClose: true)
            }
            .padding(.top, 6)
        }
    }

    private var failedOverlay: some View {
        VStack(spacing: 8) {
            Text("ALARM TRIGGERED")
                .font(.system(size: 20, weight: .black, design: .rounded))
                .tracking(1.8)
                .foregroundStyle(Color(red: 1.0, green: 0.36, blue: 0.38))

            Text("COMBINATION WAS: \(formattedCombo)")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.65))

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
        VStack(spacing: 7) {
            HStack {
                HStack(spacing: 10) {
                    Text(formattedTime(engine.elapsedTime))
                        .font(.system(size: 15, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.88))

                    if let best = engine.bestTime {
                        Text("BEST \(formattedTime(best))")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color(red: 0.96, green: 0.74, blue: 0.26).opacity(0.75))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.white.opacity(0.05))
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                }

                Spacer()

                HStack(spacing: 6) {
                    ForEach(0..<VaultConfig.maxAttempts, id: \.self) { idx in
                        AttemptCrystalView(isLit: idx < engine.attemptsLeft)
                    }
                }
            }

            HStack {
                Text("Circle on trackpad or scroll  •  Force press / Click / Space to lock")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.36))
                Spacer()
                if engine.vaultsCracked > 0 {
                    Text("★ \(engine.vaultsCracked)")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(red: 0.96, green: 0.74, blue: 0.26).opacity(0.72))
                }
            }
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
        case .hotPin: return Color(red: 1.0, green: 0.78, blue: 0.24)
        default: return Color(red: 0.30, green: 0.48, blue: 0.88)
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
