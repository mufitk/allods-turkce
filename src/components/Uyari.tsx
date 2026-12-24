export const RISK =
  "Bu araç oyunun bir metin dosyasını değiştirir. Oyunda hile koruması vardır; buna izin verildiğine dair güvence yoktur. Kullanma sorumluluğu sana aittir.";

export default function Uyari({ onayla }: { onayla: () => void }) {
  return (
    <div className="perde">
      <section className="pano" role="dialog" aria-modal="true" aria-labelledby="uyari-baslik">
        <h2 id="uyari-baslik">Başlamadan önce</h2>
        <p>{RISK}</p>
        <p>Orijinal dosyanın yedeği her zaman alınır ve oyun kapanınca geri konur.</p>
        <button className="ana" autoFocus onClick={onayla}>Anladım, kabul ediyorum</button>
      </section>
    </div>
  );
}
