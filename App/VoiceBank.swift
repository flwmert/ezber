import CryptoKit
import Foundation

// MARK: - Doğal sesler

/// Uygulamaya gömülü insan sesi kayıtları (tools/voices/make_voices.py, Kokoro ile üretir).
/// Dosya adı metnin özetidir; Python tarafındaki voice_key ile birebir aynı hesaplanır.
enum VoiceBank {
    /// make_voices.py'deki normalize() ile aynı kurallar
    static func normalize(_ text: String) -> String {
        var s = text
        for (from, to) in [("\u{2019}", "'"), ("\u{2018}", "'"), ("\u{201C}", "\""), ("\u{201D}", "\"")] {
            s = s.replacingOccurrences(of: from, with: to)
        }
        return s.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ").lowercased()
    }

    static func key(_ text: String) -> String {
        Insecure.SHA1.hash(data: Data(normalize(text).utf8))
            .prefix(8)
            .map { String(format: "%02x", $0) }
            .joined()
    }

    private static let root = Bundle.main.resourceURL?.appendingPathComponent("Voices", isDirectory: true)

    /// Metnin gömülü kaydı; yoksa nil
    static func url(for text: String, language: String, slow: Bool) -> URL? {
        guard let root else { return nil }
        let url = root
            .appendingPathComponent(slow ? language + "-slow" : language, isDirectory: true)
            .appendingPathComponent(key(text) + ".m4a")
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// Bu aksan için doğal ses kayıtları var mı?
    static func available(for language: String) -> Bool {
        guard let root else { return false }
        return FileManager.default.fileExists(atPath: root.appendingPathComponent(language, isDirectory: true).path)
    }

    /// Tanılama: gömülü kayıt sayısı
    static var fileCount: Int {
        guard let root, let items = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) else {
            return 0
        }
        var count = 0
        for case let url as URL in items where url.pathExtension == "m4a" { count += 1 }
        return count
    }
}
