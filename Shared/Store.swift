import Foundation
import WidgetKit

/// Uygulama ile widget'ın ortak kullandığı veri dosyası.
enum Store {
    static let baseGroupID = "group.com.mati.ezber"
    private static let fileName = "ezber-data.json"

    // MARK: - App Group bulma

    /// Uygulamanın kendi .app paketi (widget içinden çağrılınca da ana uygulamayı bulur)
    private static var appBundle: Bundle {
        let url = Bundle.main.bundleURL
        if url.pathExtension == "appex" {
            let appURL = url.deletingLastPathComponent().deletingLastPathComponent()
            return Bundle(url: appURL) ?? Bundle.main
        }
        return Bundle.main
    }

    /// İmzalama profilinin (embedded.mobileprovision) içindeki bilgileri okur
    private static func readProfile(_ bundle: Bundle) -> [String: Any]? {
        let url = bundle.bundleURL.appendingPathComponent("embedded.mobileprovision")
        guard let data = try? Data(contentsOf: url),
              let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex)
        else { return nil }
        let plistData = data.subdata(in: start.lowerBound..<end.upperBound)
        return (try? PropertyListSerialization.propertyList(from: plistData, format: nil)) as? [String: Any]
    }

    private static func profileGroups(_ profile: [String: Any]?) -> [String] {
        let ents = profile?["Entitlements"] as? [String: Any]
        return ents?["com.apple.security.application-groups"] as? [String] ?? []
    }

    struct Resolution {
        let container: URL?
        let activeGroup: String?
        let bundleID: String
        let teamID: String
        let profileGroups: [String]
        let triedGroups: [String]
    }

    /// Bir kez hesaplanır. Yan yükleme araçları grup adını değiştirebildiği için birçok aday deneniyor.
    static let resolution: Resolution = {
        let ownProfile = readProfile(Bundle.main)
        let appProfile = readProfile(appBundle)
        let teamID = ((ownProfile ?? appProfile)?["TeamIdentifier"] as? [String])?.first ?? "?"
        let groupsFromProfiles = profileGroups(ownProfile) + profileGroups(appProfile)

        let bid = Bundle.main.bundleIdentifier ?? ""
        let appID = bid.hasSuffix(".widget") ? String(bid.dropLast(".widget".count)) : bid

        var candidates: [String] = groupsFromProfiles
        candidates += [baseGroupID, "group." + appID]
        if teamID != "?" {
            candidates += [baseGroupID + "." + teamID, "group." + appID + "." + teamID]
        }
        var seen = Set<String>()
        candidates = candidates.filter { !$0.contains("*") && seen.insert($0).inserted }

        for id in candidates {
            if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: id) {
                return Resolution(container: url, activeGroup: id, bundleID: bid, teamID: teamID,
                                  profileGroups: groupsFromProfiles, triedGroups: candidates)
            }
        }
        return Resolution(container: nil, activeGroup: nil, bundleID: bid, teamID: teamID,
                          profileGroups: groupsFromProfiles, triedGroups: candidates)
    }()

    static var sharedContainer: URL? { resolution.container }

    /// Widget ile veri paylaşımı çalışıyor mu?
    static var isShared: Bool { sharedContainer != nil }

    /// Sorun çözmek için kopyalanabilir rapor
    static var diagnosticsText: String {
        let r = resolution
        return """
        Paylaşım: \(r.activeGroup ?? "YOK")
        Bundle: \(r.bundleID)
        Takım: \(r.teamID)
        Profildeki gruplar: \(r.profileGroups.isEmpty ? "(boş)" : r.profileGroups.joined(separator: ", "))
        Denenenler: \(r.triedGroups.joined(separator: ", "))
        """
    }

    // MARK: - Dosya

    private static var localURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(fileName)
    }

    static var fileURL: URL {
        guard let shared = sharedContainer else { return localURL }
        return shared.appendingPathComponent(fileName)
    }

    /// Eski sürümde kartlar uygulamanın kendi klasörüne kaydedildiyse ortak klasöre taşı
    private static func migrateIfNeeded() {
        guard sharedContainer != nil else { return }
        let fm = FileManager.default
        let target = fileURL
        if !fm.fileExists(atPath: target.path), fm.fileExists(atPath: localURL.path) {
            try? fm.copyItem(at: localURL, to: target)
        }
    }

    static func load() -> AppData {
        migrateIfNeeded()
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
        return AppData(decks: [], cards: []) // ilk açılış: seviye testi desteleri oluşturacak
    }

    /// Diskte okunabilir bir kayıt varsa döndürür (yoksa nil; boş veriyle üzerine yazmamak için)
    static func loadExisting() -> AppData? {
        guard let raw = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(AppData.self, from: raw)
    }

    static func save(_ appData: AppData) {
        if let raw = try? JSONEncoder().encode(appData) {
            try? raw.write(to: fileURL, options: .atomic)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }
}
