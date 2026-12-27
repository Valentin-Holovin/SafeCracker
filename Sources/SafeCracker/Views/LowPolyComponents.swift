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

    var body: some View {
        ZStack {
            // Base faceted tile
            CutCornerShape(cut: 10)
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
                    CutCornerShape(cut: 10)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(isLocked ? 0.28 : 0.09), Color.clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                )
                .overlay(
                    CutCornerShape(cut: 10)
                        .strokeBorder(
                            isLocked
                                ? Color(red: 1.0, green: 0.92, blue: 0.62).opacity(0.9)
                                : (isActive
                                    ? Color(red: 0.98, green: 0.76, blue: 0.28).opacity(0.95)
                                    : Color.white.opacity(0.12)),
                            lineWidth: isActive ? 2.0 : 1.2
                        )
                )
                .shadow(
                    color: isLocked
                        ? Color(red: 0.96, green: 0.72, blue: 0.20).opacity(0.35)
                        : (isActive ? Color(red: 0.96, green: 0.72, blue: 0.20).opacity(0.28) : .clear),
                    radius: isActive || isLocked ? 12 : 0
                )

            VStack(spacing: 2) {
                // Top step header: emerald status gem + direction indicator
                HStack(spacing: 4) {
                    DiamondShape()
                        .fill(
                            isLocked
                                ? Color(red: 0.16, green: 0.96, blue: 0.60)
                                : (isActive ? Color(red: 0.98, green: 0.76, blue: 0.28) : Color.white.opacity(0.18))
                        )
                        .frame(width: 8, height: 8)
                        .shadow(color: isLocked ? Color(red: 0.18, green: 0.96, blue: 0.60).opacity(0.9) : .clear, radius: 4)

                    Image(systemName: direction.symbol)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(
                            isLocked
                                ? Color(red: 0.14, green: 0.16, blue: 0.20).opacity(0.70)
                                : (isActive ? Color(red: 0.98, green: 0.80, blue: 0.36) : Color.white.opacity(0.32))
                        )
                }

                Text(isLocked ? String(format: "%02d", value) : "??")
                    .font(.system(size: 27, weight: .heavy, design: .monospaced))
                    .foregroundStyle(
                        isLocked
                            ? Color(red: 0.10, green: 0.12, blue: 0.17)
                            : (isActive ? Color.white : Color.white.opacity(0.34))
                    )
            }
            .padding(.top, 2)
        }
        .frame(width: 88, height: 72)
        .scaleEffect(isLocked ? 1.03 : 1.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.62), value: isLocked)
        .animation(.easeOut(duration: 0.2), value: isActive)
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
                .shadow(color: Color(red: 0.98, green: 0.78, blue: 0.28).opacity(pressure * 0.65), radius: 6)
        }
        .frame(width: 96, height: 96)
        .opacity(pressure > 0.03 ? 1.0 : 0.0)
        .animation(.easeOut(duration: 0.06), value: pressure)
    }
}

struct AttemptCrystalView: View {
    let isLit: Bool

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
            .frame(width: 14, height: 14)
            .shadow(color: isLit ? Color(red: 1.0, green: 0.28, blue: 0.30).opacity(0.65) : .clear, radius: 5)
            .scaleEffect(isLit ? 1.0 : 0.84)
            .animation(.spring(response: 0.25, dampingFraction: 0.65), value: isLit)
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
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .help(tooltip)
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
                .tracking(1.6)
                .foregroundStyle(Color(red: 0.09, green: 0.11, blue: 0.16))
                .padding(.horizontal, 26)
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
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.14), value: isHovered)
    }
}

/// Compact, crystal-clear visual onboarding guide shown on first launch or via the `?` button.
struct HowToPlayOverlayView: View {
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.06, blue: 0.10)
                .opacity(0.80)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text("HOW TO CRACK THE VAULT")
                        .font(.system(size: 15, weight: .black, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(Color(red: 0.99, green: 0.82, blue: 0.34))

                    Text("No visual hints — trust your trackpad vibration")
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.62))
                }

                VStack(alignment: .leading, spacing: 12) {
                    guideRow(
                        icon: "arrow.triangle.2.circlepath",
                        tint: Color(red: 0.45, green: 0.78, blue: 1.0),
                        title: "1. Spin in the shown direction",
                        detail: "Trace circles on the trackpad or use 2-finger scroll (↻ → ↺ → ↻). Arrows ← → nudge by 1."
                    )

                    guideRow(
                        icon: "waveform.path.ecg",
                        tint: Color(red: 0.98, green: 0.78, blue: 0.26),
                        title: "2. Feel the secret vibration",
                        detail: "Wrong numbers are silent. A light tick warns 1–2 away, and the exact digit rumbles continuously."
                    )

                    guideRow(
                        icon: "hand.tap.fill",
                        tint: Color(red: 0.18, green: 0.94, blue: 0.62),
                        title: "3. Lock all 3 pins",
                        detail: "Deep-press Force Touch, click, or hit Space when you feel the rumble to open the vault."
                    )
                }
                .padding(.vertical, 4)

                FacetedGoldButton(
                    title: "START CRACKING",
                    tint: Color(red: 0.96, green: 0.74, blue: 0.26),
                    action: onDismiss
                )
            }
            .padding(22)
            .frame(width: 368)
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

/// Compact 4-treasure collection strip displayed on Victory (click any discovered gem to inspect its 3D diorama!).
struct LootCollectionBadgeRow: View {
    let discovered: Set<LootItem>
    let current: LootItem
    let onSelect: (LootItem) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(LootItem.allCases) { item in
                let isFound = discovered.contains(item)
                let isCurrent = item == current
                Button {
                    if isFound {
                        onSelect(item)
                    }
                } label: {
                    HStack(spacing: 4) {
                        DiamondShape()
                            .fill(isFound ? Color(red: 0.98, green: 0.78, blue: 0.28) : Color.white.opacity(0.14))
                            .frame(width: 8, height: 8)
                            .shadow(color: isCurrent ? Color(red: 0.98, green: 0.78, blue: 0.28).opacity(0.85) : .clear, radius: 4)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 5)
                    .background(
                        CutCornerShape(cut: 4)
                            .fill(isCurrent ? Color(red: 0.98, green: 0.78, blue: 0.28).opacity(0.22) : Color.white.opacity(0.05))
                    )
                    .overlay(
                        CutCornerShape(cut: 4)
                            .strokeBorder(
                                isCurrent ? Color(red: 0.98, green: 0.78, blue: 0.28).opacity(0.75) : Color.white.opacity(isFound ? 0.22 : 0.10),
                                lineWidth: 1
                            )
                    )
                }
                .buttonStyle(.plain)
                .help(isFound ? "Inspect \(item.title)" : "Undiscovered Treasure")
            }

            Text("\(discovered.count)/\(LootItem.allCases.count) TREASURES")
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.56))
                .padding(.leading, 4)
        }
    }
}
