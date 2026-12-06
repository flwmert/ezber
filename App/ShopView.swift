import SwiftUI

// MARK: - Mağaza

struct ShopView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme

    var body: some View {
        let data = model.data
        ScrollView {
            VStack(spacing: 18) {
                header(data)
                section("Güçlendiriciler") {
                    VStack(spacing: 10) {
                        ShopRow(emoji: "🧊", title: "Seri dondurucu",
                                detail: "Ders yapamadığın bir günde serin bozulmaz. (\(data.streakFreezes)/\(AppModel.maxFreezes) takılı)",
                                price: data.streakFreezes >= AppModel.maxFreezes ? nil : AppModel.freezePrice,
                                badge: data.streakFreezes >= AppModel.maxFreezes ? "DOLU" : nil) {
                            model.buyFreeze()
                        }
                        ShopRow(emoji: "⚡", title: "2 kat XP · 15 dakika",
                                detail: data.isDoubleXP ? "Aktif! Süre uzatmak için tekrar alabilirsin." : "15 dakika boyunca derslerden iki kat XP.",
                                price: AppModel.doubleXPPrice, badge: data.isDoubleXP ? "AKTİF" : nil) {
                            model.buyDoubleXP()
                        }
                        if data.repairableDay() != nil {
                            ShopRow(emoji: "❤️‍🩹", title: "Seri onarımı",
                                    detail: "Dün kaçırdığın günü kurtar, \(data.brokenStreakLength) günlük serin geri gelsin.",
                                    price: AppModel.repairPrice, badge: nil) {
                                model.repairStreakWithGems()
                            }
                        }
                    }
                }
                section("Temalar") {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(AppTheme.all) { t in
                            ThemeCard(item: t,
                                      owned: data.ownedThemes.contains(t.id),
                                      selected: data.themeID == t.id) {
                                model.chooseTheme(t)
                            }
                        }
                    }
                }
                section("Kıvı'nın dolabı") {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(MascotAccessory.allCases) { a in
                            AccessoryCard(item: a,
                                          owned: data.ownedAccessories.contains(a.rawValue),
                                          selected: data.accessory == a.rawValue) {
                                model.chooseAccessory(a)
                            }
                        }
                    }
                }
                earnInfo
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(theme.background.ignoresSafeArea())
        .navigationTitle("Mağaza")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func header(_ data: AppData) -> some View {
        HStack(spacing: 14) {
            MascotView(mood: .wink, accessory: model.accessory, size: 74)
            VStack(alignment: .leading, spacing: 4) {
                Text("Elmasların")
                    .font(.rounded(.subheadline, .bold))
                    .foregroundStyle(theme.textMuted)
                Text("💎 \(data.gems)")
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundStyle(theme.gem)
                    .contentTransition(.numericText(value: Double(data.gems)))
            }
            Spacer(minLength: 0)
        }
        .card(padding: 16)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: data.gems)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: title)
            content()
        }
    }

    private var earnInfo: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("💎 Nasıl kazanılır?")
                .font(.rounded(.headline, .heavy))
                .foregroundStyle(theme.text)
            ForEach([
                ("Her ders", "+5"), ("Hatasız ders", "+5"), ("Günlük hedef", "+10"),
                ("Her günlük görev", "+\(Quests.gemReward)"), ("Tüm görevler", "+\(Quests.chestReward)"),
                ("Yeni rozet", "+15"), ("Seviye atlama", "+20"), ("Seri ödülleri", "+20…100"),
            ], id: \.0) { row in
                HStack {
                    Text(row.0).font(.rounded(.subheadline, .semibold)).foregroundStyle(theme.textMuted)
                    Spacer()
                    Text(row.1).font(.rounded(.subheadline, .heavy)).foregroundStyle(theme.gem)
                }
            }
        }
        .card(padding: 16)
    }
}

struct ShopRow: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let emoji: String
    let title: String
    let detail: String
    let price: Int?
    let badge: String?
    let action: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(emoji)
                .font(.system(size: 30))
                .frame(width: 54, height: 54)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.surfaceHigh))
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.rounded(.headline, .heavy))
                        .foregroundStyle(theme.text)
                    if let badge {
                        Text(badge)
                            .font(.rounded(.caption2, .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(theme.success))
                    }
                }
                Text(detail)
                    .font(.rounded(.caption, .semibold))
                    .foregroundStyle(theme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if let price {
                Button(action: action) {
                    Text("💎 \(price)")
                        .font(.rounded(.subheadline, .heavy))
                        .foregroundStyle(model.data.gems >= price ? theme.gem : theme.textMuted)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(theme.gem.opacity(model.data.gems >= price ? 0.16 : 0.06)))
                }
                .buttonStyle(.plain)
            }
        }
        .card(padding: 12)
    }
}

struct ThemeCard: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let item: AppTheme
    let owned: Bool
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                ZStack(alignment: .bottomLeading) {
                    item.background
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            ForEach(0..<4, id: \.self) { i in
                                Circle().fill(item.unitColor(i)).frame(width: 14, height: 14)
                            }
                        }
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(item.accent)
                            .frame(width: 70, height: 16)
                            .overlay(Text("BAŞLA").font(.system(size: 8, weight: .heavy, design: .rounded)).foregroundStyle(item.onAccent))
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(item.surface)
                            .frame(height: 18)
                    }
                    .padding(10)
                }
                .frame(height: 96)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                HStack {
                    Text("\(item.emoji) \(item.name)")
                        .font(.rounded(.subheadline, .heavy))
                        .foregroundStyle(theme.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                }
                Text(status)
                    .font(.rounded(.caption, .heavy))
                    .foregroundStyle(selected ? theme.success : (owned ? theme.textMuted : theme.gem))
            }
            .card(padding: 10)
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(selected ? theme.success : Color.clear, lineWidth: 2.5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(item.name) teması, \(status)")
    }

    private var status: String {
        if selected { return "✓ Kullanılıyor" }
        if owned { return "Sende · Dokun, kullan" }
        return "💎 \(item.price)"
    }
}

struct AccessoryCard: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let item: MascotAccessory
    let owned: Bool
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                MascotView(mood: selected ? .cheer : .happy, accessory: item, size: 70, animated: false)
                    .frame(height: 86)
                Text(item.title)
                    .font(.rounded(.subheadline, .heavy))
                    .foregroundStyle(theme.text)
                Text(selected ? "✓ Takılı" : (owned ? "Sende · Tak" : "💎 \(item.price)"))
                    .font(.rounded(.caption, .heavy))
                    .foregroundStyle(selected ? theme.success : (owned ? theme.textMuted : theme.gem))
            }
            .frame(maxWidth: .infinity)
            .card(padding: 12)
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(selected ? theme.success : Color.clear, lineWidth: 2.5))
        }
        .buttonStyle(.plain)
    }
}
