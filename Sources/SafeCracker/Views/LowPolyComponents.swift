import SwiftUI

/// Subtle low-poly triangulated geometric studio backdrop that elevates the window depth.
struct LowPolyBackdropView: View {
    var body: some View {
        Canvas { ctx, size in
            let cols = 5
            let rows = 7
            let cellW = size.width / CGFloat(cols)
            let cellH = size.height / CGFloat(rows)

            func point(_ c: Int, _ r: Int) -> CGPoint {
                var x = CGFloat(c) * cellW
                var y = CGFloat(r) * cellH
                if c > 0 && c < cols && r > 0 && r < rows {
                    let jx = sin(Double(c * 29 + r * 13)) * 18.0
                    let jy = cos(Double(c * 17 + r * 31)) * 18.0
                    x += CGFloat(jx)
                    y += CGFloat(jy)
                }
                return CGPoint(x: x, y: y)
            }

            for r in 0..<rows {
                for c in 0..<cols {
                    let p00 = point(c, r)
                    let p10 = point(c + 1, r)
                    let p01 = point(c, r + 1)
                    let p11 = point(c + 1, r + 1)

                    let shade1 = 0.014 + 0.018 * abs(sin(Double(c * 7 + r * 11)))
                    let shade2 = 0.008 + 0.016 * abs(cos(Double(c * 13 + r * 5)))

                    var t1 = Path()
                    t1.move(to: p00)
                    t1.addLine(to: p10)
                    t1.addLine(to: p11)
                    t1.closeSubpath()
                    ctx.fill(t1, with: .color(Color.white.opacity(shade1)))
                    ctx.stroke(t1, with: .color(Color.white.opacity(0.018)), lineWidth: 0.6)

                    var t2 = Path()
                    t2.move(to: p00)
                    t2.addLine(to: p11)
                    t2.addLine(to: p01)
                    t2.closeSubpath()
                    ctx.fill(t2, with: .color(Color.white.opacity(shade2)))
                    ctx.stroke(t2, with: .color(Color.white.opacity(0.018)), lineWidth: 0.6)
                }
            }
        }
        // Rasterize static low-poly geometric mesh once into a Metal layer!
        .drawingGroup(opaque: false)
        .allowsHitTesting(false)
    }
}

/// Low-poly octagonal chamfered rectangle shape matching our concept mockup.
struct CutCornerShape: InsettableShape {
    var cut: CGFloat = 10
    var insetAmount: CGFloat = 0

    func inset(by amount: CGFloat) -> some InsettableShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let c = min(cut, min(r.width, r.height) * 0.4)
        var p = Path()
        p.move(to: CGPoint(x: r.minX + c, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - c, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + c))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
        p.addLine(to: CGPoint(x: r.maxX - c, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + c, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY - c))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
        p.closeSubpath()
        return p
    }
}

/// Faceted diamond crystal used for attempt indicators and tumbler status gems.
struct DiamondShape: InsettableShape {
    var insetAmount: CGFloat = 0

    func inset(by amount: CGFloat) -> some InsettableShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.midY))
        p.closeSubpath()
        return p
    }
}

struct TumblerTileView: View {
    let stepIndex: Int
    let value: Int
    let direction: TurnDirection
    let isLocked: Bool
    let isActive: Bool
    let totalPins: Int
    let accentColor: Color
    var maxTileWidth: CGFloat? = nil
    var compactHeight: Bool = false

    private var tileWidth: CGFloat {
        let base: CGFloat
        switch totalPins {
        case 1: base = 98
        case 2: base = 92
        case 3: base = 88
        case 4: base = 76
        default: base = 64
        }
        if let cap = maxTileWidth {
            return min(base, cap)
        }
        return base
    }

    private var tileHeight: CGFloat {
        if compactHeight {
            switch totalPins {
            case 1...3: return 60
            case 4: return 56
            default: return 52
            }
        }
        switch totalPins {
        case 1...3: return 72
        case 4: return 66
        default: return 60
        }
    }

    private var cutSize: CGFloat {
        switch totalPins {
        case 1...3: return compactHeight ? 8 : 10
        case 4: return 7
        default: return 6
        }
    }

    private var digitFontSize: CGFloat {
        if tileWidth < 60 {
            return compactHeight ? 17 : 18
        }
        if compactHeight {
            switch totalPins {
            case 1...3: return 23
            case 4: return 20
            default: return 18
            }
        }
        switch totalPins {
        case 1...3: return 27
        case 4: return 23
        default: return 20
        }
    }

    var body: some View {
        ZStack {
            // Base faceted tile
            CutCornerShape(cut: cutSize)
                .fill(
                    isLocked
                        ? LinearGradient(
                            colors: [
                                Color(red: 0.99, green: 0.85, blue: 0.42),
                                Color(red: 0.91, green: 0.67, blue: 0.19),
                                Color(red: 0.74, green: 0.49, blue: 0.12)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        : LinearGradient(
                            colors: [
                                Color(red: 0.19, green: 0.22, blue: 0.31),
                                Color(red: 0.11, green: 0.13, blue: 0.19)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                )
                .overlay(
                    CutCornerShape(cut: cutSize)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(isLocked ? 0.28 : 0.09), Color.clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                )
                .overlay(
                    CutCornerShape(cut: cutSize)
                        .strokeBorder(
                            isLocked
                                ? Color(red: 1.0, green: 0.92, blue: 0.62).opacity(0.9)
                                : (isActive
                                    ? accentColor.opacity(0.95)
                                    : Color.white.opacity(0.12)),
                            lineWidth: isActive ? 2.0 : 1.2
                        )
                )
                .shadow(
                    color: isLocked
                        ? Color(red: 0.96, green: 0.72, blue: 0.20).opacity(0.35)
                        : (isActive ? accentColor.opacity(0.28) : .clear),
                    radius: isActive || isLocked ? 11 : 0
                )

            VStack(spacing: totalPins >= 5 ? 1 : 2) {
                HStack(spacing: 4) {
                    DiamondShape()
                        .fill(
                            isLocked
                                ? Color(red: 0.16, green: 0.96, blue: 0.60)
                                : (isActive ? accentColor : Color.white.opacity(0.18))
                        )
                        .frame(width: totalPins >= 5 ? 6.5 : 8, height: totalPins >= 5 ? 6.5 : 8)
                        .shadow(color: isLocked ? Color(red: 0.18, green: 0.96, blue: 0.60).opacity(0.9) : .clear, radius: 4)

                    Image(systemName: direction.symbol)
                        .font(.system(size: totalPins >= 5 ? 8 : 9, weight: .bold))
                        .foregroundStyle(
                            isLocked
                                ? Color(red: 0.14, green: 0.16, blue: 0.20).opacity(0.70)
                                : (isActive ? accentColor : Color.white.opacity(0.32))
                        )
                }

                Text(isLocked ? String(format: "%02d", value) : "??")
                    .font(.system(size: digitFontSize, weight: .heavy, design: .monospaced))
                    .foregroundStyle(
                        isLocked
                            ? Color(red: 0.10, green: 0.12, blue: 0.17)
                            : (isActive ? Color.white : Color.white.opacity(0.34))
                    )
            }
            .padding(.top, 2)
        }
        .frame(width: tileWidth, height: tileHeight)
        .scaleEffect(isLocked ? 1.03 : 1.0)
        .animation(.easeOut(duration: 0.22), value: isLocked)
        .animation(.easeOut(duration: 0.18), value: isActive)
    }
}

/// Isolated center hub HUD so 60–120 Hz dial ticks & Force Touch pressure never redraw ContentView.
struct CenterHubHUDView: View {
    @ObservedObject var readout: DialReadoutModel
    var isBlind: Bool = false

    var body: some View {
        ZStack {
            ForcePressRingView(pressure: readout.forcePressure)
            if isBlind {
                Image(systemName: "eye.slash.fill")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Color(red: 0.80, green: 0.64, blue: 1.0).opacity(0.88))
                    .shadow(color: Color.black.opacity(0.65), radius: 3, y: 1)
                    .scaleEffect(1.0 - readout.forcePressure * 0.08)
            } else {
                Text(String(format: "%02d", readout.currentTick))
                    .font(.system(size: 32, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.95))
                    .shadow(color: Color.black.opacity(0.60), radius: 3, y: 1)
                    .scaleEffect(1.0 - readout.forcePressure * 0.08)
            }
        }
        .allowsHitTesting(false)
    }
}

/// Isolated 10 Hz timer readout (supports both stopwatch & Endless Alarm countdown) without redrawing ContentView.
struct LiveTimerTextView: View {
    @ObservedObject var timerModel: TimerDisplayModel
    let fontSize: CGFloat

    var body: some View {
        if let remaining = timerModel.countdownRemaining {
            let isUrgent = remaining <= 5.0
            let pulseFrac = isUrgent ? abs(sin(remaining * .pi * (remaining <= 2.5 ? 2.0 : 1.0))) : 0.0
            HStack(spacing: 4) {
                Image(systemName: "timer")
                    .font(.system(size: fontSize - 3, weight: .bold))
                Text(Self.format(remaining))
                    .font(.system(size: fontSize, weight: .heavy, design: .monospaced))
            }
            .foregroundStyle(
                isUrgent
                    ? Color(red: 1.0, green: 0.30, blue: 0.32)
                    : Color(red: 1.0, green: 0.68, blue: 0.26)
            )
            .scaleEffect(1.0 + CGFloat(pulseFrac) * 0.065)
            .shadow(color: isUrgent ? Color.red.opacity(0.45 * pulseFrac) : .clear, radius: 6)
        } else {
            Text(Self.format(timerModel.elapsedTime))
                .font(.system(size: fontSize, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.92))
        }
    }

    static func format(_ t: TimeInterval) -> String {
        let minutes = Int(t) / 60
        let seconds = Int(t) % 60
        let tenths = Int((t * 10).truncatingRemainder(dividingBy: 10))
        return String(format: "%02d:%02d.%d", minutes, seconds, tenths)
    }
}

/// Pure finger-pressure gauge ring around the center hub (reflects Force Touch depth only — zero target spoiler).
struct ForcePressRingView: View {
    let pressure: Double

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(pressure > 0.04 ? 0.12 : 0.0), lineWidth: 3.5)
            Circle()
                .trim(from: 0, to: CGFloat(max(0, min(1, pressure))))
                .stroke(
                    LinearGradient(
                        colors: [
                            Color(red: 0.99, green: 0.84, blue: 0.36),
                            Color(red: 0.18, green: 0.94, blue: 0.62)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
        }
        .frame(width: 96, height: 96)
        .opacity(pressure > 0.03 ? 1.0 : 0.0)
    }
}

struct AttemptCrystalView: View {
    let isLit: Bool
    var size: CGFloat = 14

    var body: some View {
        DiamondShape()
            .fill(
                isLit
                    ? LinearGradient(
                        colors: [
                            Color(red: 1.0, green: 0.52, blue: 0.50),
                            Color(red: 0.94, green: 0.24, blue: 0.28)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    : LinearGradient(
                        colors: [Color.white.opacity(0.08), Color.white.opacity(0.04)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
            )
            .overlay(
                DiamondShape()
                    .strokeBorder(
                        isLit ? Color(red: 1.0, green: 0.75, blue: 0.72).opacity(0.8) : Color.white.opacity(0.16),
                        lineWidth: 1
                    )
            )
            .frame(width: size, height: size)
            .shadow(color: isLit ? Color(red: 1.0, green: 0.28, blue: 0.30).opacity(0.65) : .clear, radius: 5)
            .scaleEffect(isLit ? 1.0 : 0.84)
            .animation(.easeOut(duration: 0.20), value: isLit)
    }
}

struct FacetedIconButton: View {
    let systemName: String
    let isActive: Bool
    let activeColor: Color
    let tooltip: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(isActive ? activeColor : Color.white.opacity(isHovered ? 0.92 : 0.66))
                .frame(width: 30, height: 28)
                .background(
                    CutCornerShape(cut: 5)
                        .fill(isActive ? activeColor.opacity(0.17) : Color.white.opacity(isHovered ? 0.11 : 0.06))
                )
                .overlay(
                    CutCornerShape(cut: 5)
                        .strokeBorder(
                            isActive ? activeColor.opacity(0.60) : Color.white.opacity(isHovered ? 0.28 : 0.14),
                            lineWidth: 1
                        )
                )
        }
        .buttonStyle(.plain)
        .macHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .platformTooltip(tooltip)
    }
}

struct FacetedGoldButton: View {
    let title: String
    let tint: Color
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .tracking(1.3)
                .lineLimit(1)
                .minimumScaleFactor(0.74)
                .foregroundStyle(Color(red: 0.09, green: 0.11, blue: 0.16))
                .padding(.horizontal, 20)
                .padding(.vertical, 11)
                .background(
                    CutCornerShape(cut: 8)
                        .fill(
                            LinearGradient(
                                colors: [tint.opacity(1.0), tint.opacity(0.75)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .overlay(
                    CutCornerShape(cut: 8)
                        .strokeBorder(Color.white.opacity(isHovered ? 0.78 : 0.45), lineWidth: 1.2)
                )
                .shadow(color: tint.opacity(isHovered ? 0.58 : 0.30), radius: isHovered ? 12 : 7)
                .scaleEffect(isHovered ? 1.03 : 1.0)
        }
        .buttonStyle(.plain)
        .macHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.14), value: isHovered)
    }
}

/// 3-star rating showcase on Victory screen with clear No-Mistakes & Speed criteria pills.
struct VictoryStarsRowView: View {
    let stars: Int
    let noMistakes: Bool
    let fastEnough: Bool
    let speedLimitSeconds: Int
    let l10n: L10n

    var body: some View {
        VStack(spacing: 5) {
            HStack(spacing: 8) {
                ForEach(1...3, id: \.self) { idx in
                    let isEarned = idx <= stars
                    let size: CGFloat = (idx == 2) ? 23 : 19
                    Image(systemName: isEarned ? "star.fill" : "star")
                        .font(.system(size: size, weight: .bold))
                        .foregroundStyle(
                            isEarned
                                ? LinearGradient(
                                    colors: [
                                        Color(red: 1.0, green: 0.91, blue: 0.48),
                                        Color(red: 0.96, green: 0.71, blue: 0.18)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                                : LinearGradient(
                                    colors: [Color.white.opacity(0.22), Color.white.opacity(0.14)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                        )
                        .shadow(color: isEarned ? Color(red: 0.99, green: 0.78, blue: 0.22).opacity(0.55) : .clear, radius: 6)
                        .offset(y: idx == 2 ? -2 : 0)
                }
            }

            // Clear compact criteria chips so players immediately know how to get 3 stars!
            HStack(spacing: 8) {
                criteriaChip(
                    icon: noMistakes ? "checkmark.circle.fill" : "xmark.circle",
                    text: l10n.noMistakesLabel,
                    met: noMistakes,
                    activeColor: Color(red: 0.18, green: 0.94, blue: 0.62)
                )
                criteriaChip(
                    icon: fastEnough ? "bolt.fill" : "clock",
                    text: l10n.speedStarLabel(speedLimitSeconds),
                    met: fastEnough,
                    activeColor: Color(red: 0.99, green: 0.80, blue: 0.30)
                )
            }
        }
    }

    private func criteriaChip(icon: String, text: String, met: Bool, activeColor: Color) -> some View {
        HStack(spacing: 3.5) {
            Image(systemName: icon)
                .font(.system(size: 8.5, weight: .bold))
            Text(text)
                .font(.system(size: 8.5, weight: .heavy, design: .monospaced))
        }
        .foregroundStyle(met ? activeColor : Color.white.opacity(0.38))
        .padding(.horizontal, 6.5)
        .padding(.vertical, 2.5)
        .background(CutCornerShape(cut: 3).fill(met ? activeColor.opacity(0.14) : Color.white.opacity(0.04)))
        .overlay(CutCornerShape(cut: 3).strokeBorder(met ? activeColor.opacity(0.45) : Color.white.opacity(0.10), lineWidth: 0.8))
    }
}

/// Compact 3-star strip shown inside each completed tile on the 50-level grid.
struct MiniLevelStarsView: View {
    let stars: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...3, id: \.self) { idx in
                Image(systemName: idx <= stars ? "star.fill" : "star")
                    .font(.system(size: 7.5, weight: .bold))
                    .foregroundStyle(
                        idx <= stars
                            ? Color(red: 0.12, green: 0.14, blue: 0.19)
                            : Color(red: 0.12, green: 0.14, blue: 0.19).opacity(0.28)
                    )
            }
        }
    }
}

/// Compact collection strip displayed on Victory (click any discovered badge to inspect its 3D diorama!).
struct LootCollectionBadgeRow: View {
    let items: [LootItem]
    let discovered: Set<LootItem>
    let current: LootItem
    let isRareGroup: Bool
    let l10n: L10n
    let onSelect: (LootItem) -> Void

    var body: some View {
        let foundCount = items.filter { discovered.contains($0) }.count
        let activeTint = isRareGroup
            ? Color(red: 0.98, green: 0.78, blue: 0.28)
            : Color(red: 0.45, green: 0.80, blue: 1.0)

        HStack(spacing: 6) {
            ForEach(items) { item in
                let isFound = discovered.contains(item)
                let isCurrent = item == current
                Button {
                    if isFound {
                        onSelect(item)
                    }
                } label: {
                    HStack(spacing: 4) {
                        if isRareGroup {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(isFound ? activeTint : Color.white.opacity(0.16))
                                .shadow(color: isCurrent ? activeTint.opacity(0.85) : .clear, radius: 4)
                        } else {
                            DiamondShape()
                                .fill(isFound ? activeTint : Color.white.opacity(0.14))
                                .frame(width: 8, height: 8)
                                .shadow(color: isCurrent ? activeTint.opacity(0.85) : .clear, radius: 4)
                        }
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 5)
                    .background(
                        CutCornerShape(cut: 4)
                            .fill(isCurrent ? activeTint.opacity(0.22) : Color.white.opacity(0.05))
                    )
                    .overlay(
                        CutCornerShape(cut: 4)
                            .strokeBorder(
                                isCurrent ? activeTint.opacity(0.78) : Color.white.opacity(isFound ? 0.22 : 0.10),
                                lineWidth: 1
                            )
                    )
                }
                .buttonStyle(.plain)
                .platformTooltip(isFound ? l10n.lootTitle(item) : l10n.lockedTreasureTitle)
            }

            Text("\(foundCount)/\(items.count) \(isRareGroup ? l10n.rareBadge : l10n.treasuresWord)")
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(isRareGroup ? activeTint.opacity(0.85) : Color.white.opacity(0.56))
                .padding(.leading, 4)
        }
    }
}

/// Isolated pulsing crimson edge-vignette warning for the final 5 seconds of timed vaults.
/// Observes TimerDisplayModel directly so 10 Hz countdown ticks never redraw ContentView (0 competing haptics!).
struct UrgentTimerVignetteView: View {
    @ObservedObject var timerModel: TimerDisplayModel
    let isPlayingActive: Bool

    var body: some View {
        let remaining = isPlayingActive ? (timerModel.countdownRemaining ?? 99.0) : 99.0
        let active = remaining > 0.0 && remaining <= 5.0
        let urgency = active ? min(1.0, max(0.0, (5.0 - remaining) / 5.0)) : 0.0
        let freq = remaining <= 2.5 ? 2.0 : 1.0
        let wave = active ? (0.45 + 0.55 * abs(sin(remaining * .pi * freq))) : 0.0
        let strength = active ? (0.28 + 0.44 * urgency) * wave : 0.0
        let edgeColor = Color(red: 1.0, green: 0.14, blue: 0.18)

        GeometryReader { geo in
            let vBand = max(56, geo.size.height * 0.12)
            let hBand = max(36, geo.size.width * 0.12)
            ZStack {
                // Top edge glow
                VStack(spacing: 0) {
                    LinearGradient(colors: [edgeColor.opacity(strength * 0.95), .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: vBand)
                    Spacer()
                }
                // Bottom edge glow
                VStack(spacing: 0) {
                    Spacer()
                    LinearGradient(colors: [edgeColor.opacity(strength * 0.95), .clear], startPoint: .bottom, endPoint: .top)
                        .frame(height: vBand)
                }
                // Left edge glow
                HStack(spacing: 0) {
                    LinearGradient(colors: [edgeColor.opacity(strength * 0.82), .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: hBand)
                    Spacer()
                }
                // Right edge glow
                HStack(spacing: 0) {
                    Spacer()
                    LinearGradient(colors: [edgeColor.opacity(strength * 0.82), .clear], startPoint: .trailing, endPoint: .leading)
                        .frame(width: hBand)
                }
                // Subtle outer rim highlight for clear peripheral awareness
                Rectangle()
                    .strokeBorder(edgeColor.opacity(strength * 0.72), lineWidth: 2.5)
            }
        }
        .opacity(active ? 1.0 : 0.0)
        .animation(.linear(duration: 0.10), value: remaining)
        .allowsHitTesting(false)
    }
}

/// Lightweight, self-terminating low-poly diamond confetti burst for 3-star & Boss victories (zero idle GPU/CPU cost).
struct VictoryConfettiView: View {
    let burstID: UUID
    let isBoss: Bool

    @State private var startDate: Date = Date()
    @State private var isActive: Bool = true

    private struct Shard {
        let angle: Double
        let speed: Double
        let size: CGFloat
        let spinSpeed: Double
        let color: Color
        let drift: Double
    }

    private let shards: [Shard] = {
        let palette: [Color] = [
            Color(red: 1.0, green: 0.86, blue: 0.34),
            Color(red: 0.99, green: 0.72, blue: 0.18),
            Color(red: 0.18, green: 0.95, blue: 0.62),
            Color(red: 0.45, green: 0.82, blue: 1.0),
            Color(red: 1.0, green: 0.96, blue: 0.78)
        ]
        var list: [Shard] = []
        for i in 0..<34 {
            let frac = Double(i) / 34.0
            let spread = -Double.pi * 0.88 + frac * Double.pi * 0.76
            let jitter = sin(Double(i * 19 + 7)) * 0.18
            let speed = 210.0 + abs(cos(Double(i * 13 + 3))) * 240.0
            let sz = CGFloat(6.0 + abs(sin(Double(i * 11))) * 5.5)
            let spin = (i % 2 == 0 ? 1.0 : -1.0) * (4.0 + Double(i % 5) * 1.4)
            let drift = sin(Double(i * 23)) * 28.0
            list.append(Shard(angle: spread + jitter, speed: speed, size: sz, spinSpeed: spin, color: palette[i % palette.count], drift: drift))
        }
        return list
    }()

    var body: some View {
        Group {
            if isActive {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                    let t = max(0.0, timeline.date.timeIntervalSince(startDate))
                    let duration: Double = isBoss ? 2.4 : 2.0
                    Canvas { ctx, size in
                        guard t < duration else { return }
                        let progress = t / duration
                        let alpha = progress < 0.72 ? 1.0 : max(0.0, 1.0 - (progress - 0.72) / 0.28)
                        let origin = CGPoint(x: size.width * 0.5, y: size.height * 0.34)
                        let gravity = 460.0

                        for s in shards {
                            let vx = cos(s.angle) * s.speed + s.drift
                            let vy = sin(s.angle) * s.speed - (isBoss ? 70.0 : 40.0)
                            let x = origin.x + CGFloat(vx * t)
                            let y = origin.y + CGFloat(vy * t + 0.5 * gravity * t * t)
                            let rot = Angle.radians(s.spinSpeed * t)
                            let scaleX = max(0.25, abs(cos(s.spinSpeed * t * 0.7)))

                            var diamond = Path()
                            let r = s.size * (isBoss ? 1.12 : 1.0)
                            diamond.move(to: CGPoint(x: 0, y: -r))
                            diamond.addLine(to: CGPoint(x: r * 0.72 * scaleX, y: 0))
                            diamond.addLine(to: CGPoint(x: 0, y: r))
                            diamond.addLine(to: CGPoint(x: -r * 0.72 * scaleX, y: 0))
                            diamond.closeSubpath()

                            var sub = ctx
                            sub.opacity = alpha
                            sub.translateBy(x: x, y: y)
                            sub.rotate(by: rot)
                            sub.fill(diamond, with: .color(s.color))
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear { triggerBurst() }
        .onChange(of: burstID) { triggerBurst() }
    }

    private func triggerBurst() {
        startDate = Date()
        isActive = true
        let stopAfter = isBoss ? 2.45 : 2.05
        let captured = startDate
        DispatchQueue.main.asyncAfter(deadline: .now() + stopAfter) {
            if startDate == captured {
                isActive = false
            }
        }
    }
}
