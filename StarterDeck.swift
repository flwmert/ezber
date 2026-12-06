import Foundation

/// İlk açılışta gelen hazır deste: günlük hayatta en çok karşına çıkacak 60 İngilizce kelime/ifade.
enum StarterDeck {
    static let words: [(String, String, String)] = [
        ("abandon", "terk etmek", "They had to abandon the car in the snow."),
        ("achieve", "başarmak, elde etmek", "She worked hard to achieve her goals."),
        ("afford", "(parası) yetmek, karşılayabilmek", "I can't afford a new phone right now."),
        ("although", "-e rağmen, gerçi", "Although it was raining, we went out."),
        ("annoying", "sinir bozucu", "That noise is really annoying."),
        ("appreciate", "takdir etmek, minnettar olmak", "I really appreciate your help."),
        ("avoid", "kaçınmak", "Try to avoid sugary drinks."),
        ("aware", "farkında", "Are you aware of the risks?"),
        ("borrow", "ödünç almak", "Can I borrow your charger?"),
        ("brave", "cesur", "It was a brave decision."),
        ("challenge", "zorluk, meydan okuma", "Learning a language is a real challenge."),
        ("convince", "ikna etmek", "He convinced me to stay."),
        ("curious", "meraklı", "Cats are very curious animals."),
        ("deal with", "ile başa çıkmak, ilgilenmek", "I'll deal with it tomorrow."),
        ("decide", "karar vermek", "We decided to leave early."),
        ("deserve", "hak etmek", "You deserve a break."),
        ("disappointed", "hayal kırıklığına uğramış", "I was disappointed with the ending."),
        ("eager", "hevesli, istekli", "She is eager to learn."),
        ("enough", "yeterli", "We don't have enough time."),
        ("eventually", "sonunda, nihayetinde", "Eventually, everything worked out."),
        ("exhausted", "bitkin, çok yorgun", "I'm exhausted after work."),
        ("figure out", "çözmek, anlamak", "I can't figure out this puzzle."),
        ("forgive", "affetmek", "Please forgive me."),
        ("generous", "cömert", "He is very generous with his friends."),
        ("get rid of", "-den kurtulmak", "I need to get rid of these old clothes."),
        ("give up", "vazgeçmek, pes etmek", "Never give up on your dreams."),
        ("guess", "tahmin etmek", "Guess what happened today!"),
        ("honest", "dürüst", "To be honest, I didn't like it."),
        ("however", "ancak, fakat", "It was cheap. However, the quality was bad."),
        ("improve", "geliştirmek, iyileştirmek", "I want to improve my English."),
        ("instead", "bunun yerine", "Let's walk instead."),
        ("journey", "yolculuk", "The journey took six hours."),
        ("keep up", "devam ettirmek, ayak uydurmak", "Keep up the good work!"),
        ("lazy", "tembel", "I feel lazy on Sundays."),
        ("look forward to", "dört gözle beklemek", "I'm looking forward to the weekend."),
        ("mention", "bahsetmek", "He didn't mention it."),
        ("mistake", "hata", "Everyone makes mistakes."),
        ("nervous", "gergin, heyecanlı", "I get nervous before exams."),
        ("obvious", "apaçık, belli", "The answer is obvious."),
        ("opportunity", "fırsat", "This is a great opportunity."),
        ("patient", "sabırlı", "Be patient, it takes time."),
        ("probably", "muhtemelen", "It will probably rain tomorrow."),
        ("purpose", "amaç", "What is the purpose of this meeting?"),
        ("realize", "fark etmek", "I didn't realize it was so late."),
        ("reliable", "güvenilir", "She is a reliable friend."),
        ("remind", "hatırlatmak", "Remind me to call mom."),
        ("run out of", "tükenmek, bitmek", "We ran out of milk."),
        ("scared", "korkmuş", "The kid was scared of the dark."),
        ("similar", "benzer", "Our ideas are similar."),
        ("spend", "harcamak, (zaman) geçirmek", "I spend too much time on my phone."),
        ("suddenly", "aniden", "Suddenly, the lights went out."),
        ("suggest", "önermek", "I suggest we take a taxi."),
        ("surprised", "şaşırmış", "I was surprised to see him."),
        ("take care of", "ile ilgilenmek, bakmak", "Take care of yourself."),
        ("though", "yine de, gerçi", "It's hard. I like it, though."),
        ("throughout", "boyunca", "It rained throughout the day."),
        ("typical", "tipik", "This is typical Istanbul traffic."),
        ("whether", "-ip -mediği", "I don't know whether he's coming."),
        ("worth", "değer", "This movie is worth watching."),
        ("yet", "henüz", "I haven't finished yet."),
    ]

    static func makeInitialData() -> AppData {
        let deck = Deck(name: "Günlük İngilizce", language: "en")
        let base = Date()
        var cards: [Card] = []
        for (i, w) in words.enumerated() {
            cards.append(Card(front: w.0, back: w.1, example: w.2, deckID: deck.id,
                              created: base.addingTimeInterval(Double(i))))
        }
        return AppData(decks: [deck], cards: cards)
    }
}
