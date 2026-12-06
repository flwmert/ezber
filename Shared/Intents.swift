import AppIntents
import Foundation
import UserNotifications

/// Widget'taki "Göster" butonu
struct RevealCardIntent: AppIntent {
    static let title: LocalizedStringResource = "Kartı çevir"
    static let isDiscoverable: Bool = false

    @Parameter(title: "Kart")
    var cardID: String

    init() {}
    init(cardID: String) { self.cardID = cardID }

    func perform() async throws -> some IntentResult {
        var data = Store.load()
        data.widgetRevealedCardID = UUID(uuidString: cardID)
        Store.save(data)
        return .result()
    }
}

/// Widget'taki "Bildim / Bilemedim" butonları
struct GradeCardIntent: AppIntent {
    static let title: LocalizedStringResource = "Kartı değerlendir"
    static let isDiscoverable: Bool = false

    @Parameter(title: "Kart")
    var cardID: String

    @Parameter(title: "Puan")
    var grade: Int

    init() {}
    init(cardID: String, grade: Int) {
        self.cardID = cardID
        self.grade = grade
    }

    func perform() async throws -> some IntentResult {
        guard let id = UUID(uuidString: cardID), let g = Grade(rawValue: grade) else {
            return .result()
        }
        var data = Store.load()
        let outcome = data.review(cardID: id, grade: g)
        Store.save(data)
        if outcome.goalJustMet {
            // Hedef widget'tan tamamlandıysa bugünkü "serin tehlikede" bildirimini iptal et
            UNUserNotificationCenter.current()
                .removePendingNotificationRequests(withIdentifiers: ["ezber.day.\(AppData.dayKey())"])
        }
        return .result()
    }
}
