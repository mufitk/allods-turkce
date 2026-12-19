"""Kalan Ingilizce satirlari bulur ve yeni cevirileri veri/ek_ceviriler.txt'ye ekler. Oyuna gitmez; yayinlayan kullanir.

  python3 -I tools/ceviri.py kalan KAYNAK.pak TR.pak CIKTI.jsonl [--en-fazla N]
      KAYNAK.pak: HerasX'in Texts_x64_source.pak'i, TR.pak: Turk istemcisinin Texts.pak'i (allodstrdistrib*/data/Packs/Texts.pak).
      Launcher'in Turkce yapamadigi satirlari, once kisa olanlar, CIKTI.jsonl'a yazar: {"iz", "en", "ru", "kalip"}.
      kalip: etiketler {1} {2}.. ile, satir sonlari \\n ile yazilmis Ingilizce. Ceviri de bu etiketleri birer kez kullanmali.
      Ayrica sozluk.tsv: Turk istemcisindeki Ingilizce -> Turkce ad karsiliklari (terim tutarliligi icin).
  python3 -I tools/ceviri.py ekle CEVIRI.jsonl
      Her satir {"iz", "kalip", "tr"}. Etiketleri tutanlar ek_ceviriler.txt'ye eklenir (oyun yazi tipi icin g/s/I'ya cevrilmez,
      launcher bunu kendisi yapar). Tutmayanlar ekrana yazilir.
Oyun metni bu depoya girmez: CIKTI.jsonl ve sozluk.tsv depoya konmaz.
"""
import hashlib, json, os, re, struct, sys, zipfile, zlib

KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EK = os.path.join(KOK, 'veri', 'ek_ceviriler.txt')
TAG = re.compile(r'<[^>]*>')
FORMAT = re.compile(r'^</?(html|p|br|header|body)\s*/?>$', re.I)
SORU = re.compile('stop searching for a group and go there immediately|are you ready to go there|are you ready to queue up')


def oku(pak, girdi):
    raw = zipfile.ZipFile(pak).read(girdi)
    if raw[0] == 0x78:
        raw = zlib.decompress(raw)
    n = lambda at: struct.unpack_from('<q', raw, at)[0]
    sayi = n(8) // 2; dizin = 16; son = dizin + sayi * 16; metin = son + 12
    return ['' if n(dizin + i * 16) == 0 else
            raw[metin + n(dizin + i * 16 + 8): metin + n(dizin + i * 16 + 8) + n(dizin + i * 16) * 2].decode('utf-16-le', 'replace')
            for i in range(sayi)]


def gercek(s): return any(c.isalpha() for c in TAG.sub('', s))
def iz(s): return hashlib.sha256(s.replace('\r', '').encode()).hexdigest()[:16].upper()
def sade(s): return re.sub(r'\s+', ' ', TAG.sub('', s).replace('\u2019', "'")).strip().lower()
def bicim(s): return sorted([t for t in TAG.findall(s) if not FORMAT.match(t)] + re.findall(r'\d+', s))


def kalip(en):
    sayac = [0]
    def yer(m): sayac[0] += 1; return '{%d}' % sayac[0]
    return TAG.sub(yer, en.replace('\r\n', '\n')).replace('\n', '\\n')


def ek_izler():
    izler = set()
    if os.path.exists(EK):
        for l in open(EK, encoding='utf-8-sig'):
            if len(l) > 17 and l[16] == '|': izler.add(l[:16])
    return izler


def kalan(kaynak, trpak, cikti, en_fazla):
    ru = oku(kaynak, 'Bin/pack.rus.loc'); en = oku(kaynak, 'Bin/pack.eng_eu.loc')
    tr = oku(trpak, 'Bin/pack.tr.loc'); te = oku(trpak, 'Bin/pack.eng_eu.loc')
    tam, gevsek = {}, {}
    for t, e in zip(tr, te):
        if e and gercek(t) and not t.lstrip().startswith('# placeholder'):
            tam.setdefault(e, t); gevsek.setdefault(sade(e), t)
    korunan = set(open(os.path.join(KOK, 'veri', 'korunan_adlar.txt'), encoding='utf-8-sig').read().splitlines())
    var = ek_izler(); goruldu = set(); liste = []
    for i, e in enumerate(en):
        if not e or not gercek(e) or len(e) > 1500: continue  # harfsiz Ingilizce: HerasX'te kaymis satir olabilir
        t = tam.get(e) or gevsek.get(sade(e))
        if t is not None and bicim(t) == bicim(e): continue
        s = TAG.sub('', e).strip().lower()
        if len(e) <= 400 and (s in korunan or s.startswith('rhythm:') or SORU.search(s)): continue
        k = iz(e)
        if k in var or k in goruldu: continue
        goruldu.add(k); liste.append({'iz': k, 'en': e, 'ru': ru[i], 'kalip': kalip(e)})
    liste.sort(key=lambda x: len(x['en']))
    with open(cikti, 'w', encoding='utf-8') as f:
        for x in liste[:en_fazla]: f.write(json.dumps(x, ensure_ascii=False) + '\n')
    with open(os.path.join(os.path.dirname(os.path.abspath(cikti)), 'sozluk.tsv'), 'w', encoding='utf-8') as f:
        for e, t in tam.items():
            if len(e) <= 40 and '<' not in e and '\n' not in e: f.write(e + '\t' + t + '\n')
    print('kalan satir: %d (yazilan %d, karakter %d)' % (len(liste), min(len(liste), en_fazla), sum(len(x['en']) for x in liste)))


def ekle(dosya):
    var = ek_izler(); yeni = []; hata = 0
    for l in open(dosya, encoding='utf-8'):
        if not l.strip(): continue
        x = json.loads(l); t = x['tr'].strip().replace('\r', '').replace('\n', '\\n')
        sayi = len(re.findall(r'\{\d+\}', x['kalip']))
        kul = re.findall(r'\{(\d+)\}', t)
        if sorted(kul) != sorted(str(n) for n in range(1, sayi + 1)) or '|' in t or not t:
            print('etiket tutmuyor:', x['iz'], x['kalip'][:60], '=>', t[:60]); hata += 1; continue
        if x['iz'] in var: continue
        var.add(x['iz']); yeni.append(x['iz'] + '|' + t)
    if yeni:
        icerik = open(EK, 'rb').read()
        ek = ('\r\n' if not icerik.endswith(b'\n') else '') + '\r\n'.join(yeni) + '\r\n'
        with open(EK, 'ab') as f: f.write(ek.encode('utf-8'))
    print('eklenen: %d, hatali: %d' % (len(yeni), hata))


if __name__ == '__main__':
    a = sys.argv[1:]
    if a[:1] == ['kalan'] and len(a) >= 4:
        kalan(a[1], a[2], a[3], int(a[a.index('--en-fazla') + 1]) if '--en-fazla' in a else 10 ** 9)
    elif a[:1] == ['ekle'] and len(a) == 2:
        ekle(a[1])
    else:
        print(__doc__)
