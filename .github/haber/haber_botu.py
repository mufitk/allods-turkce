#!/usr/bin/env python3
"""Allods EU ve RU haberlerini Turkceye cevirip Discord'a gonderir (webhook).

Ortam degiskenleri:
  HABER_WEBHOOK  Discord webhook adresi (GitHub secret)
  DENEME         "1" ise gondermez, mesajlari yazdirir

Kullanim: haber_botu.py DURUM.json
Durum dosyasi gonderilmis haber adreslerini tutar. Ceviri ya da gonderim
basarisiz olursa haber listeye eklenmez, sonraki calismada yeniden denenir.
"""
import html
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from email.utils import parsedate_to_datetime

RU_AKIS = "https://allods.ru/newsrss.php?line=news"
EU_KOK = "https://allods.my.games"
EU_LISTE = EU_KOK + "/en/news"
CEVIRI = "https://api.mymemory.translated.net/get"
PARCA = 480          # MyMemory tek istekte en cok 500 bayt kabul eder
OZET_SINIRI = 600    # gunluk ceviri kotasi icin ozet kisaltilir
EN_COK = 5           # bir calismada gonderilecek en cok haber
ILK_CALISMA = 1      # ilk calismada kaynak basina gonderilecek haber


def indir(url: str, veri: bytes = None, basliklar: dict = None) -> str:
    istek = urllib.request.Request(url, data=veri, headers={"User-Agent": "allods-haber-botu", **(basliklar or {})})
    for bekle in (10, 30, None):
        try:
            with urllib.request.urlopen(istek, timeout=30) as yanit:
                return yanit.read().decode("utf-8", "replace")
        except OSError as e:
            kalici = isinstance(e, urllib.error.HTTPError) and e.code != 429 and e.code < 500
            # Gonderim (veri) tekrarlanmaz; ayni haber Discord'a iki kez dusebilir.
            if veri or kalici or bekle is None:
                raise
            time.sleep(bekle)


def duz_metin(s: str) -> str:
    s = re.sub(r"<[^>]+>", " ", s or "")
    return re.sub(r"\s+", " ", html.unescape(s)).strip()


def kisalt(s: str, sinir: int = OZET_SINIRI) -> str:
    if len(s) <= sinir:
        return s
    return s[:sinir].rsplit(" ", 1)[0] + "…"


def ru_haberleri(xml: str) -> list:
    sonuc = []
    for o in ET.fromstring(xml.encode("utf-8")).iter("item"):
        adres = (o.findtext("link") or "").strip()
        if not re.fullmatch(r"https://allods\.ru/news\.php\?article=\d+", adres):
            continue
        try:
            zaman = parsedate_to_datetime(o.findtext("pubDate")).strftime("%Y-%m-%d")
        except (TypeError, ValueError):
            zaman = ""
        sonuc.append({"kaynak": "RU", "dil": "ru", "adres": adres, "tarih": zaman,
                      "baslik": duz_metin(o.findtext("title")),
                      "ozet": kisalt(duz_metin(o.findtext("description")))})
    return sonuc


def eu_haberleri(sayfa: str) -> list:
    sonuc = []
    for satir in re.split(r'<div class="views-row views-row-\d+', sayfa)[1:]:
        baslik = re.search(r'views-field-title">.*?<a href="(/en/news/[\w/-]+)">(.*?)</a>', satir, re.S)
        if not baslik:
            continue
        tarih = re.search(r"(\d{2})\.(\d{2})\.(\d{4})", satir)
        ozet = re.search(r'views-field-body">\s*<div class="field-content">(.*?)</div>', satir, re.S)
        sonuc.append({"kaynak": "EU", "dil": "en", "adres": EU_KOK + baslik.group(1),
                      "tarih": "-".join(reversed(tarih.groups())) if tarih else "",
                      "baslik": duz_metin(baslik.group(2)),
                      "ozet": kisalt(duz_metin(ozet.group(1) if ozet else ""))})
    return sonuc


def parcalar(metin: str) -> list:
    sonuc, parca = [], ""
    for kelime in metin.split():
        aday = f"{parca} {kelime}".strip()
        if parca and len(aday.encode("utf-8")) > PARCA:
            sonuc.append(parca)
            parca = kelime
        else:
            parca = aday
    return sonuc + [parca] if parca else sonuc


def cevir(metin: str, dil: str) -> str:
    sonuc = []
    for parca in parcalar(metin):
        soru = urllib.parse.urlencode({"langpair": f"{dil}|tr", "q": parca})
        d = json.loads(indir(f"{CEVIRI}?{soru}"))
        ceviri = d.get("responseData", {}).get("translatedText") or ""
        if str(d.get("responseStatus")) != "200" or not ceviri or ceviri.startswith("MYMEMORY WARNING"):
            raise RuntimeError(f"ceviri alinamadi: {d.get('responseStatus')} {ceviri[:80]}")
        sonuc.append(html.unescape(ceviri))
    return " ".join(sonuc)


def mesaj(h: dict) -> dict:
    tarih = ".".join(reversed(h["tarih"].split("-"))) if h["tarih"] else ""
    return {"username": "Allods Haber", "allowed_mentions": {"parse": []}, "embeds": [{
        "title": cevir(h["baslik"], h["dil"])[:256],
        "url": h["adres"],
        "description": cevir(h["ozet"], h["dil"])[:4000] if h["ozet"] else "",
        "color": 0xC0392B if h["kaynak"] == "RU" else 0x2E86C1,
        "footer": {"text": f"Allods {h['kaynak']} • {tarih}".rstrip(" •")},
    }]}


def secilecekler(haberler: list, gonderilen: list) -> tuple:
    """(gonderilecekler, gonderilmis sayilacaklar). haberler her kaynakta yeniden eskiye siralidir."""
    if not gonderilen:
        yeni, eski = [], []
        for kaynak in ("EU", "RU"):
            liste = [h for h in haberler if h["kaynak"] == kaynak]
            yeni += liste[:ILK_CALISMA]
            eski += [h["adres"] for h in liste[ILK_CALISMA:]]
        return yeni, eski
    yeni = [h for h in haberler if h["adres"] not in gonderilen]
    yeni.reverse()
    yeni.sort(key=lambda h: h["tarih"])
    return yeni[:EN_COK], []


def main() -> int:
    durum_yolu = sys.argv[1]
    try:
        with open(durum_yolu, encoding="utf-8") as f:
            gonderilen = json.load(f)
    except FileNotFoundError:
        gonderilen = []

    haberler, hata, eksik = [], 0, False
    for ad, url, oku in (("EU", EU_LISTE, eu_haberleri), ("RU", RU_AKIS, ru_haberleri)):
        try:
            liste = oku(indir(url))
            if not liste:
                raise RuntimeError("hic haber bulunamadi, sayfa yapisi degismis olabilir")
            print(f"{ad}: {len(liste)} haber")
            haberler += liste
        except OSError as e:
            print(f"::warning::{ad} su an okunamadi, sonra denenecek: {e}")
            eksik = True
        except Exception as e:
            print(f"::error::{ad} okunamadi: {e}")
            hata, eksik = 1, True
    # Ilk calisma iki kaynak da okunmadan yapilmaz; yoksa eksik kaynak toptan gonderilir.
    if not gonderilen and eksik:
        return hata

    deneme = os.environ.get("DENEME") == "1"
    webhook = os.environ.get("HABER_WEBHOOK", "").strip()
    if not deneme and not webhook:
        print("::warning::HABER_WEBHOOK secret'i yok; haber gonderilmedi.")
        return hata

    yeni, eski = secilecekler(haberler, gonderilen)
    gonderilen += eski
    for h in yeni:
        try:
            govde = mesaj(h)
            if deneme:
                print(json.dumps(govde, ensure_ascii=False, indent=2))
            else:
                indir(webhook, json.dumps(govde).encode("utf-8"), {"Content-Type": "application/json"})
                time.sleep(2)
            gonderilen.append(h["adres"])
        except Exception as e:
            print(f"::warning::{h['adres']} gonderilemedi: {e}")
    print(f"{len(yeni)} yeni haber islendi")

    if not deneme:
        with open(durum_yolu, "w", encoding="utf-8") as f:
            json.dump(gonderilen[-200:], f, indent=1)
    return hata


if __name__ == "__main__":
    sys.exit(main())
