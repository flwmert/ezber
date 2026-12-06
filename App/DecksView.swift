import SwiftUI
import Translation

// MARK: - Kelimeler sekmesi

struct WordsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @State private var query = ""
    @State private var showNewDeck = false
    @State private var openedCard: Card? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if query.trimmed.isEmpty {
                        summary
                        courseDecks
                        customDecks
                    } else {
                        searchResults
                    }
                }
                .padding(16)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.immediately)
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("Kelimeler")
            .searchable(text: $query, prompt: "Kelime ara")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showNewDeck = true } label: {
                        Image(systemName: "plus.circle.fill").font(.title3)
                    }
                    .accessibilityLabel("Yeni deste")
                }
            }
            .navigationDestination(for: UUID.self) { id in DeckDetailView(deckID: id) }
            .sheet(isPresented: $showNewDeck) { NewDeckSheet().ezberEnvironment(model) }
            .sheet(item: $openedCard) { card in CardDetailSheet(cardID: card.id).ezberEnvironment(model) }
        }
    }

    private var summary: some View {
        let data = model.data
        return HStack(spacing: 10) {
            MiniStat(emoji: "🧠", value: "\(data.learnedCount)", label: "Öğrenilen")
            MiniStat(emoji: "🎓", value: "\(data.masteredCount)", label: "Usta")
            MiniStat(emoji: "🔁", value: "\(data.dueCount)", label: "Tekrar bekleyen")
        }
    }

    private var courseDecks: some View {
        let decks = model.data.decks.filter { !$0.isCustom }
            .sorted { sortKey($0) < sortKey($1) }
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Derslerden öğrendiklerin")
            if decks.isEmpty {
                EmptyStateView(mood: .think, title: "Henüz kelime yok",
                               message: "Ders yaptıkça öğrendiğin kelimeler seviyelerine göre burada toplanır.")
                    .card()
            } else {
                ForEach(decks) { deck in
                    NavigationLink(value: deck.id) { DeckRow(deck: deck) }
                        .buttonStyle(.plain)
                }
            }
        }
    }

    private func sortKey(_ deck: Deck) -> String {
        if let level = deck.level { return level }
        return "Z" + (deck.topic ?? "")
    }

    private var customDecks: some View {
        let decks = model.data.customDecks
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(text: "Kendi destelerin")
            ForEach(decks) { deck in
                NavigationLink(value: deck.id) { DeckRow(deck: deck) }
                    .buttonStyle(.plain)
            }
            Button { showNewDeck = true } label: {
                HStack(spacing: 12) {
                    Image(systemName: "plus")
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(theme.accent)
                        .frame(width: 48, height: 48)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.accent.opacity(0.15)))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Yeni deste oluştur")
                            .font(.rounded(.headline, .heavy))
                            .foregroundStyle(theme.text)
                        Text("Diziden, okuldan, işten kelimelerini ekle. 9 dil destekleniyor.")
                            .font(.rounded(.caption, .semibold))
                            .foregroundStyle(theme.textMuted)
                    }
                    Spacer(minLength: 0)
                }
                .card(padding: 12)
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(theme.accent.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])))
            }
            .buttonStyle(.plain)
        }
    }

    private var searchResults: some View {
        let q = TextMatch.normalize(query)
        let results = model.data.cards.filter {
            TextMatch.normalize($0.front).contains(q) || TextMatch.normalize($0.back).contains(q)
        }.prefix(80)
        return VStack(alignment: .leading, spacing: 8) {
            if results.isEmpty {
                EmptyStateView(mood: .think, title: "Bulunamadı", message: "“\(query)” ile eşleşen bir kelimen yok.")
            } else {
                ForEach(Array(results)) { card in
                    Button { openedCard = card } label: { CardRow(card: card) }
                        .buttonStyle(.plain)
                }
            }
        }
    }
}

struct SectionTitle: View {
    @Environment(\.theme) private var theme
    let text: String

    var body: some View {
        Text(text)
            .font(.rounded(.title3, .heavy))
            .foregroundStyle(theme.text)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 4)
    }
}

struct DeckRow: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let deck: Deck

    var body: some View {
        let cards = model.data.cards.filter { $0.deckID == deck.id }
        let seen = cards.filter { !$0.isNew }
        let mastered = cards.filter { $0.strength >= 4 }.count
        let now = Date()
        let due = seen.filter { !$0.suspended && $0.due <= now }.count
        let language = deck.isCustom ? " · " + Languages.find(deck.language).name : ""
        let subtitle = "\(cards.count) kelime · \(mastered) usta" + language
        HStack(spacing: 12) {
            Text(icon)
                .font(.system(size: 24))
                .frame(width: 48, height: 48)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.surfaceHigh))
            VStack(alignment: .leading, spacing: 5) {
                Text(deck.name)
                    .font(.rounded(.headline, .heavy))
                    .foregroundStyle(theme.text)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.rounded(.caption, .semibold))
                    .foregroundStyle(theme.textMuted)
                ProgressBar(value: cards.isEmpty ? 0 : Double(seen.count) / Double(cards.count),
                            color: theme.success, track: theme.locked, height: 6)
            }
            if due > 0 {
                Text("\(due)")
                    .font(.rounded(.caption, .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(theme.info))
                    .accessibilityLabel("\(due) tekrar bekliyor")
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(theme.textMuted)
        }
        .card(padding: 12)
    }

    private var icon: String {
        if let l = deck.level, let level = CEFR(rawValue: l) { return level.emoji }
        if let t = deck.topic { return Catalog.course(t).emoji }
        return "📒"
    }
}

struct CardRow: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    let card: Card

    var body: some View {
        HStack(spacing: 12) {
            WordBadge(emoji: Catalog.wordIndex[card.front.lowercased()]?.emoji ?? "", text: card.front, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(card.front)
                    .font(.rounded(.body, .bold))
                    .foregroundStyle(card.suspended ? theme.textMuted : theme.text)
                    .strikethrough(card.suspended)
                Text(card.back)
                    .font(.rounded(.subheadline))
                    .foregroundStyle(theme.textMuted)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            StrengthBars(level: card.strength)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.surface))
        .contentShape(Rectangle())
    }
}

// MARK: - Deste ayrıntısı

struct DeckDetailView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    let deckID: UUID
    @State private var filter = 0
    @State private var showAdd = false
    @State private var showImport = false
    @State private var showRename = false
    @State private var newName = ""
    @State private var confirmDelete = false
    @State private var openedCard: Card? = nil

    var body: some View {
        let deck = model.data.deck(id: deckID)
        let all = model.data.cards.filter { $0.deckID == deckID }.sorted { $0.created < $1.created }
        let shown = filtered(all)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let deck, deck.isCustom {
                    ChunkyButton(title: all.count >= 2 ? "Bu desteyi çalış" : "Çalışmak için 2 kelime ekle",
                                 icon: "play.fill", kind: .accent, enabled: all.count >= 2) {
                        model.startCustom(deckID: deckID)
                    }
                    HStack(spacing: 10) {
                        smallButton("Kelime ekle", icon: "plus") { showAdd = true }
                        smallButton("Toplu ekle", icon: "text.badge.plus") { showImport = true }
                    }
                }
                Picker("Filtre", selection: $filter) {
                    Text("Hepsi (\(all.count))").tag(0)
                    Text("Zayıf").tag(1)
                    Text("Usta").tag(2)
                    Text("Durdurulan").tag(3)
                }
                .pickerStyle(.segmented)
                if shown.isEmpty {
                    EmptyStateView(mood: .sleepy, title: "Burada kelime yok",
                                   message: deck?.isCustom == true ? "“Kelime ekle” ile başla." : "Bu filtrede kelime bulunmuyor.")
                } else {
                    LazyVStack(spacing: 8) {
                        ForEach(shown) { card in
                            Button { openedCard = card } label: { CardRow(card: card) }
                                .buttonStyle(.plain)
                                .contextMenu { cardMenu(card) }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(theme.background.ignoresSafeArea())
        .navigationTitle(deck?.name ?? "Deste")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let deck, deck.isCustom {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button { newName = deck.name; showRename = true } label: { Label("Adını değiştir", systemImage: "pencil") }
                        Button(role: .destructive) { confirmDelete = true } label: { Label("Desteyi sil", systemImage: "trash") }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .sheet(isPresented: $showAdd) { AddCardSheet(deckID: deckID).ezberEnvironment(model) }
        .sheet(isPresented: $showImport) { ImportSheet(deckID: deckID).ezberEnvironment(model) }
        .sheet(item: $openedCard) { card in CardDetailSheet(cardID: card.id).ezberEnvironment(model) }
        .alert("Desteye yeni ad", isPresented: $showRename) {
            TextField("Deste adı", text: $newName)
            Button("Kaydet") { model.renameDeck(deckID, to: newName) }
            Button("Vazgeç", role: .cancel) {}
        }
        .alert("Deste silinsin mi?", isPresented: $confirmDelete) {
            Button("Sil", role: .destructive) {
                model.deleteDeck(deckID)
                dismiss()
            }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("İçindeki \(all.count) kelime ve ilerlemeleri de silinir. Bu işlem geri alınamaz.")
        }
    }

    private func filtered(_ cards: [Card]) -> [Card] {
        switch filter {
        case 1: return cards.filter { !$0.isNew && $0.strength <= 2 && !$0.suspended }
        case 2: return cards.filter { $0.strength >= 4 }
        case 3: return cards.filter { $0.suspended }
        default: return cards
        }
    }

    private func smallButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.rounded(.subheadline, .heavy))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.surface))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(theme.stroke, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .foregroundStyle(theme.accent)
    }

    @ViewBuilder
    private func cardMenu(_ card: Card) -> some View {
        Button { model.speak(card: card) } label: { Label("Dinle", systemImage: "speaker.wave.2") }
        Button { model.toggleSuspend(card.id) } label: {
            Label(card.suspended ? "Tekrara geri al" : "Tekrarlarda gösterme",
                  systemImage: card.suspended ? "play.circle" : "pause.circle")
        }
        Button { model.resetCard(card.id) } label: { Label("Baştan öğren", systemImage: "arrow.counterclockwise") }
        Button(role: .destructive) { model.deleteCard(card.id) } label: { Label("Sil", systemImage: "trash") }
    }
}

// MARK: - Kart ayrıntısı

struct CardDetailSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    let cardID: UUID
    @State private var editing = false
    @State private var front = ""
    @State private var back = ""
    @State private var example = ""

    var body: some View {
        NavigationStack {
            Group {
                if let card = model.data.cards.first(where: { $0.id == cardID }) {
                    content(card)
                } else {
                    EmptyStateView(mood: .sad, title: "Kart silindi", message: "")
                }
            }
            .background(theme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func content(_ card: Card) -> some View {
        let word = Catalog.wordIndex[card.front.lowercased()]
        return ScrollView {
            VStack(spacing: 14) {
                if editing {
                    VStack(spacing: 10) {
                        LabeledField(title: "Kelime", text: $front)
                        LabeledField(title: "Anlamı", text: $back)
                        LabeledField(title: "Örnek cümle (isteğe bağlı)", text: $example)
                        ChunkyButton(title: "Kaydet", kind: .success, enabled: !front.trimmed.isEmpty && !back.trimmed.isEmpty) {
                            var c = card
                            c.front = front.trimmed
                            c.back = back.trimmed
                            c.example = example.trimmed
                            model.updateCard(c)
                            editing = false
                        }
                    }
                } else {
                    WordBadge(emoji: word?.emoji ?? "", text: card.front, size: 76)
                    Text(card.front)
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundStyle(theme.text)
                        .multilineTextAlignment(.center)
                    HStack(spacing: 12) {
                        SpeakButton(text: card.front, voice: model.data.voice(for: card))
                        SpeakButton(text: card.front, voice: model.data.voice(for: card), slow: true)
                    }
                    Text(card.back)
                        .font(.rounded(.title3, .bold))
                        .foregroundStyle(theme.accent)
                        .multilineTextAlignment(.center)
                    if !card.example.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(highlighted(card.example, word: card.front, color: theme.accent))
                                .font(.rounded(.body))
                                .foregroundStyle(theme.text)
                            if let tr = word?.exTR, !tr.isEmpty, word?.exEN == card.example {
                                Text(tr).font(.rounded(.subheadline)).foregroundStyle(theme.textMuted)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card(padding: 14)
                        .onTapGesture { model.speak(card.example, voice: model.data.voice(for: card)) }
                    }
                    HStack(spacing: 10) {
                        MiniStat(emoji: "💪", value: card.strengthName, label: "Güç")
                        MiniStat(emoji: "✅", value: "\(card.right)", label: "Doğru")
                        MiniStat(emoji: "❌", value: "\(card.wrong)", label: "Yanlış")
                    }
                    Text(nextText(card))
                        .font(.rounded(.subheadline, .semibold))
                        .foregroundStyle(theme.textMuted)
                    HStack(spacing: 10) {
                        actionButton(card.suspended ? "Devam ettir" : "Durdur",
                                     icon: card.suspended ? "play.fill" : "pause.fill") { model.toggleSuspend(card.id) }
                        actionButton("Düzenle", icon: "pencil") {
                            front = card.front
                            back = card.back
                            example = card.example
                            editing = true
                        }
                        actionButton("Sil", icon: "trash", destructive: true) {
                            model.deleteCard(card.id)
                            dismiss()
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private func nextText(_ card: Card) -> String {
        if card.suspended { return "⏸ Bu kelime tekrarlarda gösterilmiyor." }
        if card.isNew { return "🌱 Henüz çalışılmadı." }
        if card.due <= Date() { return "🔁 Tekrar zamanı geldi." }
        let rel = card.due.formatted(.relative(presentation: .named).locale(Locale(identifier: "tr_TR")))
        return "📅 Sıradaki tekrar: \(rel)"
    }

    private func actionButton(_ title: String, icon: String, destructive: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 17, weight: .bold))
                Text(title).font(.rounded(.caption, .heavy))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.surface))
        }
        .buttonStyle(.plain)
        .foregroundStyle(destructive ? theme.error : theme.accent)
    }
}

struct LabeledField: View {
    @Environment(\.theme) private var theme
    let title: String
    @Binding var text: String
    var autocap = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.rounded(.caption, .heavy))
                .foregroundStyle(theme.textMuted)
            TextField(title, text: $text, axis: .vertical)
                .font(.rounded(.body, .semibold))
                .foregroundStyle(theme.text)
                .textInputAutocapitalization(autocap ? .sentences : .never)
                .autocorrectionDisabled()
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.surface))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.stroke, lineWidth: 1))
        }
    }
}

// MARK: - Yeni deste

struct NewDeckSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var language = "en"
    @State private var createdID: UUID? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    LabeledField(title: "Deste adı", text: $name, autocap: true)
                    Text("Dil")
                        .font(.rounded(.caption, .heavy))
                        .foregroundStyle(theme.textMuted)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                        ForEach(Languages.all) { lang in
                            Button { language = lang.code } label: {
                                Text(lang.name)
                                    .font(.rounded(.subheadline, .bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(language == lang.code ? theme.accent.opacity(0.2) : theme.surface))
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(language == lang.code ? theme.accent : theme.stroke, lineWidth: 1.5))
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(theme.text)
                        }
                    }
                    Text("İpucu: dizi izlerken yeni kelimeleri buraya ekle. Ezber onları unutmadan önce sana sorar.")
                        .font(.rounded(.footnote, .medium))
                        .foregroundStyle(theme.textMuted)
                    ChunkyButton(title: "Oluştur", kind: .accent, enabled: !name.trimmed.isEmpty) {
                        model.addDeck(name: name, language: language)
                        dismiss()
                    }
                }
                .padding(20)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("Yeni deste")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Vazgeç") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }
}

// MARK: - Kelime ekle (otomatik çeviri)

struct AddCardSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    let deckID: UUID
    @State private var front = ""
    @State private var back = ""
    @State private var example = ""
    @State private var added = 0
    @State private var config: TranslationSession.Configuration? = nil
    @State private var translating = false
    @State private var translateFailed = false
    @State private var duplicate = false
    @FocusState var focus: Bool

    private var language: String { model.data.deck(id: deckID)?.language ?? "en" }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(Languages.find(language).name) kelime")
                            .font(.rounded(.caption, .heavy))
                            .foregroundStyle(theme.textMuted)
                        TextField("ör. breathtaking", text: $front)
                            .font(.rounded(.title3, .bold))
                            .foregroundStyle(theme.text)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .focused($focus)
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.surface))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.stroke, lineWidth: 1))
                    }
                    HStack(alignment: .bottom, spacing: 8) {
                        LabeledField(title: "Türkçe anlamı", text: $back)
                        Button {
                            translateFailed = false
                            translating = true
                            if config == nil {
                                config = TranslationSession.Configuration(source: Locale.Language(identifier: language),
                                                                          target: Locale.Language(identifier: "tr"))
                            } else {
                                config?.invalidate()
                            }
                        } label: {
                            Group {
                                if translating {
                                    ProgressView()
                                } else {
                                    Image(systemName: "character.bubble.fill")
                                }
                            }
                            .frame(width: 48, height: 46)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.info.opacity(0.18)))
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(theme.info)
                        .disabled(front.trimmed.isEmpty || translating)
                        .accessibilityLabel("Otomatik çevir")
                    }
                    if translateFailed {
                        Text("Çeviri yapılamadı. İnternet bağlantını ya da iPhone'daki çeviri dillerini kontrol et.")
                            .font(.rounded(.caption, .semibold))
                            .foregroundStyle(theme.error)
                    }
                    LabeledField(title: "Örnek cümle (isteğe bağlı)", text: $example, autocap: true)
                    ChunkyButton(title: "Ekle", icon: "plus", kind: .success,
                                 enabled: !front.trimmed.isEmpty && !back.trimmed.isEmpty) { add() }
                    if duplicate {
                        Text("Bu kelime zaten bu destede var.")
                            .font(.rounded(.subheadline, .bold))
                            .foregroundStyle(theme.error)
                    } else if added > 0 {
                        Label("\(added) kelime eklendi. Devam edebilirsin!", systemImage: "checkmark.circle.fill")
                            .font(.rounded(.subheadline, .bold))
                            .foregroundStyle(theme.success)
                    }
                }
                .padding(20)
            }
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("Kelime ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Bitti") { dismiss() }
                }
            }
            .translationTask(config) { session in
                let text = front.trimmed
                guard !text.isEmpty else {
                    translating = false
                    return
                }
                do {
                    let response = try await session.translate(text)
                    back = response.targetText
                } catch {
                    translateFailed = true
                }
                translating = false
            }
            .onAppear { focus = true }
        }
    }

    private func add() {
        duplicate = model.data.cards.contains {
            $0.deckID == deckID && $0.front.lowercased() == front.trimmed.lowercased()
        }
        if duplicate {
            model.cue(.wrong)
            return
        }
        model.addCard(Card(front: front.trimmed, back: back.trimmed, example: example.trimmed, deckID: deckID))
        model.cue(.correct)
        added += 1
        front = ""
        back = ""
        example = ""
        focus = true
    }
}

// MARK: - Toplu ekleme

struct ImportSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    let deckID: UUID
    @State private var text = ""
    @State private var result: Int? = nil

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("Her satıra bir kelime yaz. Kelime ile anlamını “-”, “=”, “:” ya da “;” ile ayır. İstersen üçüncü kısım olarak örnek cümle ekle.")
                    .font(.rounded(.subheadline, .medium))
                    .foregroundStyle(theme.textMuted)
                Text("apple - elma\nbreathtaking = nefes kesici\nto give up ; vazgeçmek ; Never give up!")
                    .font(.system(.footnote, design: .monospaced))
                    .foregroundStyle(theme.textMuted)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.surfaceHigh))
                TextEditor(text: $text)
                    .font(.system(.body, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.surface))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(theme.stroke, lineWidth: 1))
                    .frame(minHeight: 200)
                if let result {
                    Text(result > 0 ? "✅ \(result) kelime eklendi." : "Eklenecek uygun satır bulunamadı (ya da hepsi zaten destede).")
                        .font(.rounded(.subheadline, .bold))
                        .foregroundStyle(result > 0 ? theme.success : theme.error)
                }
                ChunkyButton(title: "İçe aktar", icon: "square.and.arrow.down", kind: .accent, enabled: !text.trimmed.isEmpty) {
                    let n = model.importLines(text, deckID: deckID)
                    result = n
                    if n > 0 {
                        model.cue(.complete)
                        text = ""
                    } else {
                        model.cue(.wrong)
                    }
                }
            }
            .padding(20)
            .background(theme.background.ignoresSafeArea())
            .navigationTitle("Toplu ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Bitti") { dismiss() }
                }
            }
        }
    }
}
