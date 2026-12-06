# Ezber 2.0: kurulum ve güncelleme rehberi

Ezber; Duolingo tarzı öğrenme yolu, aralıklı tekrar, seri, görevler, temalar ve widget'ı olan bir İngilizce kelime uygulaması.
Mac olmadığı için uygulamayı GitHub derliyor, sen de Windows'tan AltStore ile telefonuna kuruyorsun.

---

## 1.x'ten 2.0'a güncelleme (sende repo zaten var)

1. GitHub'da **flwmert/ezber** reposuna gir.
2. **App** klasörüne gir → **Add file → Upload files** → zip'teki **App klasörünün içindeki her şeyi** sürükle
   (`Assets.xcassets` klasörü dahil). Aynı isimli dosyaların üzerine yazılır, yeniler eklenir → **Commit changes**.
3. Aynısını **Shared** ve **Widget** klasörleri için yap.
4. Ana sayfaya dön → **Add file → Upload files** → **project.yml** ve **KURULUM.md** → **Commit changes**.
5. **Actions** sekmesinde "IPA Derle" kendiliğinden başlar. 5-10 dk sonra yeşil tik çıkınca **Artifacts → Ezber-ipa**'yı indir, zip'ten `Ezber.ipa`'yı çıkar.

⚠️ Repoda `App/StudyView.swift`, `Shared/StarterDeck.swift` ya da `Shared/WordBankExtra.swift` kaldıysa sil; 2.0'da kullanılmıyorlar.

❌ Kırmızı çarpı çıkarsa: çalışmaya tıkla → **"Hata kaydını göster"** adımını aç → yazanların ekran görüntüsünü bana gönder.

---

## IPA'yı indir

Her başarılı derlemeden sonra en yeni IPA hep aynı bağlantıda olur (zip açmaya gerek yok):
https://github.com/flwmert/ezber/releases/download/son-surum/Ezber.ipa

## Telefona kurulum (AltStore)

1. Bilgisayarda **AltServer** açık olsun, iPhone kabloyla bağlı ya da aynı Wi-Fi'da olsun.
2. Görev çubuğundaki AltServer simgesine **Shift + tıkla** → **Sideload .ipa…** → iPhone'u seç → `Ezber.ipa`.
3. **Daha önce kurduğun Apple ID ile** kur. Böylece kelimelerin, serin ve XP'n aynen korunur.
4. Uygulamayı açınca "Ezber 2.0'a hoş geldin" ekranı çıkar.

### 7 günde bir yenileme
Ücretsiz Apple ID ile kurulan uygulamalar 7 gün sonra açılmaz. Veriler silinmez:
telefondaki **AltStore → My Apps → Refresh All** (bilgisayarda AltServer açıkken).

---

## Widget

Ana ekranda boş yere uzun bas → sol üstte **Düzenle → Widget ekle** → **Ezber**. İki çeşit var:
- **Kelime tekrarı:** Uygulamayı açmadan tekrar et (Göster → Unuttum / Zor / Bildim / Kolay). Tekrar yoksa günün kelimesi.
- **Seri ve hedef:** Serin, günlük XP hedefin, haftan ve görevlerin. Kilit ekranına da eklenebilir.

---

## Yenilikler (2.0)

- **Öğrenme yolu:** A1'den C2'ye 58 ünite, 4-5 kelimelik kısa dersler, ünite testleri, yıldızlar, "buraya atla" testi.
- **7 alıştırma türü:** Yeni kelime kartı, anlamını seç, kelimeyi seç, dinle ve seç, eşleştir, yazarak cevap, cümle kur, sesli söyle.
- **Konu kursları:** Phrasal verbs, deyimler, seyahat, iş ve oyun İngilizcesi.
- **Seri:** Takvim, seri dondurucu, bozulan seriyi onarma (3 ders ya da elmas), seri ödülleri, paylaşılabilir seri kartı.
- **Oyunlaştırma:** XP seviyeleri, 💎 elmas, günlük görevler, 30 rozet, 60 saniyelik hızlı tur.
- **Mağaza:** 8 tema (Gece, Gündüz, OLED, Okyanus, Orman, Gün Batımı, Sakura, Neon) ve maskot Kıvı için aksesuarlar.
- **Akıllı tekrar:** Unutmak üzere olduğun kelimeler zamanında karşına çıkar; dinleme, konuşma, yazma ve zor kelime antrenmanları.
- **Kendi destelerin:** 9 dil, otomatik çeviri, toplu ekleme, arama, durdurma ve baştan öğrenme.
- **Diğer:** Akıllı hatırlatma, yedekleme ve geri yükleme, aksan seçimi (ABD / İngiltere / Avustralya), ses ve titreşim ayarları.

## Doğal insan sesi

- Kurstaki 718 kelime ve 718 örnek cümle, açık kaynak **Kokoro** modeliyle gerçek insan sesine yakın şekilde seslendirilip uygulamanın içine konur. İnternet gerekmez, hesap ya da ücret yoktur.
- **🐢 Yavaş düğmesi** her kelime ve cümlenin ayrı kaydedilmiş yavaş hâlini çalar. Ses robotik şekilde uzatılmaz.
- Sesler GitHub Actions'ta otomatik üretilir (`tools/voices/make_voices.py`). Kursa kelime eklenince yalnızca yeni kelimeler seslendirilir.
- Kendi eklediğin kartları iPhone'un sesi okur. Daha doğal olması için **iPhone Ayarlar → Erişilebilirlik → Okunan İçerik → Sesler → İngilizce**'den "Gelişmiş" bir ses indirebilirsin.
- Doğal ses şimdilik Amerikan aksanında var. **Ayarlar → Dersler → Doğal insan sesi** ile açıp kapatabilirsin.

---

## Gizli geliştirici menüsü

**Profil → ⚙️ Ayarlar** ekranının en altındaki **"Ezber 2.0"** yazısına **5 kez** dokun.
Widget bağlantı durumu orada çıkar (normal kullanıcılar görmez). "Paylaşım: YOK" yazıyorsa widget veriyi göremiyor demektir; bana yaz.
