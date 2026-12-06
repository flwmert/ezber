import SwiftUI

/// Kıvı: Ezber'in alev maskotu. Tamamen kodla çizilir, ruh hali ve aksesuarı değişebilir.
enum MascotMood: String {
    case happy, cheer, sad, wow, think, sleepy, wink
}

enum MascotAccessory: String, CaseIterable, Identifiable {
    case none, sunglasses, headphones, partyHat, crown

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: return "Sade"
        case .sunglasses: return "Güneş gözlüğü"
        case .headphones: return "Kulaklık"
        case .partyHat: return "Parti şapkası"
        case .crown: return "Taç"
        }
    }

    var price: Int {
        switch self {
        case .none: return 0
        case .sunglasses: return 250
        case .headphones: return 300
        case .partyHat: return 350
        case .crown: return 600
        }
    }
}

struct FlameShape: Shape {
    func path(in r: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height)
        }
        var path = Path()
        path.move(to: p(0.5, 1.0))
        path.addCurve(to: p(0.06, 0.64), control1: p(0.22, 1.0), control2: p(0.04, 0.86))
        path.addCurve(to: p(0.34, 0.2), control1: p(0.08, 0.44), control2: p(0.24, 0.34))
        path.addCurve(to: p(0.58, 0.0), control1: p(0.42, 0.1), control2: p(0.52, 0.06))
        path.addCurve(to: p(0.7, 0.3), control1: p(0.6, 0.12), control2: p(0.62, 0.22))
        path.addCurve(to: p(0.94, 0.62), control1: p(0.82, 0.38), control2: p(0.95, 0.48))
        path.addCurve(to: p(0.5, 1.0), control1: p(0.94, 0.86), control2: p(0.78, 1.0))
        path.closeSubpath()
        return path
    }
}

/// up = true: "∩" (kapalı mutlu göz, asık ağız); up = false: "∪" (gülümseme çizgisi)
struct ArcLine: Shape {
    var up: Bool
    func path(in r: CGRect) -> Path {
        var p = Path()
        if up {
            p.move(to: CGPoint(x: r.minX, y: r.maxY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY), control: CGPoint(x: r.midX, y: r.minY - r.height))
        } else {
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.midX, y: r.maxY + r.height))
        }
        return p
    }
}

/// Açık ağızlı gülümseme
struct SmileShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.midX, y: r.minY + 2 * r.height))
        p.closeSubpath()
        return p
    }
}

struct CrownShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.25))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.25, y: r.minY + r.height * 0.6))
        p.addLine(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - r.width * 0.25, y: r.minY + r.height * 0.6))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + r.height * 0.25))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

struct TriangleShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

struct MascotView: View {
    var mood: MascotMood = .happy
    var accessory: MascotAccessory = .none
    var size: CGFloat = 120
    var animated: Bool = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let ink = Color(hex: 0x3A1606)

    var body: some View {
        Group {
            if animated && !reduceMotion {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                    figure(t: context.date.timeIntervalSinceReferenceDate, moving: true)
                }
            } else {
                figure(t: 0, moving: false)
            }
        }
        .frame(width: size, height: size * 1.12)
        .accessibilityHidden(true)
    }

    private func figure(t: Double, moving: Bool) -> some View {
        let energy: Double = mood == .cheer ? 2.2 : 1
        let bob = moving ? CGFloat(sin(t * 2.4 * energy)) * size * 0.03 * CGFloat(energy) : 0
        let flicker = moving ? 1 + CGFloat(sin(t * 8)) * 0.018 : 1
        let blink = moving && mood != .happy && mood != .cheer && mood != .sleepy
            && t.truncatingRemainder(dividingBy: 3.8) < 0.13
        return ZStack {
            Ellipse()
                .fill(Color.black.opacity(0.16))
                .frame(width: size * 0.55, height: size * 0.08)
                .offset(y: size * 0.53)
            FlameShape()
                .fill(LinearGradient(colors: [Color(hex: 0xFFE36E), Color(hex: 0xFFA41C), Color(hex: 0xFF5B1F)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: size * 0.82, height: size)
                .scaleEffect(x: 1, y: flicker, anchor: .bottom)
                .shadow(color: Color(hex: 0xFF8A00, opacity: 0.45), radius: size * 0.1)
            FlameShape()
                .fill(Color.white.opacity(0.28))
                .frame(width: size * 0.28, height: size * 0.4)
                .offset(x: -size * 0.15, y: -size * 0.04)
            face(blink: blink)
                .offset(y: size * 0.14)
            if mood == .sleepy {
                Text("z")
                    .font(.system(size: size * 0.16, weight: .black, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.85))
                    .offset(x: size * 0.36, y: -size * 0.32)
            }
            accessoryLayer
        }
        .offset(y: bob)
    }

    private func face(blink: Bool) -> some View {
        let eyeW = size * 0.12
        let eyeH = size * 0.16
        return VStack(spacing: size * 0.035) {
            HStack(spacing: size * 0.13) {
                eye(left: true, blink: blink, w: eyeW, h: eyeH)
                eye(left: false, blink: blink, w: eyeW, h: eyeH)
            }
            mouth
                .frame(width: size * 0.22, height: size * 0.1)
        }
        .overlay {
            HStack(spacing: size * 0.36) {
                Ellipse().fill(Color(hex: 0xFF6F91, opacity: 0.55))
                    .frame(width: size * 0.1, height: size * 0.055)
                Ellipse().fill(Color(hex: 0xFF6F91, opacity: 0.55))
                    .frame(width: size * 0.1, height: size * 0.055)
            }
            .offset(y: size * 0.035)
        }
    }

    @ViewBuilder
    private func eye(left: Bool, blink: Bool, w: CGFloat, h: CGFloat) -> some View {
        let closedArc = mood == .happy || mood == .cheer || (mood == .wink && !left)
        if closedArc {
            ArcLine(up: true)
                .stroke(ink, style: StrokeStyle(lineWidth: size * 0.035, lineCap: .round))
                .frame(width: w * 1.1, height: h * 0.4)
                .frame(width: w * 1.1, height: h)
        } else if blink || mood == .sleepy {
            Capsule()
                .fill(ink)
                .frame(width: w * 1.05, height: size * 0.03)
                .frame(width: w * 1.1, height: h)
        } else {
            let scale: CGFloat = mood == .wow ? 1.2 : 1
            let look: CGSize = mood == .think
                ? CGSize(width: w * 0.18, height: -h * 0.2)
                : (mood == .sad ? CGSize(width: 0, height: h * 0.12) : .zero)
            ZStack {
                Ellipse().fill(Color.white)
                    .frame(width: w * scale, height: h * scale)
                Ellipse().fill(ink)
                    .frame(width: w * 0.62 * scale, height: h * 0.62 * scale)
                    .offset(look)
                Circle().fill(Color.white)
                    .frame(width: w * 0.22, height: w * 0.22)
                    .offset(x: look.width - w * 0.12, y: look.height - h * 0.16)
            }
            .overlay(alignment: .top) {
                if mood == .sad {
                    Capsule().fill(ink)
                        .frame(width: w * 1.15, height: size * 0.025)
                        .rotationEffect(.degrees(left ? -18 : 18))
                        .offset(y: -h * 0.28)
                }
            }
        }
    }

    @ViewBuilder
    private var mouth: some View {
        switch mood {
        case .happy, .cheer:
            SmileShape()
                .fill(ink)
                .overlay(alignment: .bottom) {
                    Ellipse().fill(Color(hex: 0xFF6F7F))
                        .frame(width: size * 0.11, height: size * 0.05)
                        .offset(y: size * 0.012)
                }
                .clipShape(SmileShape())
        case .wink:
            ArcLine(up: false)
                .stroke(ink, style: StrokeStyle(lineWidth: size * 0.03, lineCap: .round))
        case .sad:
            ArcLine(up: true)
                .stroke(ink, style: StrokeStyle(lineWidth: size * 0.03, lineCap: .round))
                .frame(width: size * 0.16, height: size * 0.04)
        case .wow:
            Ellipse().fill(ink)
                .frame(width: size * 0.08, height: size * 0.1)
        case .think:
            Capsule().fill(ink)
                .frame(width: size * 0.1, height: size * 0.025)
                .rotationEffect(.degrees(-10))
                .offset(x: size * 0.03)
        case .sleepy:
            Ellipse().fill(ink)
                .frame(width: size * 0.05, height: size * 0.04)
        }
    }

    @ViewBuilder
    private var accessoryLayer: some View {
        switch accessory {
        case .none:
            EmptyView()
        case .sunglasses:
            HStack(spacing: size * 0.03) {
                lens
                lens
            }
            .overlay(Rectangle().fill(Color(hex: 0x222222)).frame(width: size * 0.05, height: size * 0.02))
            .offset(y: size * 0.07)
        case .crown:
            CrownShape()
                .fill(LinearGradient(colors: [Color(hex: 0xFFE873), Color(hex: 0xF5B400)], startPoint: .top, endPoint: .bottom))
                .frame(width: size * 0.36, height: size * 0.2)
                .overlay(alignment: .bottom) {
                    HStack(spacing: size * 0.05) {
                        Circle().fill(Color(hex: 0xFF4B4B))
                        Circle().fill(Color(hex: 0x1CB0F6))
                        Circle().fill(Color(hex: 0x58CC02))
                    }
                    .frame(height: size * 0.04)
                    .padding(.bottom, size * 0.025)
                }
                .offset(x: size * 0.02, y: -size * 0.22)
        case .partyHat:
            ZStack(alignment: .top) {
                TriangleShape()
                    .fill(LinearGradient(colors: [Color(hex: 0xFF5FA2), Color(hex: 0x8B6CFF)], startPoint: .top, endPoint: .bottom))
                    .frame(width: size * 0.26, height: size * 0.32)
                Circle().fill(Color(hex: 0xFFE36E))
                    .frame(width: size * 0.09, height: size * 0.09)
                    .offset(y: -size * 0.04)
            }
            .rotationEffect(.degrees(14))
            .offset(x: size * 0.1, y: -size * 0.33)
        case .headphones:
            ZStack {
                ArcLine(up: true)
                    .stroke(Color(hex: 0x2B2B3A), style: StrokeStyle(lineWidth: size * 0.05, lineCap: .round))
                    .frame(width: size * 0.78, height: size * 0.4)
                    .offset(y: -size * 0.1)
                HStack(spacing: size * 0.6) {
                    RoundedRectangle(cornerRadius: size * 0.05).fill(Color(hex: 0x8B6CFF))
                        .frame(width: size * 0.12, height: size * 0.22)
                    RoundedRectangle(cornerRadius: size * 0.05).fill(Color(hex: 0x8B6CFF))
                        .frame(width: size * 0.12, height: size * 0.22)
                }
                .offset(y: size * 0.12)
            }
        }
    }

    private var lens: some View {
        RoundedRectangle(cornerRadius: size * 0.04)
            .fill(LinearGradient(colors: [Color(hex: 0x1C1C24), Color(hex: 0x4A4A60)], startPoint: .top, endPoint: .bottom))
            .frame(width: size * 0.2, height: size * 0.13)
    }
}
