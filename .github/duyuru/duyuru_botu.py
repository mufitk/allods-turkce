#!/usr/bin/env python3
"""Twitch/Kick yayinlarini ve yeni YouTube videolarini Discord'a duyurur (webhook).

Ortam degiskenleri:
  DUYURU_WEBHOOK                          Discord webhook adresi (GitHub secret)
  TWITCH_KULLANICI, TWITCH_CLIENT_ID, TWITCH_CLIENT_SECRET
  KICK_KULLANICI, KICK_CLIENT_ID, KICK_CLIENT_SECRET
  YOUTUBE_KANAL_ID                        "UC..." ile baslayan kanal kimligi
  ELLE_LINK, ELLE_BASLIK                  doluysa yalnizca bu paylasim duyurulur (TikTok icin)
  DENEME                                  "1" ise gondermez, mesajlari yazdirir

Ayari eksik platform atlanir. Kullanim: duyuru_botu.py DURUM.json
Durum dosyasi {anahtar: zaman} tutar; gonderilemeyen olay kaydedilmez.
"""
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET

ARA = 1800       # yayin kopup bu sureden once acilirsa yeniden duyurulmaz
TAZELE = 600     # suren yayinin "son goruldu" zamani bu aralikla yenilenir
TUTULAN = 50     # platform basina saklanan kayit (YouTube akisi 15 video verir)
EN_COK_VIDEO = 3  # bundan cok yeni video varsa kanal degismistir; duyurmadan kaydedilir
METIN = {"twitch": "Yayındayım, beklerim:", "kick": "Yayındayım, beklerim:",
         "youtube": "Yeni video geldi:", "elle": "Yeni paylaşım:"}
ATOM = "{http://www.w3.org/2005/Atom}"


def indir(url: str, veri: bytes = None, basliklar: dict = None) -> str:
    istek = urllib.request.Request(url, data=veri, headers={"User-Agent": "yayin-duyuru-botu", **(basliklar or {})})
    for bekle in (10, 30, None):
        try:
            with urllib.request.urlopen(istek, timeout=30) as yanit:
                return yanit.read().decode("utf-8", "replace")
        except OSError as e:
            kalici = isinstance(e, urllib.error.HTTPError) and e.code != 429 and e.code < 500
            # Gonderim (veri) tekrarlanmaz; ayni duyuru Discord'a iki kez dusebilir.
            if veri or kalici or bekle is None:
                raise
            time.sleep(bekle)


def twitch_oku(yanit: dict, kullanici: str) -> list:
    return [{"platform": "twitch", "anahtar": f"twitch:{y['id']}", "baslik": y.get("title", ""),
             "link": f"https://twitch.tv/{kullanici}"}
            for y in yanit["data"] if y.get("type") == "live"]


def kick_oku(yanit: dict, kullanici: str) -> list:
    sonuc = []
    for kanal in yanit["data"]:
        yayin = kanal.get("stream") or {}
        if yayin.get("is_live"):
            sonuc.append({"platform": "kick", "anahtar": f"kick:{yayin.get('start_time')}",
                          "baslik": kanal.get("stream_title", ""), "link": f"https://kick.com/{kullanici}"})
    return sonuc


def youtube_oku(xml: str) -> list:
    sonuc = []
    for giris in ET.fromstring(xml.encode("utf-8")).iter(f"{ATOM}entry"):
        kimlik = giris.findtext("{http://www.youtube.com/xml/schemas/2015}videoId")
        if kimlik:
            sonuc.append({"platform": "youtube", "anahtar": f"youtube:{kimlik}",
                          "baslik": giris.findtext(f"{ATOM}title") or "", "link": f"https://youtu.be/{kimlik}"})
    sonuc.reverse()
    return sonuc


def jeton(url: str, kimlik: str, gizli: str) -> str:
    veri = urllib.parse.urlencode({"grant_type": "client_credentials",
                                   "client_id": kimlik, "client_secret": gizli}).encode()
    return json.loads(indir(url, veri, {"Content-Type": "application/x-www-form-urlencoded"}))["access_token"]


def twitch_yokla(kullanici: str, kimlik: str, gizli: str) -> list:
    basliklar = {"Client-Id": kimlik,
                 "Authorization": f"Bearer {jeton('https://id.twitch.tv/oauth2/token', kimlik, gizli)}"}
    soru = urllib.parse.urlencode({"user_login": kullanici})
    return twitch_oku(json.loads(indir(f"https://api.twitch.tv/helix/streams?{soru}", basliklar=basliklar)), kullanici)


def kick_yokla(kullanici: str, kimlik: str, gizli: str) -> list:
    basliklar = {"Authorization": f"Bearer {jeton('https://id.kick.com/oauth/token', kimlik, gizli)}"}
    soru = urllib.parse.urlencode({"slug": kullanici})
    return kick_oku(json.loads(indir(f"https://api.kick.com/public/v1/channels?{soru}", basliklar=basliklar)), kullanici)


def sec(olaylar: list, durum: dict, simdi: float, youtube_okundu: bool = False) -> tuple:
    """(gonderilecek olaylar, gondermeden kaydedilecek anahtarlar)."""
    gonder, sessiz = [], []
    ilk_youtube = youtube_okundu and "youtube:ilk" not in durum
    for o in olaylar:
        anahtar, platform = o["anahtar"], o["platform"]
        canli = platform in ("twitch", "kick")
        if anahtar in durum:
            if canli and simdi - durum[anahtar] > TAZELE:
                sessiz.append(anahtar)
        elif platform == "youtube" and ilk_youtube:
            sessiz.append(anahtar)
        elif canli and any(k.startswith(platform + ":") and simdi - z < ARA for k, z in durum.items()):
            sessiz.append(anahtar)
        else:
            gonder.append(o)
    videolar = [o for o in gonder if o["platform"] == "youtube"]
    if len(videolar) > EN_COK_VIDEO:
        gonder = [o for o in gonder if o["platform"] != "youtube"]
        sessiz += [o["anahtar"] for o in videolar]
    if ilk_youtube:
        sessiz.append("youtube:ilk")
    return gonder, sessiz


def buda(durum: dict) -> dict:
    sonuc = {"youtube:ilk": durum["youtube:ilk"]} if "youtube:ilk" in durum else {}
    for platform in ("twitch", "kick", "youtube", "elle"):
        kayitlar = [(k, z) for k, z in durum.items() if k.startswith(platform + ":") and k != "youtube:ilk"]
        sonuc.update(sorted(kayitlar, key=lambda kz: kz[1])[-TUTULAN:])
    return sonuc


def mesaj(olay: dict) -> dict:
    ilk_satir = f"{METIN[olay['platform']]} {olay['baslik'][:256]}".strip()
    return {"username": "Yayın Duyuru", "allowed_mentions": {"parse": []},
            "content": f"{ilk_satir}\n{olay['link']}"}


def elle_olay(link: str, baslik: str) -> dict:
    link = link.strip()
    if not link.startswith("https://") or len(link.split()) != 1:
        raise ValueError("link https:// ile baslamali")
    return {"platform": "elle", "anahtar": f"elle:{link}", "baslik": baslik.strip(), "link": link}


def main(argv: list = None) -> int:
    sys.stdout.reconfigure(encoding="utf-8")  # Windows konsolunda onizleme icin
    durum_yolu = (argv or sys.argv)[1]
    al = lambda ad: os.environ.get(ad, "").strip()
    deneme = al("DENEME") == "1"
    webhook = al("DUYURU_WEBHOOK")
    if not deneme and not webhook:
        print("::warning::DUYURU_WEBHOOK secret'i yok; duyuru gonderilmedi.")
        return 0
    try:
        with open(durum_yolu, encoding="utf-8") as f:
            durum = json.load(f)
    except FileNotFoundError:
        durum = {}

    olaylar, hata, youtube_okundu = [], 0, False
    if al("ELLE_LINK"):
        try:
            gonder, sessiz = [elle_olay(al("ELLE_LINK"), al("ELLE_BASLIK"))], []
        except ValueError as e:
            print(f"::error::{e}")
            return 1
    else:
        for ad, yokla in (("TWITCH", twitch_yokla), ("KICK", kick_yokla)):
            ayar = [al(f"{ad}_KULLANICI"), al(f"{ad}_CLIENT_ID"), al(f"{ad}_CLIENT_SECRET")]
            if not all(ayar):
                print(f"{ad}: ayar eksik, atlandi")
                continue
            try:
                liste = yokla(*ayar)
                print(f"{ad}: {'yayinda' if liste else 'kapali'}")
                olaylar += liste
            except Exception as e:
                print(f"::error::{ad} okunamadi: {e}")
                hata = 1
        if al("YOUTUBE_KANAL_ID"):
            try:
                soru = urllib.parse.urlencode({"channel_id": al("YOUTUBE_KANAL_ID")})
                liste = youtube_oku(indir(f"https://www.youtube.com/feeds/videos.xml?{soru}"))
                print(f"YOUTUBE: {len(liste)} video")
                olaylar += liste
                youtube_okundu = True
            except Exception as e:
                print(f"::error::YOUTUBE okunamadi: {e}")
                hata = 1
        gonder, sessiz = sec(olaylar, durum, time.time(), youtube_okundu)

    def kaydet() -> None:
        if not deneme:
            with open(durum_yolu, "w", encoding="utf-8") as f:
                json.dump(buda(durum), f, indent=1)

    for anahtar in sessiz:
        durum[anahtar] = time.time()
    if sessiz:
        kaydet()
    for o in gonder:
        try:
            if deneme:
                print(json.dumps(mesaj(o), ensure_ascii=False, indent=2))
            else:
                indir(webhook, json.dumps(mesaj(o)).encode("utf-8"), {"Content-Type": "application/json"})
                durum[o["anahtar"]] = time.time()
                kaydet()
                time.sleep(2)
        except Exception as e:
            print(f"::error::{o['platform']} duyurusu gonderilemedi: {e}")
            hata = 1
    print(f"{len(gonder)} duyuru islendi")
    return hata


if __name__ == "__main__":
    sys.exit(main())
