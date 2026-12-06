import Foundation
import WidgetKit

/// Uygulama ile widget'ın ortak kullandığı veri dosyası.
enum Store {
    static let baseGroupID = "group.com.mati.ezber"
    private static let fileName = "ezber-data.json"

    /// App Group klasörü. Yan yükleme araçları grup adını değiştirebildiği için birkaç aday deneniyor.
    static var sharedContainer: URL? {
        var candidates = [baseGroupID]
        if let bid = Bundle.main.bundleIdentifier {
            let appID = bid.hasSuffix(".widget") ? String(bid.dropLast(".widget".count)) : bid
            candidates.append("group." + appID)
        }
        for id in candidates {
            if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id) {
                return url
            }
        }
        return nil
    }

    /// Widget ile veri paylaşımı çalışıyor mu?
    static var isShared: Bool { sharedContainer != nil }

    static var fileURL: URL {
        let base = sharedContainer
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent(fileName)
    }

    static func load() -> AppData {
        let url = fileURL
        if let raw = try? Data(contentsOf: url) {
            if let decoded = try? JSONDecoder().decode(AppData.self, from: raw) {
                return decoded
            }
            // Dosya bozuksa üzerine yazmadan önce yedekle
            let backup = url.deletingLastPathComponent()
                .appendingPathComponent("ezber-yedek-\(Int(Date().timeIntervalSince1970)).json")
            try? raw.write(to: backup)
        }
        return StarterDeck.makeInitialData()
    }

    static func save(_ appData: AppData) {
        if let raw = try? JSONEncoder().encode(appData) {
            try? raw.write(to: fileURL, options: .atomic)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }
}
