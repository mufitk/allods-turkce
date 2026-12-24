import arka from "../varlik/arka.webp";

export type SahneHali = "bosta" | "calisiyor" | "hata";

const YILDIZLAR = [[180, 60], [420, 40], [905, 45], [1290, 370], [45, 330], [330, 160], [1010, 150], [1195, 300], [60, 640], [1300, 560]];

/** Astral arka plan ve çerçeve. Hareket yalnızca ışıkta: madalyon nabzı ve birkaç yıldız. */
export default function Sahne({ hal }: { hal: SahneHali }) {
  return (
    <div className="sahne" data-testid="sahne" data-hal={hal} aria-hidden="true">
      <img src={arka} alt="" draggable={false} />
      <i className="isik ust" />
      <i className="isik orta" />
      {YILDIZLAR.map(([x, y], i) => <i key={i} className="yildiz" style={{ left: x, top: y, animationDelay: `${i * -0.9}s` }} />)}
    </div>
  );
}
