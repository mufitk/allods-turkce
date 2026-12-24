import { act, render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, expect, test, vi } from "vitest";
import App from "./App";
import { BASLANGIC, indirge, type Ayar, type Durum, type Haber } from "./durum";

const s = vi.hoisted(() => ({
  dinle: (_: unknown) => {},
  ayar: {} as Ayar,
  oyna: { bitir: () => {}, dus: (_: string) => {} },
  cagri: [] as [string, unknown][],
  haber: null as Haber[] | null,
  kapat: vi.fn(),
  yeni: null as string | null,
}));
vi.mock("@tauri-apps/api/event", () => ({
  listen: async (_: string, f: (e: { payload: unknown }) => void) => {
    s.dinle = (payload) => f({ payload });
    return () => {};
  },
}));
vi.mock("@tauri-apps/api/window", () => ({ getCurrentWindow: () => ({ minimize: vi.fn(), close: s.kapat }) }));
vi.mock("@tauri-apps/plugin-dialog", () => ({ open: async () => "D:\\Oyun" }));
vi.mock("@tauri-apps/api/core", () => ({
  invoke: (ad: string, a: { ayar: Ayar }) => {
    s.cagri.push([ad, a]);
    if (ad === "ayar_oku") return Promise.resolve(s.ayar);
    if (ad === "ayar_yaz") { s.ayar = a.ayar; return Promise.resolve(); }
    if (ad === "bilgi") return Promise.resolve({ surum: "0.1.0", sha256_kisa: "ab12cd34", oyun_klasoru: "C:\\Oyun", baslaticilar: ["vk", "astrum"] });
    if (ad === "guncelleme_bak") return Promise.resolve(s.yeni);
    if (ad === "guncelle_kur") return Promise.reject("bağlantı kurulamadı");
    if (ad === "haberler") return s.haber ? Promise.resolve(s.haber) : Promise.reject("ağ yok");
    if (ad === "oyna") return new Promise<void>((ok, no) => { s.oyna = { bitir: ok, dus: no }; });
    return Promise.resolve();
  },
}));

const yolla = (d: Durum) => act(() => s.dinle(d));
const dugme = (ad: string) => screen.getByRole("button", { name: ad });
async function ac(onayli = true) {
  s.ayar = { oyun_klasoru: null, baslatici: null, harfleri_koru: false, uyari_onaylandi: onayli, hareket: true };
  s.cagri = [];
  render(<App />);
  await screen.findByText(/0\.1\.0/);
}
const cagrildi = (ad: string) => s.cagri.some(([a]) => a === ad);
beforeEach(() => vi.clearAllMocks());

test("indirge yalnızca ilgili adımı değiştirir", () => {
  const y = indirge(BASLANGIC, { adim: "paket", hal: "tamam", mesaj: "hazır" });
  expect(y.map((a) => a.hal)).toEqual(["bekliyor", "tamam", "bekliyor", "bekliyor"]);
  expect(y[1].mesaj).toBe("hazır");
  expect(BASLANGIC.every((a) => a.hal === "bekliyor")).toBe(true);
});

test("feragatname ve sürüm görünür", async () => {
  await ac();
  expect(screen.getByText("Topluluk projesidir, resmî bağı yoktur, ticari değildir.")).toBeInTheDocument();
  expect(screen.getByText(/0\.1\.0/)).toBeInTheDocument();
  expect(document.body.textContent).not.toMatch(/allods/i);
});

test("iş sürerken düğmeler kapanır, bitince açılır", async () => {
  await ac();
  await userEvent.click(dugme("Türkçe Oyna"));
  expect(cagrildi("oyna")).toBe(true);
  yolla({ adim: "yedek", hal: "suruyor", mesaj: "denetleniyor" });
  expect(screen.getByRole("status")).toHaveTextContent("Orijinal dosyanın yedeği: denetleniyor");
  expect(dugme("Türkçe Oyna")).toBeDisabled();
  expect(dugme("Orijinale Dön")).toBeDisabled();
  expect(screen.getByTestId("sahne")).toHaveAttribute("data-hal", "calisiyor");
  await act(async () => s.oyna.bitir());
  expect(dugme("Türkçe Oyna")).toBeEnabled();
  expect(screen.getByTestId("sahne")).toHaveAttribute("data-hal", "bosta");
});

test("hata uyarı olarak görünür ve yeniden denenebilir", async () => {
  await ac();
  await userEvent.click(dugme("Türkçe Oyna"));
  await act(async () => s.oyna.dus("Texts.pak kullanılıyor"));
  expect(screen.getByRole("alert")).toHaveTextContent("Texts.pak kullanılıyor");
  expect(screen.getByTestId("sahne")).toHaveAttribute("data-hal", "hata");
  await userEvent.click(dugme("Türkçe Oyna"));
  expect(screen.queryByRole("alert")).toBeNull();
});

test("uyarı onaylanmadan oynanamaz", async () => {
  await ac(false);
  expect(screen.getByRole("dialog")).toHaveTextContent("hile koruması");
  expect(screen.queryByRole("button", { name: "Türkçe Oyna" })).toBeNull();
  await userEvent.click(dugme("Anladım, kabul ediyorum"));
  await waitFor(() => expect(screen.queryByRole("dialog")).toBeNull());
  expect(s.ayar.uyari_onaylandi).toBe(true);
  expect(dugme("Türkçe Oyna")).toBeEnabled();
});

test("ayarlar kaydedilir", async () => {
  await ac();
  await userEvent.click(dugme("Ayarlar"));
  expect(screen.getByText(/ab12cd34/)).toBeInTheDocument();
  await userEvent.click(screen.getByRole("checkbox", { name: /Türkçe harfleri koru/ }));
  await userEvent.click(screen.getByRole("radio", { name: "Astrum Play" }));
  await userEvent.click(dugme("Klasör seç"));
  await waitFor(() => expect(s.ayar).toMatchObject({ harfleri_koru: true, baslatici: "astrum", oyun_klasoru: "D:\\Oyun" }));
});

test("orijinale dönünce haber verilir", async () => {
  await ac();
  await userEvent.click(dugme("Orijinale Dön"));
  expect(cagrildi("orijinale_don")).toBe(true);
  expect(await screen.findByText("Orijinal dosya yerinde.")).toBeInTheDocument();
});

test("panelde Türkçe haberler durur ve tıklanınca sayfası açılır", async () => {
  s.haber = [{ baslik: "Yılbaşı kutlamaları!", ozet: "Yeni Yıl kapıda.", tarih: "20.12.2026", adres: "https://allods.ru/news.php?article=1" }];
  await ac();
  const haber = await screen.findByRole("button", { name: /Yılbaşı kutlamaları!/ });
  expect(haber).toHaveTextContent("Yeni Yıl kapıda.");
  expect(haber).toHaveTextContent("20.12.2026");
  await userEvent.click(haber);
  expect(s.cagri).toContainEqual(["haber_ac", { adres: "https://allods.ru/news.php?article=1" }]);
  s.haber = null;
});

test("haber alınamazsa oyun yine açılabilir", async () => {
  await ac();
  expect(await screen.findByText(/Haberler şu an alınamıyor/)).toBeInTheDocument();
  expect(screen.queryByRole("alert")).toBeNull();
  expect(dugme("Türkçe Oyna")).toBeEnabled();
});

test("arka plan hareketi açık gelir, ayarlardan kapatılır", async () => {
  await ac();
  expect(screen.getByRole("main")).not.toHaveAttribute("data-duragan");
  await userEvent.click(dugme("Ayarlar"));
  await userEvent.click(screen.getByRole("checkbox", { name: "Hareketli arka plan" }));
  await waitFor(() => expect(s.ayar.hareket).toBe(false));
  expect(screen.getByRole("main")).toHaveAttribute("data-duragan");
});

test("oyun açıkken arka plan duraklar", async () => {
  await ac();
  await userEvent.click(dugme("Türkçe Oyna"));
  expect(screen.getByRole("main")).not.toHaveAttribute("data-oyunda");
  yolla({ adim: "uygula", hal: "tamam", mesaj: "" });
  expect(screen.getByRole("main")).toHaveAttribute("data-oyunda");
  await act(async () => s.oyna.bitir());
  expect(screen.getByRole("main")).not.toHaveAttribute("data-oyunda");
});

test("oyun kapanıp dosya geri konunca başlatıcı kapanır, hatada açık kalır", async () => {
  await ac();
  await userEvent.click(dugme("Türkçe Oyna"));
  await act(async () => s.oyna.dus("Dosya geri konamadı"));
  expect(s.kapat).not.toHaveBeenCalled();
  await userEvent.click(dugme("Türkçe Oyna"));
  expect(s.kapat).not.toHaveBeenCalled();
  await act(async () => s.oyna.bitir());
  expect(s.kapat).toHaveBeenCalledOnce();
});

test("yeni sürüm varsa Güncelle düğmesi çıkar, olmazsa hata görünür", async () => {
  await ac();
  expect(screen.queryByRole("button", { name: /Güncelle/ })).toBeNull();
  document.body.innerHTML = "";
  s.yeni = "0.4.0";
  render(<App />);
  const g = await screen.findByRole("button", { name: "Güncelle: 0.4.0" });
  await userEvent.click(g);
  expect(cagrildi("guncelle_kur")).toBe(true);
  expect(await screen.findByRole("alert")).toHaveTextContent("bağlantı kurulamadı");
  s.yeni = null;
});
