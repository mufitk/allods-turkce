export type Adim = "yedek" | "paket" | "oyun" | "uygula";
export type Hal = "bekliyor" | "suruyor" | "tamam" | "hata";
export interface Durum { adim: Adim; hal: Exclude<Hal, "bekliyor">; mesaj: string }
export interface AdimDurumu { adim: Adim; hal: Hal; mesaj: string }
export type Baslatici = "astrum" | "vk";
export interface Ayar { oyun_klasoru: string | null; baslatici: Baslatici | null; harfleri_koru: boolean; uyari_onaylandi: boolean; hareket: boolean }
export interface Bilgi { surum: string; sha256_kisa: string | null; oyun_klasoru: string | null; baslaticilar: Baslatici[] }

export interface Haber { baslik: string; ozet: string; tarih: string; adres: string }

export const ADIM_ADI: Record<Adim, string> = {
  yedek: "Orijinal dosyanın yedeği",
  paket: "Türkçe dil paketi",
  oyun: "Oyunun açılması",
  uygula: "Türkçenin uygulanması",
};

export const BASLANGIC: AdimDurumu[] = (["yedek", "paket", "oyun", "uygula"] as const).map((adim) => ({
  adim,
  hal: "bekliyor",
  mesaj: "",
}));

export function indirge(onceki: AdimDurumu[], d: Durum): AdimDurumu[] {
  return onceki.map((a) => (a.adim === d.adim ? { ...a, hal: d.hal, mesaj: d.mesaj } : a));
}
