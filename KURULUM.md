# Ezber: iPhone'a kurulum rehberi

Ezber; aralıklı tekrar yöntemiyle çalışan, ana ekran ve kilit ekranı widget'ı olan bir kelime kartı uygulaması.
Mac'in olmadığı için uygulamayı GitHub derliyor, sen de Windows'tan Sideloadly ile telefonuna kuruyorsun.

---

## 1) GitHub'da IPA'yı derlet (tek seferlik kurulum, ~15 dk)

1. https://github.com adresinden ücretsiz hesap aç (hesabın varsa giriş yap).
2. Sağ üstteki **+** → **New repository**.
   - Ad: `ezber`
   - **Public** seç. Public repolarda Mac derleme süresi ücretsiz; private repoda aylık ücretsiz süre var ama Mac makinesi o süreyi hızlı bitiriyor.
   - **Create repository**.
3. Açılan sayfada **uploading an existing file** bağlantısına tıkla.
4. Bu zip'ten çıkan **Ezber klasörünün İÇİNDEKİ her şeyi** (App, Shared, Widget, Support, .github, project.yml ...) sürükleyip bırak.
   - ⚠️ `.github` klasörünün de yüklendiğinden emin ol. Derleme talimatı onun içinde.
   - Sürükleyince `.github` görünmezse: repoda **Add file → Create new file** de, dosya adına `.github/workflows/build.yml` yaz ve zip'teki aynı dosyanın içeriğini yapıştır.
5. **Commit changes**.
6. Üstteki **Actions** sekmesine geç. "IPA Derle" kendiliğinden başlar (başlamazsa: soldan **IPA Derle** → **Run workflow**).
7. 5-10 dakika sonra yeşil tik çıkar. Çalışmaya tıkla, en alttaki **Artifacts** bölümünden **Ezber-ipa** dosyasını indir. İndirdiğin zip'in içinden `Ezber.ipa` çıkacak.

❌ Kırmızı çarpı çıkarsa: çalışmaya tıkla, **"Hata kaydını göster"** adımını aç ve oradaki yazıları bana gönder, düzeltirim.

---

## 2) Telefonu hazırla (tek seferlik)

1. iPhone'u kabloyla bilgisayara bağla.
2. Windows'a **iTunes** ve **iCloud**'u Apple'ın sitesinden indirip kur (Microsoft Store sürümleri değil, Apple sitesindeki "Windows için" sürümleri. Sideloadly'nin sitesinde linkleri var).
3. https://sideloadly.io adresinden **Sideloadly**'yi indir, kur.

---

## 3) IPA'yı kur

1. Sideloadly'yi aç, `Ezber.ipa` dosyasını pencereye sürükle.
2. **Apple ID** kutusuna kendi Apple ID'ni yaz → **Start**. Şifreni Sideloadly soracak.
   (İstersen bu iş için ikinci, boş bir Apple ID açıp onu da kullanabilirsin.)
3. Bitince telefonda:
   - **Ayarlar → Gizlilik ve Güvenlik → Geliştirici Modu** → aç (telefon yeniden başlar).
   - **Ayarlar → Genel → VPN ve Cihaz Yönetimi** → Apple ID'ne dokun → **Güven**.
4. Ezber'i aç. 60 kelimelik "Günlük İngilizce" destesi hazır geliyor.

### Widget'ı ekle
Ana ekranda boş bir yere uzun bas → sol üstte **+** (veya **Düzenle → Widget Ekle**) → **Ezber** → küçük ya da orta boyu seç.
Kilit ekranı için: kilit ekranına uzun bas → **Özelleştir** → **Kilit Ekranı** → widget alanına **Ezber**'i ekle.

---

## 4) 7 günde bir yenileme

Ücretsiz Apple ID ile kurulan uygulamalar 7 gün sonra açılmaz. **Veriler silinmez**, sadece imzayı yenilemen gerekir:
telefonu bağla, Sideloadly'de aynı IPA ile tekrar **Start**. Kartların ve ilerlemen yerinde durur.
(Sideloadly'deki **Auto refresh** seçeneğini açarsan, bilgisayar ve telefon aynı Wi-Fi'dayken kendisi yeniler.)

---

## Widget çalışmıyorsa

Uygulamada gizli geliştirici menüsünü aç (aşağıya bak):
- ✅ **"Widget bağlantısı çalışıyor"** → her şey yolunda.
- ⚠️ (Gizli menüde) **"Widget veri paylaşımı kapalı"** → Uygulama yine sorunsuz çalışır, ama widget kartları göremez. Bu, ücretsiz hesapla imzalarken App Group izninin
  geçmediği anlamına gelir. Sideloadly'de **Advanced Options** altındaki ayarlarla bir kez daha dene. Olmazsa bana yaz, beraber başka bir yöntem deneriz.

---

## Uygulamanın kullanımı

- **Çalış:** Kartı görürsün → **Göster** (veya karta dokun) → "Bilemedim / Zorlandım / Bildim / Çok kolay".
  Butonların altında kartın bir dahaki sefere ne zaman geleceği yazar.
- **Desteler:** Yeni deste (İngilizce, Almanca, Japonca ...), kart ekleme, **"Türkçesini otomatik bul"** ile iPhone'un kendi çevirisi, **Toplu ekle** ile tek seferde onlarca kelime.
- **İstatistik:** Seri, günlük hedef, günde kaç yeni kelime gelsin, akşam hatırlatma bildirimi.

---

## Güncelleme yükleme (yeni sürüm geldiğinde)

1. GitHub'da repoya gir → **Add file → Upload files**.
2. Yeni zip'ten çıkan klasörün içindeki **App**, **Shared**, **Widget** klasörlerini ve **project.yml** dosyasını sürükle.
   Aynı isimli dosyaların üzerine yazılır, yeni dosyalar eklenir.
3. **Commit changes** → **Actions**'ta derleme biter → yeni **Ezber-ipa**'yı indir.
4. Sideloadly'de **aynı Apple ID** ile kur. Kartların ve serin silinmez.

## Gizli geliştirici menüsü

**Profil** ekranının en altındaki **"Ezber 1.x"** (sürüm numarası) yazısına **5 kez** dokun.
Widget bağlantı durumu ve sorun raporu orada çıkar (normal kullanıcılar görmez).
