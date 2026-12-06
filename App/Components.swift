import SwiftUI

// MARK: - Basmalı (3D) buton

struct ChunkyButtonStyle: ButtonStyle {
    var fill: Color
    var shadow: Color
    var foreground: Color
    var height: CGFloat = 54

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return configuration.label
            .font(.rounded(.headline, .heavy))
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(fill))
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(shadow)
                    .offset(y: pressed ? 0 : 5)
            )
            .offset(y: pressed ? 5 : 0)
            .animation(.easeOut(duration: 0.08), value: pressed)
    }
}

enum ChunkyKind { case accent, success, danger, neutral, info }

struct ChunkyButton: View {
    @Environment(\.theme) private var theme
    let title: String
    var icon: String? = nil
    var kind: ChunkyKind = .accent
    var enabled: Bool = true
    var height: CGFloat = 54
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title)
            }
            .padding(.horizontal, 12)
        }
        .buttonStyle(ChunkyButtonStyle(fill: colors.fill, shadow: colors.shadow, foreground: colors.text, height: height))
        .disabled(!enabled)
        .padding(.bottom, 5)
    }

    private var colors: (fill: Color, shadow: Color, text: Color) {
        guard enabled else { return (theme.locked, theme.lockedShadow, theme.textMuted) }
        switch kind {
        case .accent: return (theme.accent, theme.accentShadow, theme.onAccent)
        case .success: return (theme.success, theme.successShadow, .white)
        case .danger: return (theme.error, theme.errorShadow, .white)
        case .info: return (theme.info, Color(hex: 0x1899D6), .white)
        case .neutral: return (theme.surfaceHigh, theme.neutralShadow, theme.text)
        }
    }
}

// MARK: - Kart görünümü

struct CardBackground: ViewModifier {
    @Environment(\.theme) private var theme
    var padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(theme.surface))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(theme.stroke, lineWidth: 1))
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View { modifier(CardBackground(padding: padding)) }
}

// MARK: - İlerleme çubuğu ve halka

struct ProgressBar: View {
    var value: Double
    var color: Color
    var track: Color
    var height: CGFloat = 16

    var body: some View {
        GeometryReader { geo in
            let clamped = CGFloat(min(max(value, 0), 1))
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule().fill(color)
                    .frame(width: max(height, geo.size.width * clamped))
                    .overlay(alignment: .top) {
                        Capsule().fill(Color.white.opacity(0.3))
                            .frame(height: height * 0.25)
                            .padding(.horizontal, height * 0.45)
                            .padding(.top, height * 0.2)
                    }
                    .opacity(value <= 0 ? 0 : 1)
            }
        }
        .frame(height: height)
        .animation(.spring(response: 0.45, dampingFraction: 0.8), value: value)
    }
}

struct RingView: View {
    var progress: Double
    var color: Color
    var track: Color
    var lineWidth: CGFloat = 6

    var body: some View {
        ZStack {
            Circle().stroke(track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(progress, 0), 1)))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .animation(.easeOut(duration: 0.6), value: progress)
    }
}

// MARK: - Konuşma balonu

struct BubbleTail: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX, y: r.midY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

struct SpeechBubble: View {
    @Environment(\.theme) private var theme
    let text: String
    var font: Font = .rounded(.subheadline, .semibold)

    var body: some View {
        Text(text)
            .font(font)
            .foregroundStyle(theme.text)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.surfaceHigh))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.stroke, lineWidth: 1))
            .overlay(alignment: .leading) {
                BubbleTail().fill(theme.surfaceHigh)
                    .frame(width: 10, height: 14)
                    .offset(x: -9)
            }
    }
}

/// Maskot + konuşma balonu
struct MascotSays: View {
    @EnvironmentObject var model: AppModel
    let text: String
    var mood: MascotMood = .happy
    var size: CGFloat = 64

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            MascotView(mood: mood, accessory: model.accessory, size: size)
            SpeechBubble(text: text)
            Spacer(minLength: 0)
        }
    }
}

// MARK: - Kelime rozeti (emoji ya da baş harf)

struct WordBadge: View {
    @Environment(\.theme) private var theme
    let emoji: String
    let text: String
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous).fill(theme.surfaceHigh)
            if emoji.isEmpty {
                Text(String(text.prefix(1)).uppercased())
                    .font(.system(size: size * 0.45, weight: .heavy, design: .rounded))
                    .foregroundStyle(theme.accent)
            } else {
                Text(emoji).font(.system(size: size * 0.55))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct StrengthBars: View {
    @Environment(\.theme) private var theme
    let level: Int

    var body: some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(1...4, id: \.self) { i in
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(i <= level ? color : theme.locked)
                    .frame(width: 4, height: CGFloat(4 + i * 3))
            }
        }
        .accessibilityLabel("Kelime gücü \(level)/4")
    }

    private var color: Color {
        level >= 4 ? theme.success : (level >= 2 ? theme.gold : theme.flame)
    }
}

/// Üst çubuktaki küçük istatistik (🔥 12, 💎 340)
struct StatPill: View {
    @Environment(\.theme) private var theme
    let icon: String
    let value: String
    var color: Color
    var dimmed = false

    var body: some View {
        HStack(spacing: 4) {
            Text(icon)
                .font(.system(size: 18))
                .grayscale(dimmed ? 1 : 0)
                .opacity(dimmed ? 0.55 : 1)
            Text(value)
                .font(.rounded(.headline, .heavy))
                .foregroundStyle(dimmed ? theme.textMuted : color)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(theme.surface))
        .overlay(Capsule().stroke(theme.stroke, lineWidth: 1))
    }
}

// MARK: - Konfeti

struct ConfettiView: View {
    let colors: [Color]
    var count = 110
    @State private var start = Date()
    @State private var pieces: [Piece] = []
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    struct Piece {
        let x: CGFloat
        let vx: CGFloat
        let vy: CGFloat
        let spin: Double
        let size: CGFloat
        let color: Int
        let round: Bool
        let delay: Double
    }

    var body: some View {
        Group {
            if reduceMotion || colors.isEmpty {
                Color.clear
            } else {
                TimelineView(.animation) { timeline in
                    Canvas { context, size in
                        let elapsed = timeline.date.timeIntervalSince(start)
                        guard elapsed < 5 else { return }
                        for p in pieces {
                            let t = elapsed - p.delay
                            if t < 0 { continue }
                            let x = p.x * size.width + p.vx * CGFloat(t)
                            let y = -20 + p.vy * CGFloat(t) + 0.5 * 380 * CGFloat(t * t)
                            if y > size.height + 30 { continue }
                            var c = context
                            c.translateBy(x: x, y: y)
                            c.rotate(by: .degrees(p.spin * t))
                            let rect = CGRect(x: -p.size / 2, y: -p.size / 4, width: p.size, height: p.size / 2)
                            let path = p.round ? Path(ellipseIn: rect) : Path(rect)
                            c.fill(path, with: .color(colors[p.color % colors.count]))
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            start = Date()
            pieces = (0..<count).map { _ in
                Piece(x: .random(in: 0...1), vx: .random(in: -50...50), vy: .random(in: 30...160),
                      spin: .random(in: -540...540), size: .random(in: 8...14), color: .random(in: 0..<100),
                      round: Bool.random(), delay: .random(in: 0...0.6))
            }
        }
    }
}

// MARK: - Akış düzeni (cümle kurma kutucukları için)

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Sallanma efekti (yanlış cevap)

struct ShakeEffect: GeometryEffect {
    var travel: CGFloat = 8
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: travel * sin(animatableData * .pi * 4), y: 0))
    }
}

// MARK: - Bildirim (toast)

struct ToastView: View {
    @Environment(\.theme) private var theme
    let text: String

    var body: some View {
        Text(text)
            .font(.rounded(.subheadline, .bold))
            .foregroundStyle(theme.text)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Capsule().fill(theme.surfaceHigh))
            .overlay(Capsule().stroke(theme.accent.opacity(0.5), lineWidth: 1.5))
            .shadow(color: .black.opacity(0.3), radius: 12, y: 6)
            .padding(.horizontal, 20)
            .padding(.top, 6)
    }
}

/// Boş ekranlar için maskotlu mesaj
struct EmptyStateView: View {
    @Environment(\.theme) private var theme
    let mood: MascotMood
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            MascotView(mood: mood, size: 96)
            Text(title)
                .font(.rounded(.title3, .heavy))
                .foregroundStyle(theme.text)
            Text(message)
                .font(.rounded(.subheadline))
                .foregroundStyle(theme.textMuted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }
}

/// Yazının içinde hedef kelimeyi vurgular
func highlighted(_ sentence: String, word: String, color: Color) -> AttributedString {
    var text = AttributedString(sentence)
    if let range = text.range(of: word, options: [.caseInsensitive, .diacriticInsensitive]) {
        text[range].foregroundColor = color
        text[range].font = Font.rounded(.body, .heavy)
    }
    return text
}

func formatDuration(_ seconds: Int) -> String {
    String(format: "%d:%02d", seconds / 60, seconds % 60)
}
