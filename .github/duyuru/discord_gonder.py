#!/usr/bin/env python3
"""Discord'a duyuru gonderir (webhook). Yalnizca GitHub Actions icin.

Ortam degiskenleri:
  DISCORD_WEBHOOK_URL  webhook adresi (GitHub secret)
  DISCORD_THREAD_ID    forum/konu kimligi (istege bagli; webhook o kanalin icindeki konuya yazar)
  DUYURU_DOSYA         gonderilecek mesajin JSON dosyasi (baslik, aciklama, alanlar, link, renk)
  DISCORD_ROLE_ID      etiketlenecek rolun kimligi (istege bagli, ornegin @allods)
  DENEME               "1" ise gondermez, yalnizca mesaji yazdirir
"""
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request


def main() -> int:
    with open(os.environ["DUYURU_DOSYA"], encoding="utf-8") as f:
        d = json.load(f)

    embed = {
        "title": d["baslik"][:256],
        "description": d.get("aciklama", "")[:4000],
        "color": int(d.get("renk", 0x2E86C1)),
        "fields": [
            {"name": a["ad"][:256], "value": (a["deger"] or "-")[:1024], "inline": bool(a.get("yan_yana"))}
            for a in d.get("alanlar", [])
            if a.get("deger")
        ][:25],
    }
    if d.get("link"):
        embed["url"] = d["link"]
    govde = {"username": d.get("gonderen", "Saygın Goblin"), "embeds": [embed],
             "allowed_mentions": {"parse": []}}
    rol = os.environ.get("DISCORD_ROLE_ID", "").strip()
    if rol.isdigit():
        govde["content"] = f"<@&{rol}>"
        govde["allowed_mentions"] = {"parse": [], "roles": [rol]}

    print(json.dumps(govde, ensure_ascii=False, indent=2))
    if os.environ.get("DENEME") == "1":
        print("Deneme modu: mesaj gonderilmedi.")
        return 0

    url = os.environ.get("DISCORD_WEBHOOK_URL", "").strip()
    if not url:
        print("::warning::DISCORD_WEBHOOK_URL secret'i yok; duyuru atlandi.")
        return 0
    konu = os.environ.get("DISCORD_THREAD_ID", "").strip()
    if konu:
        url += ("&" if "?" in url else "?") + urllib.parse.urlencode({"thread_id": konu})

    istek = urllib.request.Request(
        url, data=json.dumps(govde).encode("utf-8"), method="POST",
        headers={"Content-Type": "application/json", "User-Agent": "allods-duyuru (GitHub Actions)"})
    try:
        with urllib.request.urlopen(istek, timeout=20) as yanit:
            print(f"Discord yaniti: {yanit.status}")
    except urllib.error.HTTPError as e:
        print(f"::error::Discord hatasi {e.code}: {e.read().decode('utf-8', 'replace')[:500]}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
