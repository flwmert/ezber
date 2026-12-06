#!/usr/bin/env python3
"""Ezber doğal ses üretici.

Kurs içeriğindeki (Shared/WordBank.swift) her İngilizce kelime ve örnek cümle için
açık kaynak Kokoro modeliyle (Apache-2.0, ücretsiz, sınırsız) doğal ses üretir:

    Resources/Voices/en-US/<anahtar>.m4a       normal hız
    Resources/Voices/en-US-slow/<anahtar>.m4a  yavaş (model kendisi yavaş okur, robotik uzatma yok)

Anahtar = sha1(normalize(metin))[:16]; uygulamadaki VoiceBank.key ile birebir aynıdır.
Var olan dosyalar atlanır, yalnızca eksikler üretilir; içerikten çıkan kelimelerin
sesleri silinir. Böylece kelime ekleyince sadece yeniler seslendirilir.

Kullanım:
    python make_voices.py --repo . --check                   # eksik sayısını yaz (bağımlılık gerekmez)
    python make_voices.py --repo . --models DIR              # eksikleri üret
    python make_voices.py --repo . --models DIR --shard 2/8 --dest out/   # GitHub Actions'ta paralel parça
    python make_voices.py --repo . --prune                   # içerikte olmayan sesleri sil
    python make_voices.py --repo . --models DIR --sample "apple" "I eat an apple." --out /tmp/x
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
import subprocess
import sys
import time
from pathlib import Path

# Klasör adı → (Kokoro sesi, konuşma hızı). Uygulama klasör adını aksan koduyla arar.
VARIANTS: dict[str, tuple[str, float]] = {
    "en-US": ("af_heart", 0.9),
    "en-US-slow": ("af_heart", 0.65),
}

# İçerik dosyası dışında uygulamanın seslendirdiği sabit cümleler
EXTRA_TEXTS = [
    "Hello! Let's learn some English today.",
]

# Swift ile Python anahtarlarının aynı çıktığını sınamak için uç örnekler (--dump-keys)
KEY_EDGE_CASES = [
    "Apple ",
    "  get   along  with ",
    "What\u2019s your name?",
    "\u201cHi,\u201d she said.",
    "Don\u2018t STOP",
]

SAMPLE_RATE = 24_000
BITRATE = "40k"


# MARK: - Metin

def normalize(text: str) -> str:
    """Uygulamadaki VoiceBank.normalize ile aynı kurallar."""
    for a, b in (("’", "'"), ("‘", "'"), ("“", '"'), ("”", '"')):
        text = text.replace(a, b)
    return " ".join(text.split()).lower()


def voice_key(text: str) -> str:
    return hashlib.sha1(normalize(text).encode("utf-8")).hexdigest()[:16]


def collect_texts(content: Path) -> dict[str, str]:
    """WordBank.swift içindeki üç tırnaklı bloklardan kelime ve örnek cümleleri toplar."""
    texts: dict[str, str] = {}
    inside = False
    words = sentences = 0
    for raw in content.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if '"""' in line:
            inside = not inside
            continue
        if not inside or not line or line[0] in "@#" or "|" not in line:
            continue
        parts = line.split("|")
        en = parts[0].strip()
        example = parts[3].strip() if len(parts) > 3 else ""
        if en and voice_key(en) not in texts:
            texts[voice_key(en)] = en
            words += 1
        if example and voice_key(example) not in texts:
            texts[voice_key(example)] = example
            sentences += 1
    for t in EXTRA_TEXTS:
        texts.setdefault(voice_key(t), t)
    print(f"İçerik: {words} kelime, {sentences} cümle, toplam {len(texts)} metin "
          f"({sum(len(t) for t in texts.values())} karakter)")
    return texts


def missing(texts: dict[str, str], root: Path) -> dict[str, list[str]]:
    return {
        variant: [k for k in texts if not (root / variant / f"{k}.m4a").exists()]
        for variant in VARIANTS
    }


# MARK: - Ses

class Synth:
    def __init__(self, models: Path):
        from kokoro_onnx import Kokoro

        # Önce Kokoro: pakette gelen espeak-ng kütüphanesini kaydeder, misaki'nin yedeği de onu kullanır
        self.kokoro = Kokoro(str(models / "kokoro-v1.0.onnx"), str(models / "voices-v1.0.bin"))
        from misaki import en, espeak

        # misaki: sözlük tabanlı telaffuz (kelime uygulaması için espeak'ten daha doğru)
        self.g2p = en.G2P(trf=False, british=False, fallback=espeak.EspeakFallback(british=False))

    @staticmethod
    def prepare(text: str) -> str:
        t = " ".join(text.split())
        # Tek kelime ve kalıplar noktayla biter: doğal, tamamlanmış (düşen) tonlama
        if t and t[-1] not in ".!?…":
            t += "."
        return t

    def phonemes(self, text: str) -> str | None:
        try:
            ps, _ = self.g2p(self.prepare(text))
        except Exception as e:  # nadir: misaki bir kelimede takılırsa espeak'e bırak
            print(f"  ! misaki hata ({text!r}): {e}")
            return None
        if not ps or "❓" in ps:
            return None
        return ps

    def render(self, text: str, voice: str, speed: float):
        ps = self.phonemes(text)
        if ps:
            audio, sr = self.kokoro.create(ps, voice=voice, speed=speed, is_phonemes=True)
        else:
            audio, sr = self.kokoro.create(self.prepare(text), voice=voice, speed=speed, lang="en-us")
        assert sr == SAMPLE_RATE, sr
        return polish(audio, sr)


def polish(audio, sr: int):
    """Sessizlikleri kırp, tıkırtısız giriş/çıkış, sabit ses seviyesi."""
    import numpy as np

    a = np.asarray(audio, dtype=np.float32).flatten()
    if a.size == 0:
        return a
    frame = int(sr * 0.01)
    n = max(1, a.size // frame)
    rms = np.sqrt(np.mean(a[: n * frame].reshape(n, frame) ** 2, axis=1) + 1e-12)
    loud = np.where(rms > max(rms.max() * 0.02, 1e-4))[0]
    if loud.size:
        start = max(0, (loud[0] - 2) * frame)
        end = min(a.size, (loud[-1] + 4) * frame)
        a = a[start:end]
    # Ses seviyesi: konuşulan kısmın RMS'i ≈ -19 dBFS, tepe en fazla -1 dBFS
    voiced = rms[rms > rms.max() * 0.1] if rms.size else rms
    level = float(np.sqrt(np.mean(voiced ** 2))) if voiced.size else 0.0
    if level > 0:
        a = a * (0.112 / level)
    peak = float(np.abs(a).max()) if a.size else 0.0
    if peak > 0.89:
        a = a * (0.89 / peak)
    fade_in, fade_out = int(sr * 0.004), int(sr * 0.012)
    if a.size > fade_in + fade_out:
        a[:fade_in] *= np.linspace(0, 1, fade_in, dtype=np.float32)
        a[-fade_out:] *= np.linspace(1, 0, fade_out, dtype=np.float32)
    pad_head = np.zeros(int(sr * 0.03), dtype=np.float32)
    pad_tail = np.zeros(int(sr * 0.08), dtype=np.float32)
    return np.concatenate([pad_head, a, pad_tail]).astype(np.float32)


def encode(audio, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".tmp.m4a")
    cmd = [
        "ffmpeg", "-nostdin", "-hide_banner", "-loglevel", "error", "-y",
        "-f", "f32le", "-ar", str(SAMPLE_RATE), "-ac", "1", "-i", "pipe:0",
        "-c:a", "aac", "-b:a", BITRATE, "-ar", str(SAMPLE_RATE), "-ac", "1",
        "-movflags", "+faststart", "-map_metadata", "-1", str(tmp),
    ]
    subprocess.run(cmd, input=audio.tobytes(), check=True)
    os.replace(tmp, path)


# MARK: - Komutlar

def plan(texts: dict[str, str], root: Path, shard: tuple[int, int] | None) -> list[tuple[str, str]]:
    """Üretilecek (klasör, anahtar) çiftleri; --shard verilirse yalnızca o parça."""
    todo = sorted((variant, k) for variant, keys in missing(texts, root).items() for k in keys)
    if shard:
        index, count = shard
        todo = [item for i, item in enumerate(todo) if i % count == index]
    return todo


def generate(texts: dict[str, str], todo: list[tuple[str, str]], dest: Path, models: Path,
             limit: int | None) -> int:
    if limit is not None:
        todo = todo[:limit]
    total = len(todo)
    print(f"Üretilecek: {total} dosya")
    if total == 0:
        return 0
    synth = Synth(models)
    done = failed = 0
    started = time.time()
    for variant, k in todo:
        voice, speed = VARIANTS[variant]
        text = texts[k]
        try:
            encode(synth.render(text, voice, speed), dest / variant / f"{k}.m4a")
            done += 1
        except Exception as e:
            failed += 1
            print(f"  ! {variant} {text!r}: {e}")
        n = done + failed
        if n % 50 == 0 or n == total:
            rate = n / max(1e-6, time.time() - started)
            print(f"  {n}/{total}  ({rate:.2f} dosya/sn, kalan ~{(total - n) / max(rate, 1e-6) / 60:.1f} dk)",
                  flush=True)
    print(f"Bitti: {done} dosya ({failed} hata), {time.time() - started:.0f} sn")
    return done


def prune(texts: dict[str, str], root: Path) -> int:
    removed = 0
    for variant in VARIANTS:
        d = root / variant
        if not d.is_dir():
            continue
        for f in d.glob("*.m4a"):
            if f.stem not in texts:
                f.unlink()
                removed += 1
        for f in d.glob("*.tmp.m4a"):
            f.unlink()
    if removed:
        print(f"İçerikte olmayan {removed} eski ses silindi")
    return removed


def parse_shard(value: str) -> tuple[int, int]:
    index, count = (int(x) for x in value.split("/"))
    if not (count >= 1 and 0 <= index < count):
        raise argparse.ArgumentTypeError("--shard biçimi: SIRA/TOPLAM, ör. 0/8")
    return index, count


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--repo", type=Path, default=Path("."))
    p.add_argument("--models", type=Path, help="kokoro-v1.0.onnx ve voices-v1.0.bin klasörü")
    p.add_argument("--check", action="store_true", help="yalnızca eksik dosya sayısını yaz")
    p.add_argument("--prune", action="store_true", help="içerikte olmayan sesleri sil ve çık")
    p.add_argument("--shard", type=parse_shard, help="yalnızca bu parçayı üret (SIRA/TOPLAM)")
    p.add_argument("--dest", type=Path, help="yeni dosyaların yazılacağı kök (varsayılan Resources/Voices)")
    p.add_argument("--limit", type=int, help="en fazla bu kadar dosya üret (deneme için)")
    p.add_argument("--dump-keys", type=Path, help="anahtar<TAB>metin listesini yaz (Swift testi için)")
    p.add_argument("--sample", nargs="+", help="verilen metinleri --out klasörüne seslendir")
    p.add_argument("--out", type=Path, help="--sample çıktısı")
    args = p.parse_args()

    repo = args.repo.resolve()
    root = repo / "Resources" / "Voices"

    if args.sample:
        if not args.models or not args.out:
            p.error("--sample için --models ve --out gerekli")
        synth = Synth(args.models)
        for i, text in enumerate(args.sample):
            for variant, (voice, speed) in VARIANTS.items():
                t0 = time.time()
                audio = synth.render(text, voice, speed)
                path = args.out / f"{i:02d}-{variant}.m4a"
                encode(audio, path)
                print(f"{path.name}: {text!r} {len(audio) / SAMPLE_RATE:.2f} sn ses, {time.time() - t0:.2f} sn sürdü")
        return 0

    texts = collect_texts(repo / "Shared" / "WordBank.swift")

    if args.dump_keys:
        rows = [(k, t) for k, t in texts.items()] + [(voice_key(t), t) for t in KEY_EDGE_CASES]
        args.dump_keys.write_text("".join(f"{k}\t{t}\n" for k, t in rows), encoding="utf-8")
        print(f"{len(rows)} anahtar yazıldı: {args.dump_keys}")
        return 0

    if args.check:
        todo = missing(texts, root)
        count = sum(len(v) for v in todo.values())
        for variant, keys in todo.items():
            print(f"{variant}: {len(keys)} eksik")
        stale = sum(1 for v in VARIANTS if (root / v).is_dir()
                    for f in (root / v).glob("*.m4a") if f.stem not in texts)
        shards = max(1, min(8, math.ceil(count / 360)))
        print(f"missing={count} stale={stale} shards={shards}")
        out = os.environ.get("GITHUB_OUTPUT")
        if out:
            with open(out, "a") as fh:
                fh.write(f"missing={count}\nstale={stale}\nshard_count={shards}\n"
                         f"shards={json.dumps(list(range(shards)))}\n")
        return 0

    if args.prune:
        prune(texts, root)
        return 0

    if not args.models:
        p.error("--models gerekli")
    todo = plan(texts, root, args.shard)
    generate(texts, todo, args.dest or root, args.models, args.limit)
    return 0


if __name__ == "__main__":
    sys.exit(main())
