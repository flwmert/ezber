import SwiftUI
import UIKit

extension Color {
    /// Üstüne koyu yazı mı açık yazı mı yakışır?
    var isLight: Bool {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a) else { return false }
        return (0.299 * r + 0.587 * g + 0.114 * b) > 0.66
    }

    var readableText: Color { isLight ? Color.black.opacity(0.78) : .white }
}

// MARK: - Öğrenme yolu

struct PathView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @State private var selected: String? = nil
    @State private var showCourses = false
    @State private var showShop = false
    @State private var guideUnit: CourseUnit? = nil
    @State private var skipUnit: CourseUnit? = nil

    private var course: Course { model.course }

    private enum RowKind {
        case level(CEFR)
        case unit(CourseUnit)
        case lesson(CourseLesson, CourseUnit, Int)
        case end
    }

    private struct PathRow: Identifiable {
        let id: String
        let kind: RowKind
    }

    private var rows: [PathRow] {
        var result: [PathRow] = []
        var lastLevel: CEFR? = nil
        for unit in course.units {
            if let level = unit.level, level != lastLevel {
                result.append(PathRow(id: "level-\(level.rawValue)", kind: .level(level)))
                lastLevel = level
            }
            result.append(PathRow(id: "unit-\(unit.id)", kind: .unit(unit)))
            for (i, lesson) in unit.lessons.enumerated() {
                result.append(PathRow(id: lesson.id, kind: .lesson(lesson, unit, i)))
            }
        }
        result.append(PathRow(id: "end", kind: .end))
        return result
    }

    var body: some View {
        NavigationStack {
            let currentID = model.data.currentLesson(in: course)?.id
            let currentUnitIndex = currentID.flatMap { id in course.lessons.first { $0.id == id } }
                .flatMap { course.unit($0.unitID)?.index } ?? course.units.count
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(rows) { row in
                            rowView(row, currentID: currentID, currentUnitIndex: currentUnitIndex)
                                .id(row.id)
                        }
                    }
                    .padding(.bottom, 110)
                }
                .scrollIndicators(.hidden)
                .background(theme.background.ignoresSafeArea())
                .safeAreaInset(edge: .top, spacing: 0) {
                    PathTopBar(course: course,
                               onCourse: { showCourses = true },
                               onStreak: { model.showStreak = true },
                               onShop: { showShop = true })
                }
                .overlay(alignment: .bottomTrailing) { reviewButton }
                .onAppear { scrollToCurrent(proxy, animated: false) }
                .onChange(of: course.id) { _, _ in
                    selected = nil
                    scrollToCurrent(proxy, animated: false)
                }
                .onChange(of: currentID) { _, _ in
                    selected = nil
                    scrollToCurrent(proxy, animated: true)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showShop) { ShopView() }
            .sheet(isPresented: $showCourses) { CoursePickerSheet().ezberEnvironment(model) }
            .sheet(item: $guideUnit) { unit in UnitGuideSheet(unit: unit).ezberEnvironment(model) }
            .alert("Buraya atlamak ister misin?",
                   isPresented: Binding(get: { skipUnit != nil }, set: { if !$0 { skipUnit = nil } }),
                   presenting: skipUnit) { unit in
                Button("Teste başla") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        model.startSkip(to: unit, course: course)
                    }
                }
                Button("Vazgeç", role: .cancel) {}
            } message: { unit in
                Text(verbatim: "10 soruluk bir test. %80 başarıyla “\(unit.title)” ünitesine kadar her şey açılır.")
            }
        }
    }

    @ViewBuilder
    private func rowView(_ row: PathRow, currentID: String?, currentUnitIndex: Int) -> some View {
        switch row.kind {
        case .level(let level):
            LevelHeaderRow(level: level)
        case .unit(let unit):
            UnitHeaderRow(unit: unit,
                          color: theme.unitColor(unit.index),
                          done: model.data.doneLessons(in: unit),
                          locked: unit.index > currentUnitIndex,
                          onGuide: { guideUnit = unit },
                          onSkip: { skipUnit = unit })
        case .lesson(let lesson, let unit, let position):
            LessonNodeRow(lesson: lesson,
                          unit: unit,
                          position: position,
                          state: nodeState(lesson, currentID: currentID),
                          color: theme.unitColor(unit.index),
                          isSelected: selected == lesson.id,
                          onTap: { toggle(lesson.id) },
                          onStart: {
                              selected = nil
                              model.startLesson(lesson, course: course)
                          })
        case .end:
            CourseEndRow(finished: currentID == nil, course: course)
        }
    }

    private func nodeState(_ lesson: CourseLesson, currentID: String?) -> NodeState {
        if let stars = model.data.completedLessons[lesson.id] { return stars > 0 ? .done(stars) : .skipped }
        if lesson.id == currentID { return .current }
        return .locked
    }

    private func toggle(_ id: String) {
        Haptics.tap()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            selected = selected == id ? nil : id
        }
    }

    @ViewBuilder
    private var reviewButton: some View {
        let due = model.data.dueCount
        if due > 0 {
            Button { model.startReview() } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 24, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 62, height: 62)
                        .background(Circle().fill(theme.info))
                        .background(Circle().fill(theme.info).brightness(-0.2).offset(y: 4))
                    Text(due > 99 ? "99+" : "\(due)")
                        .font(.rounded(.caption, .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(theme.error))
                        .offset(x: 8, y: -6)
                }
            }
            .buttonStyle(.plain)
            .padding(.trailing, 18)
            .padding(.bottom, 18)
            .transition(.scale.combined(with: .opacity))
            .accessibilityLabel("\(due) kelimeyi tekrar et")
        }
    }

    private func scrollToCurrent(_ proxy: ScrollViewProxy, animated: Bool) {
        let target = model.data.currentLesson(in: course)?.id ?? "end"
        DispatchQueue.main.asyncAfter(deadline: .now() + (animated ? 0.45 : 0.05)) {
            if animated {
                withAnimation(.easeInOut(duration: 0.6)) { proxy.scrollTo(target, anchor: .center) }
            } else {
                proxy.scrollTo(target, anchor: .center)
            }
        }
    }
}

// MARK: - Üst çubuk

struct PathTopBar: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let course: Course
    let onCourse: () -> Void
    let onStreak: () -> Void
    let onShop: () -> Void

    private var courseLabel: String {
        guard course.id == "main" else { return course.title }
        let level = model.data.currentLesson(in: course).flatMap { course.unit($0.unitID)?.level }
            ?? model.data.currentLevel
        return level.map { "İngilizce \($0.rawValue)" } ?? course.title
    }

    var body: some View {
        let data = model.data
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Button(action: onCourse) {
                    HStack(spacing: 6) {
                        Text(course.emoji).font(.system(size: 20))
                        Text(courseLabel)
                            .font(.rounded(.subheadline, .heavy))
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .heavy))
                    }
                    .foregroundStyle(theme.text)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(theme.surface))
                    .overlay(Capsule().stroke(theme.stroke, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Kurs seç")
                Spacer(minLength: 4)
                if data.isDoubleXP {
                    StatPill(icon: "⚡", value: "2x", color: theme.gold)
                }
                Button(action: onStreak) {
                    StatPill(icon: "🔥", value: "\(data.streak)", color: theme.flame, dimmed: !data.todayMet)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(data.streak) günlük seri")
                Button(action: onShop) {
                    StatPill(icon: "💎", value: "\(data.gems)", color: theme.gem)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(data.gems) elmas, mağaza")
            }
            HStack(spacing: 8) {
                Text(data.goalMet ? "✅" : "🎯").font(.system(size: 15))
                ProgressBar(value: data.goalProgress,
                            color: data.goalMet ? theme.success : theme.gold,
                            track: theme.locked, height: 10)
                Text("\(min(data.todayXP, data.dailyXPGoal))/\(data.dailyXPGoal) XP")
                    .font(.rounded(.caption, .heavy))
                    .foregroundStyle(data.goalMet ? theme.success : theme.textMuted)
                    .monospacedDigit()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Günlük hedef: \(data.todayXP) / \(data.dailyXPGoal) XP")
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 10)
        .background(theme.bgTop.opacity(0.97).ignoresSafeArea(edges: .top))
        .overlay(alignment: .bottom) {
            Rectangle().fill(theme.stroke).frame(height: 1)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: data.gems)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: data.streak)
    }
}

// MARK: - Satırlar

struct LevelHeaderRow: View {
    @Environment(\.theme) private var theme
    let level: CEFR

    var body: some View {
        VStack(spacing: 4) {
            Text(level.emoji).font(.system(size: 40))
            Text("\(level.rawValue) · \(level.title)")
                .font(.rounded(.title2, .heavy))
                .foregroundStyle(theme.text)
            Text(level.summary)
                .font(.rounded(.subheadline, .medium))
                .foregroundStyle(theme.textMuted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 30)
        .padding(.bottom, 4)
        .padding(.horizontal, 24)
    }
}

struct UnitHeaderRow: View {
    let unit: CourseUnit
    let color: Color
    let done: Int
    let locked: Bool
    let onGuide: () -> Void
    let onSkip: () -> Void

    var body: some View {
        let ink = color.readableText
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("\(unit.level.map { "\($0.rawValue) · " } ?? "")ÜNİTE \(unit.number)")
                    .font(.rounded(.caption, .heavy))
                    .opacity(0.8)
                Text("\(unit.emoji)  \(unit.title)")
                    .font(.rounded(.title3, .heavy))
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                HStack(spacing: 8) {
                    ProgressBar(value: Double(done) / Double(max(unit.lessons.count, 1)),
                                color: ink.opacity(0.9), track: ink.opacity(0.22), height: 8)
                        .frame(maxWidth: 140)
                    Text("\(done)/\(unit.lessons.count)")
                        .font(.rounded(.caption, .heavy))
                        .opacity(0.85)
                }
            }
            Spacer(minLength: 0)
            VStack(spacing: 8) {
                Button(action: onGuide) {
                    Image(systemName: "book.fill")
                        .font(.system(size: 17, weight: .bold))
                        .frame(width: 44, height: 40)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(ink.opacity(0.18)))
                }
                .accessibilityLabel("Ünitenin kelimeleri")
                if locked {
                    Button(action: onSkip) {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 15, weight: .bold))
                            .frame(width: 44, height: 34)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(ink.opacity(0.18)))
                    }
                    .accessibilityLabel("Buraya atla")
                }
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(ink)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(color))
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(color).brightness(-0.2).offset(y: 5))
        .saturation(locked ? 0.4 : 1)
        .padding(.horizontal, 16)
        .padding(.top, 22)
        .padding(.bottom, 18)
    }
}

enum NodeState: Equatable {
    case done(Int), skipped, current, locked

    var isOpen: Bool { self != .locked }
}

struct NodeButtonStyle: ButtonStyle {
    let fill: Color
    let size: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return configuration.label
            .frame(width: size, height: size)
            .background(Circle().fill(fill))
            .background(Circle().fill(fill).brightness(-0.22).offset(y: pressed ? 0 : 7))
            .offset(y: pressed ? 7 : 0)
            .animation(.easeOut(duration: 0.08), value: pressed)
    }
}

struct LessonNodeRow: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let lesson: CourseLesson
    let unit: CourseUnit
    let position: Int
    let state: NodeState
    let color: Color
    let isSelected: Bool
    let onTap: () -> Void
    let onStart: () -> Void
    @State private var bounce = false

    private static let pattern: [CGFloat] = [0, 0.55, 0.85, 0.55, 0, -0.55, -0.85, -0.55]

    private var xOffset: CGFloat {
        let v = Self.pattern[position % Self.pattern.count] * 72
        return unit.index % 2 == 0 ? v : -v
    }

    private var fill: Color {
        switch state {
        case .locked: return theme.locked
        case .skipped: return color.opacity(0.75)
        default: return color
        }
    }

    private var icon: String {
        if lesson.isTest { return "trophy.fill" }
        switch state {
        case .done, .skipped: return "checkmark"
        case .current: return "star.fill"
        case .locked: return "lock.fill"
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                if state == .current {
                    mascot
                }
                VStack(spacing: 6) {
                    if state == .current { startBubble }
                    node
                    starsRow
                }
                .offset(x: xOffset)
            }
            .frame(maxWidth: .infinity)
            if isSelected {
                LessonPopover(lesson: lesson, unit: unit, state: state, color: color,
                              pointerX: xOffset, onStart: onStart)
                    .transition(.scale(scale: 0.9, anchor: .top).combined(with: .opacity))
            }
        }
        .padding(.vertical, 7)
    }

    private var node: some View {
        Button(action: onTap) {
            Image(systemName: icon)
                .font(.system(size: lesson.isTest ? 28 : 26, weight: .heavy))
                .foregroundStyle(state == .locked ? theme.textMuted.opacity(0.7) : color.readableText)
        }
        .buttonStyle(NodeButtonStyle(fill: fill, size: lesson.isTest ? 80 : 72))
        .overlay {
            if state == .current {
                Circle()
                    .stroke(color.opacity(0.35), lineWidth: 7)
                    .frame(width: 94, height: 94)
                    .offset(y: 3)
                    .allowsHitTesting(false)
            }
        }
        .accessibilityLabel(accessibility)
    }

    @ViewBuilder
    private var starsRow: some View {
        if case .done(let stars) = state, !lesson.isTest {
            HStack(spacing: 2) {
                ForEach(1...3, id: \.self) { i in
                    Image(systemName: "star.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(i <= stars ? theme.gold : theme.locked)
                }
            }
        } else if case .done = state, lesson.isTest {
            Text("👑").font(.system(size: 13))
        }
    }

    private var startBubble: some View {
        Text(model.data.lessonsCompleted == 0 ? "BAŞLA" : (lesson.isTest ? "TEST" : "BAŞLA"))
            .font(.rounded(.subheadline, .heavy))
            .foregroundStyle(color.isLight ? Color.black.opacity(0.78) : color)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.surface))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.locked, lineWidth: 2))
            .overlay(alignment: .bottom) {
                TriangleDown()
                    .fill(theme.surface)
                    .frame(width: 14, height: 8)
                    .offset(y: 7)
            }
            .offset(y: bounce ? -4 : 2)
            .padding(.bottom, 4)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { bounce = true }
            }
            .onTapGesture(perform: onTap)
    }

    private var mascot: some View {
        let side: CGFloat = xOffset > 0 ? -1 : 1
        return MascotView(mood: .happy, accessory: model.accessory, size: 66)
            .offset(x: side * 112 + xOffset * 0.2, y: 8)
            .allowsHitTesting(false)
    }

    private var accessibility: String {
        let name = lesson.isTest ? "Ünite testi" : "Ders \(lesson.number)"
        switch state {
        case .done(let s): return "\(name), tamamlandı, \(s) yıldız"
        case .skipped: return "\(name), atlandı"
        case .current: return "\(name), sıradaki ders"
        case .locked: return "\(name), kilitli"
        }
    }
}

struct TriangleDown: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

struct LessonPopover: View {
    @Environment(\.theme) private var theme
    let lesson: CourseLesson
    let unit: CourseUnit
    let state: NodeState
    let color: Color
    let pointerX: CGFloat
    let onStart: () -> Void

    var body: some View {
        let open = state.isOpen
        let bg = open ? color : theme.surfaceHigh
        let ink = open ? color.readableText : theme.textMuted
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.rounded(.headline, .heavy))
            Text(subtitle)
                .font(.rounded(.subheadline, .semibold))
                .opacity(0.85)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: onStart) {
                Text(buttonTitle)
            }
            .buttonStyle(ChunkyButtonStyle(fill: open ? ink : theme.locked,
                                           shadow: open ? ink.opacity(0.5) : theme.lockedShadow,
                                           foreground: open ? bg : theme.textMuted,
                                           height: 48))
            .disabled(!open)
            .padding(.bottom, 5)
        }
        .foregroundStyle(ink)
        .padding(16)
        .frame(maxWidth: 330, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(bg))
        .overlay(alignment: .top) {
            TriangleDown()
                .fill(bg)
                .frame(width: 20, height: 11)
                .rotationEffect(.degrees(180))
                .offset(x: pointerX, y: -10)
        }
        .padding(.horizontal, 24)
        .padding(.top, 4)
    }

    private var title: String {
        if lesson.isTest { return "\(unit.emoji) Ünite testi" }
        return "Ders \(lesson.number) / \(max(unit.lessons.count - 1, 1))"
    }

    private var subtitle: String {
        if !state.isOpen { return "Önceki dersleri bitirince açılır. Hepsini biliyorsan ünite başlığındaki ⏩ ile atlayabilirsin." }
        if lesson.isTest { return "Ünitedeki \(lesson.words.count) kelimenin hepsinden karışık sorular." }
        let names = lesson.words.prefix(4).map(\.en).joined(separator: ", ")
        return lesson.words.count > 4 ? "\(names)…" : names
    }

    private var buttonTitle: String {
        let xp = lesson.isTest ? 25 : 15
        switch state {
        case .current: return "BAŞLA  +\(xp) XP"
        case .done, .skipped: return "TEKRAR ET  +\(xp) XP"
        case .locked: return "KİLİTLİ"
        }
    }
}

struct CourseEndRow: View {
    @Environment(\.theme) private var theme
    let finished: Bool
    let course: Course

    var body: some View {
        VStack(spacing: 10) {
            Text("🏆")
                .font(.system(size: 64))
                .grayscale(finished ? 0 : 1)
                .opacity(finished ? 1 : 0.5)
            Text(finished ? "\(course.title) kursunu bitirdin!" : "Kursun sonu")
                .font(.rounded(.title3, .heavy))
                .foregroundStyle(theme.text)
            Text(finished ? "Muhteşemsin! Tekrarlarla bu kelimeleri kalıcı yap." : "\(course.wordCount) kelimenin hepsi seni bekliyor.")
                .font(.rounded(.subheadline))
                .foregroundStyle(theme.textMuted)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 40)
        .padding(.horizontal, 30)
    }
}

// MARK: - Kurs seçici

struct CoursePickerSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(Catalog.courses) { c in
                        courseRow(c)
                    }
                }
                .padding(16)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("Kurslar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }

    private func courseRow(_ c: Course) -> some View {
        let selected = model.data.selectedCourse == c.id
        let progress = model.data.progress(of: c)
        let suggested = Catalog.suggestedCourse(for: model.data.motivation) == c.id
        return Button {
            model.selectCourse(c.id)
            dismiss()
        } label: {
            HStack(spacing: 14) {
                Text(c.emoji)
                    .font(.system(size: 32))
                    .frame(width: 58, height: 58)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.surfaceHigh))
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text(c.title).font(.rounded(.headline, .heavy)).foregroundStyle(theme.text)
                        if suggested {
                            Text("SANA ÖZEL")
                                .font(.rounded(.caption2, .heavy))
                                .foregroundStyle(theme.onAccent)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(theme.accent))
                        }
                    }
                    Text(c.subtitle)
                        .font(.rounded(.subheadline))
                        .foregroundStyle(theme.textMuted)
                        .lineLimit(2)
                    ProgressBar(value: progress, color: theme.success, track: theme.locked, height: 8)
                    Text(verbatim: "\(c.units.count) ünite · \(c.wordCount) kelime · %\(Int((progress * 100).rounded()))")
                        .font(.rounded(.caption, .semibold))
                        .foregroundStyle(theme.textMuted)
                }
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(theme.success)
                }
            }
            .card(padding: 14)
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(selected ? theme.success : Color.clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Ünite kelimeleri (rehber)

struct UnitGuideSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    let unit: CourseUnit

    var body: some View {
        let known = model.data.knownKeys()
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Bu ünitede \(unit.words.count) kelime var. Dokunarak dinleyebilirsin.")
                        .font(.rounded(.subheadline))
                        .foregroundStyle(theme.textMuted)
                        .padding(.bottom, 4)
                    ForEach(unit.words) { w in
                        Button {
                            model.speak(w.en, voice: model.data.accent)
                        } label: {
                            HStack(alignment: .top, spacing: 12) {
                                WordBadge(emoji: w.emoji, text: w.en, size: 44)
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(w.en).font(.rounded(.headline, .heavy)).foregroundStyle(theme.text)
                                        if known.contains(w.key) {
                                            Image(systemName: "checkmark.seal.fill")
                                                .font(.caption)
                                                .foregroundStyle(theme.success)
                                        }
                                    }
                                    Text(w.tr).font(.rounded(.subheadline, .semibold)).foregroundStyle(theme.accent)
                                    if !w.exEN.isEmpty {
                                        Text(w.exEN).font(.rounded(.footnote)).foregroundStyle(theme.textMuted)
                                    }
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "speaker.wave.2.fill")
                                    .foregroundStyle(theme.info)
                                    .padding(.top, 4)
                            }
                            .card(padding: 12)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("\(unit.emoji) \(unit.title)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
    }
}
