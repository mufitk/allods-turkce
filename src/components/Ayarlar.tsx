import type { Ayar, Baslatici, Bilgi } from "../durum";
import { RISK } from "./Uyari";

const AD: Record<Baslatici, string> = { vk: "VK Play", astrum: "Astrum Play" };

interface Props {
  ayar: Ayar;
  bilgi: Bilgi | null;
  hata: string | null;
  degistir: (a: Partial<Ayar>) => void;
  klasorSec: () => void;
  gunlugeBak: () => void;
  kapat: () => void;
}

export default function Ayarlar({ ayar, bilgi, hata, degistir, klasorSec, gunlugeBak, kapat }: Props) {
  const programlar = bilgi?.baslaticilar ?? [];
  const secili = ayar.baslatici ?? programlar[0];
  return (
    <div className="perde" onKeyDown={(e) => e.key === "Escape" && kapat()}>
      <section className="pano" role="dialog" aria-modal="true" aria-labelledby="ayar-baslik">
        <h2 id="ayar-baslik">Ayarlar</h2>
        <h3>Oyun klasörü</h3>
        <div className="satir">
          <span className="yol" title={bilgi?.oyun_klasoru ?? ""}>{bilgi?.oyun_klasoru ?? "Bulunamadı"}</span>
          <button autoFocus onClick={klasorSec}>Klasör seç</button>
        </div>
        {hata && <p role="alert" className="hata">{hata}</p>}
        <h3>Oyunu açan program</h3>
        <div className="satir secenek">
          {programlar.length === 0 && <span>VK Play ya da Astrum Play bulunamadı</span>}
          {programlar.map((b) => (
            <label key={b}><input type="radio" name="baslatici" checked={secili === b} onChange={() => degistir({ baslatici: b })} />{AD[b]}</label>
          ))}
        </div>
        <label className="satir secenek">
          <input type="checkbox" checked={ayar.harfleri_koru} onChange={(e) => degistir({ harfleri_koru: e.target.checked })} />
          Türkçe harfleri koru: ç, ğ, ı, İ, ö, ş, ü (oyunda bozuk görünebilir)
        </label>
        <label className="satir secenek">
          <input type="checkbox" checked={ayar.hareket} onChange={(e) => degistir({ hareket: e.target.checked })} />
          Hareketli arka plan
        </label>
        <p className="kucuk">Türkçe paket: {bilgi?.sha256_kisa ?? "ilk açılışta hazırlanır"}</p>
        <p className="kucuk">{RISK}</p>
        <div className="satir son"><button onClick={gunlugeBak}>Günlüğü aç</button><button className="ana" onClick={kapat}>Kapat</button></div>
      </section>
    </div>
  );
}
