import type { CSSProperties } from "react";

export type SahneHali = "bosta" | "calisiyor" | "hata";

const GORSEL = import.meta.glob<string>("../varlik/*.webp", { eager: true, import: "default" });
const yol = (ad: string) => GORSEL[`../varlik/${ad}.webp`];

/** Görsel koordinatında (1344x756) bir katman; ekran yoğunluğuna göre keskin olanı seçilir. */
function Katman({ ad, x, y, en, className, style }: { ad: string; x: number; y: number; en: number; className?: string; style?: CSSProperties }) {
  return <img className={className} src={yol(ad)} srcSet={`${yol(ad)} 1x, ${yol(`${ad}@2x`)} 2x`} alt="" draggable={false} style={{ left: x, top: y, width: en, ...style }} />;
}

// [ad, x, y, en, salınım süresi, salınım payı]
const ALLODLAR: [string, number, number, number, number, number][] = [
  ["ada1", 1110, 310, 100, 7, 3], ["ada2", 1120, 470, 100, 9, 2.5], ["ada3", 90, 450, 150, 11, 2.5], ["ada4", 970, 140, 110, 13, 2],
];
const YILDIZLAR = [[180, 145], [420, 150], [905, 165], [1215, 300], [122, 240], [330, 160], [1080, 160], [1195, 440], [130, 620], [1210, 600], [560, 540], [1140, 660]];
const TOZLAR = [[128, 660], [165, 560], [205, 690], [225, 430], [1120, 690], [1150, 600], [1185, 690], [1220, 470], [660, 690], [1130, 300], [118, 380], [900, 690]];

/** Süslü çerçeve ve arkasındaki kesintisiz astral döngü. Hareketler yalnızca transform ve opacity kullanır. */
export default function Sahne({ hal }: { hal: SahneHali }) {
  return (
    <div className="sahne" data-testid="sahne" data-hal={hal} aria-hidden="true">
      <Katman ad="cerceve" x={70} y={0} en={1210} />
      <div className="gok">
        <div className="girdap"><img src={yol("girdap")} alt="" draggable={false} /></div>
        {ALLODLAR.map(([ad, x, y, en, sure, pay], i) => (
          <Katman key={ad} ad={ad} x={x} y={y} en={en} className="allod" style={{ animationDuration: `${sure}s`, animationDelay: `${i * -4.3}s`, "--pay": `${pay}px` } as CSSProperties} />
        ))}
        <Katman ad="gemi2" x={1090} y={170} en={120} className="gemi uzak" />
        <Katman ad="gemi1" x={130} y={250} en={120} className="gemi" />
        {YILDIZLAR.map(([x, y], i) => <i key={i} className="yildiz" style={{ left: x, top: y, animationDelay: `${i * -0.9}s` }} />)}
        {TOZLAR.map(([x, y], i) => <i key={i} className="toz" style={{ left: x, top: y, animationDuration: `${9 + (i % 5) * 2}s`, animationDelay: `${i * -3.7}s` }} />)}
      </div>
      <i className="isik ust" />
      <Katman ad="kure" x={491} y={4} en={352} className="kure" />
    </div>
  );
}
