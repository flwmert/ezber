import SwiftUI
import Translation

// MARK: - Deste listesi

struct DecksView: View {
    @EnvironmentObject var model: AppModel
    @State private var showNewDeck = false
    @State private var deckToDelete: Deck? = nil
    @State private var addedInfo: (String, Int)? = nil

    private var availableTopics: [Topic] {
        Topic.allCases.filter { topic in !model.data.decks.contains { $0.topic == topic.rawValue } }
    }

    private var availableLevels: [CEFR] {
        CEFR.allCases.filter { level in !model.data.decks.contains { $0.level == level.rawValue } }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(model.data.decks) { deck in
                    NavigationLink(value: deck.id) {
                        DeckRow(deck: deck,
                                total: model.data.cards.filter { $0.deckID == deck.id }.count,
                                due: model.data.studyQueue(deckID: deck.id).count)
                    }
                    .swipeActions {
                        Button {
                            deckToDelete = deck
                        } label: {
                            Label("Sil", systemImage: "trash")
                        }
                        .tint(.red)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Desteler")
            .navigationDestination(for: UUID.self) { id in
                DeckDetailView(deckID: id)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showNewDeck = true
                        } label: {
                            Label("Kendi destemi oluştur", systemImage: "square.and.pencil")
                        }
                        Menu {
                            ForEach(availableLevels) { level in
                                Button("\(level.emoji) \(level.deckName)") {
                                    addedInfo = (level.deckName, model.addLevelDeck(level))
                                }
                            }
                        } label: {
                            Label("Seviye destesi ekle", systemImage: "graduationcap")
                        }
                        .disabled(availableLevels.isEmpty)
                        Menu {
                            ForEach(availableTopics) { topic in
                                Button(topic.deckName) {
                                    addedInfo = (topic.deckName, model.addTopicDeck(topic))
                                }
                            }
                        } label: {
                            Label("Konu destesi ekle", systemImage: "tag")
                        }
                        .disabled(availableTopics.isEmpty)
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showNewDeck) {
                NewDeckView().environmentObject(model)
            }
            .confirmationDialog("Deste silinsin mi?",
                                isPresented: Binding(get: { deckToDelete != nil },
                                                     set: { if !$0 { deckToDelete = nil } }),
                                titleVisibility: .visible,
                                presenting: deckToDelete) { deck in
                Button("\(deck.name) ve içindeki tüm kartları sil", role: .destructive) {
                    model.deleteDeck(deck.id)
                }
            } message: { _ in
                Text("Bu işlem geri alınamaz.")
            }
            .alert(addedInfo.map { "\($0.0) eklendi" } ?? "",
                   isPresented: Binding(get: { addedInfo != nil }, set: { if !$0 { addedInfo = nil } })) {
                Button("Tamam") {}
            } message: {
                Text("\(addedInfo?.1 ?? 0) yeni kelime eklendi. Destelerinde zaten olan kelimeler atlandı.")
            }
        }
    }
}

struct DeckRow: View {
    let deck: Deck
    let total: Int
    let due: Int

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(deck.name).font(.headline)
                Text("\(Languages.find(deck.language).name) · \(total) kart")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if due > 0 {
                Text("\(due)")
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.accent, in: Capsule())
                    .foregroundStyle(.black)
            }
        }
        .padding(.vertical, 4)
    }
}

struct NewDeckView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var language = "en"

    var body: some View {
        NavigationStack {
            Form {
                TextField("Deste adı (ör. YDS kelimeleri)", text: $name)
                Picker("Dil", selection: $language) {
                    ForEach(Languages.all) { lang in
                        Text(lang.name).tag(lang.code)
                    }
                }
            }
            .navigationTitle("Yeni deste")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Oluştur") {
                        model.addDeck(name: name.trimmed, language: language)
                        dismiss()
                    }
                    .disabled(name.trimmed.isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Deste içi

struct DeckDetailView: View {
    @EnvironmentObject var model: AppModel
    let deckID: UUID
    @State private var search = ""
    @State private var showAdd = false
    @State private var showImport = false
    @State private var editing: Card? = nil

    private var deck: Deck? { model.data.deck(id: deckID) }

    private var cards: [Card] {
        model.data.cards
            .filter { $0.deckID == deckID }
            .filter { search.isEmpty
                || $0.front.localizedCaseInsensitiveContains(search)
                || $0.back.localizedCaseInsensitiveContains(search) }
            .sorted { $0.front.localizedCompare($1.front) == .orderedAscending }
    }

    var body: some View {
        List {
            if cards.isEmpty {
                Text(search.isEmpty ? "Bu destede henüz kart yok. Sağ üstteki + ile ekle." : "Sonuç yok.")
                    .foregroundStyle(.secondary)
            }
            ForEach(cards) { card in
                let s = status(card)
                Button {
                    editing = card
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(card.front).font(.headline).foregroundStyle(.white)
                            Text(card.back).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(s.0)
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(s.1.opacity(0.25), in: Capsule())
                            .foregroundStyle(s.1)
                    }
                }
                .swipeActions {
                    Button(role: .destructive) {
                        model.deleteCard(card.id)
                    } label: {
                        Label("Sil", systemImage: "trash")
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .searchable(text: $search, prompt: "Kartlarda ara")
        .navigationTitle(deck?.name ?? "Deste")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showAdd = true
                    } label: {
                        Label("Kart ekle", systemImage: "plus")
                    }
                    Button {
                        showImport = true
                    } label: {
                        Label("Toplu ekle", systemImage: "list.bullet.rectangle")
                    }
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
            }
        }
        .sheet(isPresented: $showAdd) {
            AddCardView(deckID: deckID, editing: nil).environmentObject(model)
        }
        .sheet(item: $editing) { card in
            AddCardView(deckID: deckID, editing: card).environmentObject(model)
        }
        .sheet(isPresented: $showImport) {
            ImportView(deckID: deckID).environmentObject(model)
        }
    }

    private func status(_ c: Card) -> (String, Color) {
        if c.isNew { return ("Yeni", Theme.accent) }
        if c.interval >= 21 { return ("Öğrenildi", .green) }
        if c.due <= Date() { return ("Tekrar zamanı", .orange) }
        return ("\(max(c.interval, 1)) gün", .blue)
    }
}

// MARK: - Kart ekle / düzenle (otomatik çeviri)

struct AddCardView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let deckID: UUID
    let editing: Card?

    @State private var front = ""
    @State private var back = ""
    @State private var example = ""
    @State private var addedCount = 0
    @State private var translationConfig: TranslationSession.Configuration? = nil
    @State private var translating = false
    @State private var translateError: String? = nil
    @FocusState private var frontFocused: Bool

    private var languageCode: String { model.data.deck(id: deckID)?.language ?? "en" }

    var body: some View {
        NavigationStack {
            Form {
                Section("Kelime / ifade") {
                    TextField("ör. abandon", text: $front)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($frontFocused)
                }
                Section {
                    TextField("ör. terk etmek", text: $back)
                    Button {
                        translate()
                    } label: {
                        Label(translating ? "Çevriliyor…" : "Türkçesini otomatik bul",
                              systemImage: "character.book.closed.fill")
                    }
                    .disabled(front.trimmed.isEmpty || translating)
                } header: {
                    Text("Anlamı")
                } footer: {
                    if let err = translateError { Text(err) }
                }
                Section("Örnek cümle (isteğe bağlı)") {
                    TextField("ör. They had to abandon the car.", text: $example, axis: .vertical)
                }
                if editing == nil {
                    Section {
                        Button {
                            saveNew(keepOpen: true)
                        } label: {
                            Label("Ekle ve sıradakine geç", systemImage: "plus.square.on.square")
                        }
                        .disabled(!canSave)
                    } footer: {
                        if addedCount > 0 { Text("Bu oturumda \(addedCount) kart eklendi.") }
                    }
                }
            }
            .navigationTitle(editing == nil ? "Yeni kart" : "Kartı düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        if editing == nil { saveNew(keepOpen: false) } else { saveEdit() }
                    }
                    .disabled(!canSave)
                }
            }
            .translationTask(translationConfig) { session in
                do {
                    let response = try await session.translate(front.trimmed)
                    back = response.targetText
                } catch {
                    translateError = "Çeviri yapılamadı. iPhone'un Çeviri uygulamasında bu dili ve Türkçeyi indirmen gerekebilir."
                }
                translating = false
            }
            .onAppear {
                if let c = editing {
                    front = c.front
                    back = c.back
                    example = c.example
                } else {
                    frontFocused = true
                }
            }
        }
    }

    private var canSave: Bool { !front.trimmed.isEmpty && !back.trimmed.isEmpty }

    private func translate() {
        translateError = nil
        translating = true
        if translationConfig == nil {
            translationConfig = TranslationSession.Configuration(
                source: Locale.Language(identifier: languageCode),
                target: Locale.Language(identifier: "tr"))
        } else {
            translationConfig?.invalidate()
        }
    }

    private func saveNew(keepOpen: Bool) {
        model.addCard(Card(front: front.trimmed, back: back.trimmed, example: example.trimmed, deckID: deckID))
        if keepOpen {
            addedCount += 1
            front = ""
            back = ""
            example = ""
            frontFocused = true
        } else {
            dismiss()
        }
    }

    private func saveEdit() {
        guard var c = editing else { return }
        c.front = front.trimmed
        c.back = back.trimmed
        c.example = example.trimmed
        model.updateCard(c)
        dismiss()
    }
}

// MARK: - Toplu ekleme

struct ImportView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let deckID: UUID
    @State private var text = ""
    @State private var result: Int? = nil

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("Her satıra bir kart yaz:\nkelime - anlamı - örnek cümle (isteğe bağlı)\n\nÖrnek:\nbrave - cesur - It was a brave decision.\ncurious - meraklı")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                TextEditor(text: $text)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            .padding()
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Toplu ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ekle") {
                        result = model.importLines(text, deckID: deckID)
                    }
                    .disabled(text.trimmed.isEmpty)
                }
            }
            .alert("\(result ?? 0) kart eklendi",
                   isPresented: Binding(get: { result != nil },
                                        set: { if !$0 { result = nil; dismiss() } })) {
                Button("Tamam") {}
            }
        }
    }
}
