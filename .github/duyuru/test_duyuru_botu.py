import unittest

import duyuru_botu as d


def olay(anahtar, baslik="Selam"):
    return {"platform": anahtar.split(":")[0], "anahtar": anahtar, "baslik": baslik, "link": "https://x"}


class Okuma(unittest.TestCase):
    def test_twitch(self):
        self.assertEqual(d.twitch_oku({"data": []}, "parthenious"), [])
        yanit = {"data": [{"id": "1", "type": "live", "title": "Selam"}]}
        self.assertEqual(d.twitch_oku(yanit, "parthenious"), [
            {"platform": "twitch", "anahtar": "twitch:1", "baslik": "Selam",
             "link": "https://twitch.tv/parthenious"}])

    def test_kick(self):
        kapali = {"data": [{"slug": "p", "stream_title": "x", "stream": {"is_live": False}}]}
        self.assertEqual(d.kick_oku(kapali, "p"), [])
        self.assertEqual(d.kick_oku({"data": []}, "p"), [])
        acik = {"data": [{"slug": "p", "stream_title": "Selam",
                          "stream": {"is_live": True, "start_time": "2027-01-01T10:00:00Z"}}]}
        self.assertEqual(d.kick_oku(acik, "p"), [
            {"platform": "kick", "anahtar": "kick:2027-01-01T10:00:00Z", "baslik": "Selam",
             "link": "https://kick.com/p"}])

    def test_youtube_eskiden_yeniye(self):
        xml = ('<feed xmlns="http://www.w3.org/2005/Atom" xmlns:yt="http://www.youtube.com/xml/schemas/2015">'
               '<entry><yt:videoId>yeni</yt:videoId><title>Yeni</title></entry>'
               '<entry><yt:videoId>eski</yt:videoId><title>Eski</title></entry></feed>')
        sonuc = d.youtube_oku(xml)
        self.assertEqual([o["anahtar"] for o in sonuc], ["youtube:eski", "youtube:yeni"])
        self.assertEqual(sonuc[0]["link"], "https://youtu.be/eski")


class Secim(unittest.TestCase):
    def test_kopup_acilan_yayin_duyurulmaz(self):
        self.assertEqual(d.sec([olay("twitch:2")], {"twitch:1": 1000.0}, 1600.0), ([], ["twitch:2"]))
        self.assertEqual(d.sec([olay("twitch:2")], {"twitch:1": 1000.0}, 2900.0), ([olay("twitch:2")], []))

    def test_suren_yayinin_zamani_tazelenir(self):
        self.assertEqual(d.sec([olay("kick:a")], {"kick:a": 1000.0}, 1300.0), ([], []))
        self.assertEqual(d.sec([olay("kick:a")], {"kick:a": 1000.0}, 1700.0), ([], ["kick:a"]))

    def test_baska_platform_engellenmez(self):
        self.assertEqual(d.sec([olay("kick:a")], {"twitch:1": 1000.0}, 1001.0), ([olay("kick:a")], []))

    def test_youtube_ilk_calisma(self):
        self.assertEqual(d.sec([olay("youtube:a"), olay("youtube:b")], {}, 0.0, True),
                         ([], ["youtube:a", "youtube:b", "youtube:ilk"]))
        self.assertEqual(d.sec([], {}, 0.0, True), ([], ["youtube:ilk"]))
        self.assertEqual(d.sec([], {}, 0.0, False), ([], []))
        self.assertEqual(d.sec([olay("youtube:c")], {"youtube:ilk": 0.0}, 9.0, True),
                         ([olay("youtube:c")], []))

    def test_kanal_degisirse_eski_videolar_yagmaz(self):
        videolar = [olay(f"youtube:{i}") for i in range(15)]
        gonder, sessiz = d.sec(videolar, {"youtube:ilk": 0.0}, 9.0, True)
        self.assertEqual((gonder, len(sessiz)), ([], 15))

    def test_budama_ilk_isaretini_korur(self):
        durum = {"youtube:ilk": 0.0, **{f"twitch:{i}": float(i + 1) for i in range(80)}}
        sonuc = d.buda(durum)
        self.assertIn("youtube:ilk", sonuc)
        self.assertIn("twitch:79", sonuc)
        self.assertNotIn("twitch:0", sonuc)


class Mesaj(unittest.TestCase):
    def test_etiket_atilmaz(self):
        self.assertEqual(d.mesaj(olay("twitch:1", "@everyone"))["allowed_mentions"], {"parse": []})

    def test_metinler(self):
        self.assertEqual(d.mesaj(olay("twitch:1", ""))["content"], "Yayındayım, beklerim:\nhttps://x")
        self.assertEqual(d.mesaj(olay("youtube:1", "A"))["content"], "Yeni video geldi: A\nhttps://x")
        self.assertEqual(d.mesaj(olay("elle:1", "B"))["content"], "Yeni paylaşım: B\nhttps://x")

    def test_elle_link_degilse_hata(self):
        with self.assertRaises(ValueError):
            d.elle_olay("tiktok videom", "")
        self.assertEqual(d.elle_olay(" https://vm.tiktok.com/a ", " B ")["link"], "https://vm.tiktok.com/a")


class Calisma(unittest.TestCase):
    """main(): gonderim ve durum kaydi."""

    def setUp(self):
        import os, tempfile
        from unittest import mock
        self.klasor = tempfile.TemporaryDirectory()
        self.yol = os.path.join(self.klasor.name, "gonderilen.json")
        ortam = {"DUYURU_WEBHOOK": "https://w", "ELLE_LINK": "https://tiktok.com/a"}
        self.ortam = mock.patch.dict(os.environ, ortam, clear=True)
        self.ortam.start()
        self.addCleanup(self.ortam.stop)
        self.addCleanup(self.klasor.cleanup)

    def test_basarisiz_gonderim_kaydedilmez(self):
        import os
        from unittest import mock
        with mock.patch.object(d, "indir", side_effect=OSError("kapali")):
            self.assertEqual(d.main(["", self.yol]), 1)
        self.assertFalse(os.path.exists(self.yol))

    def test_deneme_gondermez(self):
        import os
        from unittest import mock
        os.environ["DENEME"] = "1"
        with mock.patch.object(d, "indir") as indir:
            self.assertEqual(d.main(["", self.yol]), 0)
        indir.assert_not_called()
        self.assertFalse(os.path.exists(self.yol))


if __name__ == "__main__":
    unittest.main()
