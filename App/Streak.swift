import SwiftUI
import UIKit

/// Çalış ekranının üstündeki Duolingo tarzı seri kutusu
struct StreakHeader: View {
    let data: AppData

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "EEE"
        return f
    }()

    var body: some View {
        let met = data.todayMet
        let goal = max(data.dailyGoal, 1)
        let done = min(data.todayCount, goal)
        return VStack(spacing: 12) {
            HStack(spacing: 14) {
                HStack(spacing: 4) {
                    Text("🔥")
                        .font(.title2)
                        .grayscale(met ? 0 : 1)
                        .opacity(met ? 1 : 0.6)
                    Text("\(data.streak)")
                        .font(.title2.bold())
                        .foregroundStyle(met ? Color.orange : Color.white.opacity(0.6))
                }
                if data.streakFreezes > 0 {
                    HStack(spacing: 2) {
                        Text("🧊")
                        Text("\(data.streakFreezes)")
                            .font(.headline)
                            .foregroundStyle(Color.cyan)
                    }
                }
                Spacer()
                Text(met ? "Bugünkü hedef tamam ✓" : "\(done)/\(goal) kart")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(met ? Color.green : Color.white.opacity(0.8))
            }
            ProgressView(value: Double(done), total: Double(goal))
                .tint(met ? Color.green : Theme.accent)
            weekStrip
        }
        .padding(14)
        .background(Theme.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var weekStrip: some View {
        let days = data.weekStatus()
        return HStack(spacing: 0) {
            ForEach(days.indices, id: \.self) { i in
                let d = days[i]
                let isToday = i == days.count - 1
                VStack(spacing: 4) {
                    Text(Self.dayFormatter.string(from: d.date))
                        .font(.caption2)
                        .foregroundStyle(isToday ? Theme.accent : Color.white.opacity(0.5))
                    ZStack {
                        Circle()
                            .fill(d.met ? Color.orange : (d.frozen ? Color.cyan.opacity(0.6) : Color.white.opacity(0.08)))
                            .frame(width: 30, height: 30)
                        if isToday && !d.met {
                            Circle()
                                .stroke(Theme.accent, lineWidth: 2)
                                .frame(width: 30, height: 30)
                        }
                        Text(d.met ? "🔥" : (d.frozen ? "🧊" : ""))
                            .font(.caption)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

/// Günlük hedef tamamlanınca çıkan kutlama
struct CelebrationView: View {
    let streak: Int
    let freezeEarned: Bool
    let onClose: () -> Void
    @State private var pop = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.8).ignoresSafeArea()
            VStack(spacing: 16) {
                Text("🔥")
                    .font(.system(size: 120))
                    .scaleEffect(pop ? 1 : 0.2)
                    .rotationEffect(.degrees(pop ? 0 : -40))
                Text("\(streak) günlük seri!")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Color.orange)
                Text("Bugünkü hedefini tamamladın. Yarın da gel, serin büyüsün!")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.85))
                if freezeEarned {
                    HStack(spacing: 10) {
                        Text("🧊").font(.title)
                        Text("Seri dondurucu kazandın! Bir gün kaçırırsan serin bozulmaz.")
                            .font(.subheadline)
                            .foregroundStyle(.white)
                    }
                    .padding()
                    .background(Color.cyan.opacity(0.2), in: RoundedRectangle(cornerRadius: 14))
                }
                BigButton(title: "Devam", filled: true, action: onClose)
                    .padding(.top, 8)
            }
            .padding(28)
        }
        .onAppear {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(response: 0.55, dampingFraction: 0.5)) { pop = true }
        }
    }
}
