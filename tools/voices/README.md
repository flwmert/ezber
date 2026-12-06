# Doğal sesler

`make_voices.py`, kurs içeriğindeki (`Shared/WordBank.swift`) her İngilizce kelime ve örnek cümleyi
açık kaynak [Kokoro](https://github.com/thewh1teagle/kokoro-onnx) modeliyle (Apache-2.0) seslendirir.
Telaffuz için sözlük tabanlı [misaki](https://pypi.org/project/misaki/) kullanılır.

- `Resources/Voices/en-US/` normal hız, `Resources/Voices/en-US-slow/` yavaş kayıt
- Dosya adı: `sha1(normalize(metin))[:16].m4a`. Uygulamadaki `VoiceBank.key` aynı hesabı yapar,
  derlemede `KeyCheck` testi ikisinin her metinde aynı sonucu verdiğini doğrular.
- GitHub Actions (`.github/workflows/build.yml`) eksik sesleri 8 parçaya bölerek paralel üretir,
  repoya kaydeder, sonra IPA'yı derler. Var olan sesler yeniden üretilmez.
- Ses ya da hız değiştirmek için `VARIANTS` sözlüğünü düzenle ve ilgili klasörü sil;
  bir sonraki derleme hepsini yeniden üretir.
