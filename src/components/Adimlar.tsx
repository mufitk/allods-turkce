import type { Adim, AdimDurumu, Hal } from "../durum";

const AD: Record<Adim, string> = {
  yedek: "Orijinal dosyanın yedeği",
  paket: "Türkçe dil paketi",
  oyun: "Oyunun açılması",
  uygula: "Türkçenin uygulanması",
};
const HAL: Record<Hal, string> = { bekliyor: "sırada", suruyor: "sürüyor", tamam: "tamam", hata: "hata" };
const SIMGE: Record<Hal, string> = { bekliyor: "", suruyor: "", tamam: "M-5 0-1 4 6-5", hata: "M-4-4 4 4M4-4-4 4" };

export default function Adimlar({ adimlar }: { adimlar: AdimDurumu[] }) {
  return (
    <ol className="adimlar" aria-live="polite">
      {adimlar.map((a) => (
        <li key={a.adim} data-hal={a.hal}>
          <svg viewBox="-12 -12 24 24" role="img" aria-label={HAL[a.hal]}>
            <circle r="10" />
            <path d={SIMGE[a.hal]} />
          </svg>
          <div>
            <strong>{AD[a.adim]}</strong>
            {a.mesaj && a.hal !== "hata" && <span>{a.mesaj}</span>}
          </div>
        </li>
      ))}
    </ol>
  );
}
