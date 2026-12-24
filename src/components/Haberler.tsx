import { invoke } from "@tauri-apps/api/core";
import { useCallback, useEffect, useState } from "react";
import type { Haber } from "../durum";

/** Orta panel: oyunun güncel haberleri, Türkçe. */
export default function Haberler() {
  const [haberler, setHaberler] = useState<Haber[] | null>(null);
  const [hata, setHata] = useState(false);
  const al = useCallback(() => {
    setHata(false);
    invoke<Haber[]>("haberler").then(setHaberler).catch(() => setHata(true));
  }, []);
  useEffect(al, [al]);

  return (
    <section className="haberler" aria-labelledby="haber-baslik">
      <h2 id="haber-baslik">Güncel Haberler</h2>
      {haberler ? (
        <ul>
          {haberler.map((h) => (
            <li key={h.adres}>
              <button title="Haberin sayfasını aç" onClick={() => void invoke("haber_ac", { adres: h.adres }).catch(() => {})}>
                <time>{h.tarih}</time>
                <strong>{h.baslik}</strong>
                <span>{h.ozet}</span>
              </button>
            </li>
          ))}
        </ul>
      ) : hata ? (
        <p>Haberler şu an alınamıyor. <button onClick={al}>Yeniden dene</button></p>
      ) : (
        <p>Haberler alınıyor…</p>
      )}
    </section>
  );
}
