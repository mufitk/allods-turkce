#!/usr/bin/env python3
"""Yeni surum icin duyuru metnini hazirlar. Kullanim: hazirla.py ONCEKI_SHA SONRAKI_SHA CIKTI.json
ONCEKI_SHA bos ya da 0000... ise yalnizca SONRAKI_SHA'ya bakilir."""
import json
import re
import subprocess
import sys

NOT = ".github/duyuru/notlar.md"


def git(*a: str) -> str:
    return subprocess.run(["git", *a], capture_output=True, text=True, check=False).stdout


def surum(sha: str):
    try:
        return int(json.loads(git("show", f"{sha}:surum.json"))["surum"])
    except Exception:
        return None


def main() -> int:
    once, sonra, cikti = sys.argv[1], sys.argv[2], sys.argv[3]
    if set(once) <= {"0"}:
        once = ""
    yeni = surum(sonra)
    eski = surum(once) if once else None
    zorla = len(sys.argv) > 4 and sys.argv[4] == "zorla"
    if yeni is None or (not zorla and eski is not None and yeni <= eski):
        print(f"Surum artmadi ({eski} -> {yeni}); duyuru yok.")
        return 0

    notlar = git("show", f"{sonra}:{NOT}")
    notlar = re.sub(r"<!--.*?-->", "", notlar, flags=re.S).strip()
    oran = ""
    satirlar = []
    for s in notlar.splitlines():
        m = re.match(r"\s*oran\s*:\s*(.+)", s, re.I)
        if m:
            oran = m.group(1).strip()
        elif s.strip():
            satirlar.append(s.rstrip())

    not_degisti = bool(once) and bool(git("diff", "--name-only", once, sonra, "--", NOT).strip())
    if not (not_degisti and satirlar):
        aralik = f"{once}..{sonra}" if once else f"-1 {sonra}"
        basliklar = [b for b in git("log", "--no-merges", "--format=%s", *aralik.split()).splitlines()
                     if b.strip() and not b.lower().startswith("merge")]
        satirlar = [f"• {b}" for b in basliklar[:10]]

    sunucu = "https://github.com/mufitk/allods-turkce"
    duyuru = {
        "baslik": f"Allods Türkçe yama: sürüm {yeni} yayında",
        "aciklama": "Türkçe dil paketinin yeni sürümü çıktı. **Turkce Oyna.bat** ile oyunu açtığınızda "
                    "güncelleme kendiliğinden iner, ayrıca bir şey yapmanıza gerek yok.",
        "link": sunucu,
        "renk": 0xC0392B,
        "alanlar": [
            {"ad": "Sürüm", "deger": f"{eski} → {yeni}" if eski else str(yeni), "yan_yana": True},
            {"ad": "Türkçe oranı", "deger": oran, "yan_yana": True},
            {"ad": "Öne çıkanlar", "deger": "\n".join(satirlar)},
            {"ad": "İndirme", "deger": f"[GitHub sayfası]({sunucu})"},
        ],
    }
    with open(cikti, "w", encoding="utf-8") as f:
        json.dump(duyuru, f, ensure_ascii=False)
    print(f"Duyuru hazir: surum {yeni}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
