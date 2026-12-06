// Derlemede çalışan küçük test: uygulamadaki VoiceBank.key, Python'daki voice_key ile
// her kelime ve cümle için aynı dosya adını mı veriyor? (make_voices.py --dump-keys çıktısını okur)
import Foundation

guard CommandLine.arguments.count > 1,
      let content = try? String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8) else {
    print("Kullanım: keycheck anahtarlar.txt")
    exit(2)
}

var checked = 0
var mismatches = 0
for line in content.split(separator: "\n") {
    let parts = line.split(separator: "\t", maxSplits: 1, omittingEmptySubsequences: false)
    guard parts.count == 2 else { continue }
    checked += 1
    let expected = String(parts[0])
    let text = String(parts[1])
    let got = VoiceBank.key(text)
    if got != expected {
        mismatches += 1
        print("UYUŞMUYOR: \(text.debugDescription) python=\(expected) swift=\(got)")
    }
}
print("\(checked) anahtar kontrol edildi, \(mismatches) uyuşmazlık")
exit(mismatches == 0 && checked > 0 ? 0 : 1)
