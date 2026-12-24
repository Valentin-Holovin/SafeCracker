import SwiftUI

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
    let value: Int
    let isLocked: Bool
    let isActive: Bool
    let isCompact: Bool

    var body: some View {
        ZStack {
            // Base faceted tile
            CutCornerShape(cut: isCompact ? 8 : 10)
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
                                Color(red: 0.18, green: 0.21, blue: 0.29),
                                Color(red: 0.12, green: 0.14, blue: 0.20)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                )
                .overlay(
                    // Subtle diagonal low-poly facet highlight
                    CutCornerShape(cut: isCompact ? 8 : 10)
                        .fill(
                            LinearGradient(
                                colors: [Color.white.opacity(isLocked ? 0.26 : 0.08), Color.clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                )
                .overlay(
                    CutCornerShape(cut: isCompact ? 8 : 10)
                        .strokeBorder(
                            isLocked
                                ? Color(red: 1.0, green: 0.92, blue: 0.62).opacity(0.85)
                                : (isActive
                                    ? Color(red: 0.96, green: 0.74, blue: 0.26).opacity(0.95)
                                    : Color.white.opacity(0.12)),
                            lineWidth: isActive ? 2.0 : 1.2
                        )
                )
                .shadow(
                    color: isLocked
                        ? Color(red: 0.96, green: 0.72, blue: 0.20).opacity(0.32)
                        : (isActive ? Color(red: 0.96, green: 0.72, blue: 0.20).opacity(0.24) : .clear),
                    radius: isActive || isLocked ? 10 : 0
                )

            VStack(spacing: 3) {
                // Top emerald gem when locked
                DiamondShape()
                    .fill(
                        isLocked
                            ? Color(red: 0.18, green: 0.96, blue: 0.60)
                            : (isActive ? Color(red: 0.96, green: 0.74, blue: 0.26).opacity(0.6) : Color.white.opacity(0.12))
                    )
                    .frame(width: 9, height: 9)
                    .shadow(color: isLocked ? Color(red: 0.18, green: 0.96, blue: 0.60).opacity(0.9) : .clear, radius: 5)

                Text(isLocked ? String(format: "%02d", value) : "??")
                    .font(.system(size: isCompact ? 22 : 27, weight: .heavy, design: .monospaced))
                    .foregroundStyle(
                        isLocked
                            ? Color(red: 0.11, green: 0.13, blue: 0.18)
                            : (isActive ? Color.white : Color.white.opacity(0.38))
                    )
            }
            .padding(.top, 2)
        }
        .frame(width: isCompact ? 68 : 82, height: isCompact ? 62 : 70)
        .scaleEffect(isLocked ? 1.03 : 1.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.62), value: isLocked)
        .animation(.easeOut(duration: 0.2), value: isActive)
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
            .frame(width: 15, height: 15)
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

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(isActive ? activeColor : Color.white.opacity(0.68))
                .frame(width: 30, height: 28)
                .background(
                    CutCornerShape(cut: 5)
                        .fill(isActive ? activeColor.opacity(0.16) : Color.white.opacity(0.06))
                )
                .overlay(
                    CutCornerShape(cut: 5)
                        .strokeBorder(isActive ? activeColor.opacity(0.55) : Color.white.opacity(0.14), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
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
                .foregroundStyle(Color(red: 0.10, green: 0.12, blue: 0.16))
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
                        .strokeBorder(Color.white.opacity(isHovered ? 0.75 : 0.42), lineWidth: 1.2)
                )
                .shadow(color: tint.opacity(isHovered ? 0.55 : 0.30), radius: isHovered ? 12 : 7)
                .scaleEffect(isHovered ? 1.03 : 1.0)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.14), value: isHovered)
    }
}
