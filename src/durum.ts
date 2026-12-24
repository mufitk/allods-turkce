export type Adim = "yedek" | "paket" | "oyun" | "uygula";
export type Hal = "bekliyor" | "suruyor" | "tamam" | "hata";
export interface Durum { adim: Adim; hal: Exclude<Hal, "bekliyor">; mesaj: string }
export interface AdimDurumu { adim: Adim; hal: Hal; mesaj: string }
export type Baslatici = "astrum" | "vk";
export interface Ayar { oyun_klasoru: string | null; baslatici: Baslatici | null; harfleri_koru: boolean; uyari_onaylandi: boolean }
export interface Bilgi { surum: string; sha256_kisa: string | null; oyun_klasoru: string | null; baslaticilar: Baslatici[] }

export const BASLANGIC: AdimDurumu[] = (["yedek", "paket", "oyun", "uygula"] as const).map((adim) => ({
  adim,
  hal: "bekliyor",
  mesaj: "",
}));

export function indirge(onceki: AdimDurumu[], d: Durum): AdimDurumu[] {
  return onceki.map((a) => (a.adim === d.adim ? { ...a, hal: d.hal, mesaj: d.mesaj } : a));
}
