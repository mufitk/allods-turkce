import { invoke } from "@tauri-apps/api/core";
import { listen } from "@tauri-apps/api/event";
import { getCurrentWindow } from "@tauri-apps/api/window";
import { open } from "@tauri-apps/plugin-dialog";
import { useCallback, useEffect, useState } from "react";
import Ayarlar from "./components/Ayarlar";
import Haberler from "./components/Haberler";
import Sahne, { type SahneHali } from "./components/Sahne";
import Uyari from "./components/Uyari";
import { ADIM_ADI, BASLANGIC, indirge, type Ayar, type Bilgi, type Durum } from "./durum";
import "./stil.css";

const FERAGAT = "Topluluk projesidir, resmî bağı yoktur, ticari değildir.";

export default function App() {
  const [adimlar, setAdimlar] = useState(BASLANGIC);
  const [ayar, setAyar] = useState<Ayar | null>(null);
  const [bilgi, setBilgi] = useState<Bilgi | null>(null);
  const [suruyor, setSuruyor] = useState(false);
  const [hata, setHata] = useState<string | null>(null);
  const [not, setNot] = useState<string | null>(null);
  const [yeniSurum, setYeniSurum] = useState<string | null>(null);
  const [guncelleniyor, setGuncelleniyor] = useState(false);
  const [ayarAcik, setAyarAcik] = useState(false);
  const [ayarHata, setAyarHata] = useState<string | null>(null);

  const bilgiAl = useCallback(() => invoke<Bilgi>("bilgi").then(setBilgi).catch((e) => setHata(String(e))), []);

  useEffect(() => {
    const dinleme = listen<Durum>("durum", (e) => setAdimlar((o) => indirge(o, e.payload)));
    invoke<Ayar>("ayar_oku").then(setAyar).catch((e) => setHata(String(e)));
    invoke<string | null>("guncelleme_bak").then(setYeniSurum).catch(() => {});
    bilgiAl();
    return () => void dinleme.then((birak) => birak());
  }, [bilgiAl]);

  // Pencere küçültülünce hareket durur.
  useEffect(() => {
    const isle = () => document.documentElement.toggleAttribute("data-gizli", document.hidden);
    document.addEventListener("visibilitychange", isle);
    return () => document.removeEventListener("visibilitychange", isle);
  }, []);

  const degistir = async (yeni: Partial<Ayar>) => {
    if (!ayar) return;
    const a = { ...ayar, ...yeni };
    try {
      await invoke("ayar_yaz", { ayar: a });
      setAyar(a);
      setAyarHata(null);
      bilgiAl();
    } catch (e) {
      setAyarHata(String(e));
      if (!ayarAcik) setHata(String(e));
    }
  };

  const calistir = async (komut: "oyna" | "orijinale_don", bitti: string) => {
    setAdimlar(BASLANGIC);
    setHata(null);
    setNot(null);
    setSuruyor(true);
    try {
      await invoke(komut);
      setNot(bitti);
      // Oyun kapandı, orijinal dosya yerinde: işi biten araç kapanır. Hata olursa açık kalır.
      if (komut === "oyna") void getCurrentWindow().close();
    } catch (e) {
      setHata(String(e));
    }
    setSuruyor(false);
    bilgiAl();
  };

  const guncelle = async () => {
    setHata(null);
    setGuncelleniyor(true);
    setSuruyor(true);
    try {
      await invoke("guncelle_kur"); // başarılıysa araç kapanır, kurulum yenisini açar
    } catch (e) {
      setHata(`Güncellenemedi: ${e}`);
    }
    setSuruyor(false);
    setGuncelleniyor(false);
  };

  const klasorSec = async () => {
    const yol = await open({ directory: true, title: "Oyun klasörünü seç" });
    if (typeof yol === "string") degistir({ oyun_klasoru: yol });
  };

  const uyariAcik = ayar !== null && !ayar.uyari_onaylandi;
  const ortulu = uyariAcik || ayarAcik;
  const oynaniyor = suruyor && adimlar[3].hal === "tamam";
  const hal: SahneHali = hata ? "hata" : suruyor && !oynaniyor ? "calisiyor" : "bosta";
  const pencere = getCurrentWindow();

  const biten = adimlar.filter((a) => a.hal === "tamam").length;
  const oran = suruyor ? Math.max(biten / adimlar.length, 0.06) : 1;
  const sondan = [...adimlar].reverse();
  const simdiki = sondan.find((a) => a.hal === "suruyor") ?? sondan.find((a) => a.hal === "tamam");
  const adim = simdiki ? `${ADIM_ADI[simdiki.adim]}${simdiki.mesaj ? `: ${simdiki.mesaj}` : ""}` : "Hazırlanıyor";
  const cubuk = hata ? "İşlem tamamlanamadı" : guncelleniyor ? `Yeni sürüm ${yeniSurum} indiriliyor, araç birazdan yeniden açılacak` : oynaniyor ? "Türkçe uygulandı. Oyun kapanınca orijinal dosya geri konacak." : suruyor ? adim : not ?? (yeniSurum ? `Yeni sürüm ${yeniSurum} hazır, sağ üstten güncelle` : "Oyun başlatılmaya hazır");

  return (
    <main data-hal={hal} data-oyunda={oynaniyor || undefined} data-duragan={ayar?.hareket === false || undefined}>
      <Sahne hal={hal} />
      <div className="icerik" inert={ortulu} aria-hidden={ortulu || undefined}>
        <h1 className="gizli">TR Dil Yaması Aracı</h1>
        <div className="tut" data-tauri-drag-region />
        <nav>
          <button aria-label="Küçült" onClick={() => pencere.minimize()} />
          <button aria-label="Seçenekler" onClick={() => setAyarAcik(true)} disabled={suruyor} />
          <button aria-label="Kapat" onClick={() => pencere.close()} />
        </nav>
        {yeniSurum
          ? <button className="surum yeni" aria-label={`Güncelle: ${yeniSurum}`} title={`${yeniSurum} sürümüne güncelle`} onClick={guncelle} disabled={suruyor}>Güncelle</button>
          : <span className="surum"><b>TR</b> v{bilgi?.surum ?? "…"}</span>}
        <Haberler />
        {hata && <p role="alert" className="hata bildirim">{hata}</p>}
        <div className="cubuk"><i style={{ transform: `scaleX(${oran})` }} /><span role="status">{cubuk}</span></div>
        <button className="oyna" aria-label="Türkçe Oyna" onClick={() => calistir("oyna", "Oyun kapandı, orijinal dosya yerinde.")} disabled={suruyor || !ayar || uyariAcik}>
          <i /><b>{oynaniyor ? "OYUN AÇIK" : suruyor ? "HAZIRLANIYOR" : "TÜRKÇE OYNA"}</b>
        </button>
        <button className="don" onClick={() => calistir("orijinale_don", "Orijinal dosya yerinde.")} disabled={suruyor}>Orijinale Dön</button>
        <button className="ufak g" onClick={() => void invoke("gunlugu_ac").catch((e) => setHata(String(e)))}>Günlük</button>
        <button className="ufak k" onClick={klasorSec} disabled={suruyor}>Oyun Klasörü</button>
        <button className="ufak a" onClick={() => setAyarAcik(true)} disabled={suruyor}>Ayarlar</button>
        <footer>{FERAGAT}</footer>
      </div>
      {uyariAcik && <Uyari onayla={() => degistir({ uyari_onaylandi: true })} />}
      {ayarAcik && ayar && (
        <Ayarlar ayar={ayar} bilgi={bilgi} hata={ayarHata} degistir={degistir} klasorSec={klasorSec}
          gunlugeBak={() => void invoke("gunlugu_ac").catch((e) => setAyarHata(String(e)))}
          kapat={() => { setAyarAcik(false); setAyarHata(null); }} />
      )}
    </main>
  );
}
