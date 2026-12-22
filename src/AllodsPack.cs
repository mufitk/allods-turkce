using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using Microsoft.Win32.SafeHandles;

// Allods metin paketlerini (Texts*.pak) okur ve yazar.
// .pak bir zip dosyasidir; icindeki .loc girdileri zlib ile sikistirilmis metin tablolaridir.
public static class AllodsPack
{
    public const string En = "Bin/pack.eng_eu.loc", Ru = "Bin/pack.rus.loc", Single = "Bin/pack.loc", Tr = "Bin/pack.tr.loc";

    // ---------------------------------------------------------------- okuma
    static Dictionary<string, byte[]> Load(string pak)
    {
        var files = new Dictionary<string, byte[]>();
        using (var zip = ZipFile.OpenRead(pak))
            foreach (var entry in zip.Entries)
                using (var stream = entry.Open())
                using (var copy = new MemoryStream()) { stream.CopyTo(copy); files[entry.FullName] = copy.ToArray(); }
        return files;
    }

    static byte[] Unpack(byte[] data)
    {
        if (data[0] != 0x78) return data; // zlib degil
        using (var inflate = new DeflateStream(new MemoryStream(data, 2, data.Length - 2), CompressionMode.Decompress))
        using (var copy = new MemoryStream()) { inflate.CopyTo(copy); return copy.ToArray(); }
    }

    // Tablo: imza(8), sayi, [uzunluk, konum] ciftleri, surum(4), metin alani boyutu, metin alani (UTF-16).
    // Sayilar yeni pakette 8 bayt (wide), eski 32 bit pakette 4 bayttir.
    class Table
    {
        public byte[] Signature, Version, Prefix; public string[] Lines;

        public Table(byte[] raw, bool wide)
        {
            int size = wide ? 8 : 4;
            Func<int, int> number = at => wide ? checked((int)BitConverter.ToInt64(raw, at)) : BitConverter.ToInt32(raw, at);
            Signature = raw.Take(8).ToArray();
            int count = number(8) / 2, index = 8 + size, end = index + count * 2 * size, text = end + 4 + size;
            Version = raw.Skip(end).Take(4).ToArray();
            Prefix = raw.Skip(text).Take(16).ToArray();
            Lines = new string[count];
            for (int i = 0; i < count; i++)
            {
                int at = index + i * 2 * size, length = number(at);
                Lines[i] = length == 0 ? "" : Encoding.Unicode.GetString(raw, text + number(at + size), length * 2);
            }
        }

        public byte[] Save(string[] lines)
        {
            var area = new MemoryStream(); area.Write(Prefix, 0, Prefix.Length);
            var where = new Dictionary<string, long>(StringComparer.Ordinal) { { "", 0 } };
            foreach (string line in lines)
            {
                if (where.ContainsKey(line)) continue;
                where[line] = area.Length;
                byte[] bytes = Encoding.Unicode.GetBytes(line + "\0");
                area.Write(bytes, 0, bytes.Length);
                int pad = (int)(-area.Length & 7); area.Write(new byte[pad], 0, pad);
            }
            var result = new MemoryStream();
            using (var writer = new BinaryWriter(result))
            {
                writer.Write(Signature); writer.Write(lines.LongLength * 2);
                foreach (string line in lines) { writer.Write((long)line.Length); writer.Write(where[line]); }
                writer.Write(Version); writer.Write(area.Length); writer.Write(area.ToArray());
            }
            return result.ToArray();
        }
    }

    public static bool Has(string pak, string entry)
    {
        using (var zip = ZipFile.OpenRead(pak)) return zip.GetEntry(entry) != null;
    }

    public static string[] ReadLines(string pak, string entry, bool wide)
    {
        byte[] data; if (!Load(pak).TryGetValue(entry, out data)) throw new Exception(entry + " bulunamadi: " + pak);
        return new Table(Unpack(data), wide).Lines;
    }

    // Resmi pakette Rusca bolum gercekten Kiril harflidir; degistirilmis pakette orada baska bir dil durur.
    public static bool IsOfficial(string pak)
    {
        try
        {
            var lines = ReadLines(pak, Ru, true).Where(l => l.Length > 0 && HasWords(l)).Take(5000).ToArray();
            return lines.Length > 0 && lines.Count(l => l.Any(c => c >= '\u0400' && c <= '\u04FF')) > lines.Length / 2;
        }
        catch (Exception) { return false; }
    }
    // ---------------------------------------------------------------- yazma
    static readonly uint[] CrcTable = Enumerable.Range(0, 256).Select(n =>
        Enumerable.Range(0, 8).Aggregate((uint)n, (v, _) => (v >> 1) ^ ((v & 1) * 0xEDB88320u))).ToArray();

    static uint Crc(byte[] data) { uint v = ~0u; foreach (byte x in data) v = (v >> 8) ^ CrcTable[(byte)(v ^ x)]; return ~v; }

    static byte[] Pack(byte[] raw)
    {
        var result = new MemoryStream(); result.WriteByte(0x78); result.WriteByte(0x9C);
        using (var deflate = new DeflateStream(result, CompressionLevel.Optimal, true)) deflate.Write(raw, 0, raw.Length);
        uint low = 1, high = 0; foreach (byte x in raw) { low = (low + x) % 65521; high = (high + low) % 65521; }
        byte[] sum = BitConverter.GetBytes(high << 16 | low); Array.Reverse(sum); result.Write(sum, 0, 4);
        return result.ToArray();
    }

    // Oyun, girdilerin zip icinde sikistirilmadan durmasini bekler (.loc zaten zlib ile sikistirilmistir).
    static void SaveStored(string path, IEnumerable<KeyValuePair<string, byte[]>> files)
    {
        const uint DosDate = 0x3B59000A;
        var directory = new MemoryStream(); ushort count = 0;
        using (var output = new BinaryWriter(File.Create(path)))
        using (var index = new BinaryWriter(directory))
        {
            foreach (var file in files)
            {
                byte[] name = Encoding.UTF8.GetBytes(file.Key); uint start = (uint)output.BaseStream.Position;
                var common = new MemoryStream(); // iki baslikta ortak olan 26 bayt
                using (var c = new BinaryWriter(common))
                {
                    c.Write((ushort)20); c.Write((ushort)0); c.Write((ushort)0); c.Write(DosDate); c.Write(Crc(file.Value));
                    c.Write((uint)file.Value.Length); c.Write((uint)file.Value.Length); c.Write((ushort)name.Length); c.Write((ushort)0);
                }
                output.Write(0x04034B50); output.Write(common.ToArray()); output.Write(name); output.Write(file.Value);
                index.Write(0x02014B50); index.Write((ushort)20); index.Write(common.ToArray());
                index.Write(new byte[6]); index.Write(file.Key.EndsWith("/") ? 0x2010 : 0x2020); index.Write(start); index.Write(name); count++;
            }
            index.Flush(); uint at = (uint)output.BaseStream.Position;
            output.Write(directory.ToArray());
            output.Write(0x06054B50); output.Write(0); output.Write(count); output.Write(count);
            output.Write((uint)directory.Length); output.Write(at); output.Write((ushort)0);
        }
    }

    // ---------------------------------------------------------------- Turkce paket
    static readonly Regex LinkRe = new Regex(@"\b(?:href|id)\s*=\s*(?:""[^""]*""|'[^']*')", RegexOptions.Compiled);

    // Oyunun yazi tipinde ğ ş İ yok
    public static string GameLetters(string s) { return s.Replace('ğ', 'g').Replace('Ğ', 'G').Replace('ş', 's').Replace('Ş', 'S').Replace('İ', 'I'); }
    // true: ğ ş İ oldugu gibi yazilir (oyunun yazi tipi gosteriyorsa). false: eskisi gibi g s I. Anahtarlar her zaman GameLetters ile.
    public static bool KeepLetters = false;
    public static string Letters(string s) { return KeepLetters ? s : GameLetters(s); }

    // official: oyunun resmi paketi. source: tam Ingilizce metni iceren paket. Donus: official ile ayni sirada Ingilizce satirlar.
    // Iki paketin Ruscasi ayniysa satirlar dogrudan alinir; oyun guncellenmisse degismeyen Rusca satirlar eslestirilir.
    public static string[] English(string official, string source, out string[] russian)
    {
        string[] srcRu = ReadLines(source, Ru, true), srcEn = ReadLines(source, En, true);
        russian = ReadLines(official, Ru, true); string[] own = ReadLines(official, En, true);
        if (russian.SequenceEqual(srcRu)) return srcEn;
        var places = new Dictionary<string, List<int>>(StringComparer.Ordinal);
        for (int i = 0; i < srcRu.Length; i++)
        {
            List<int> list; if (!places.TryGetValue(srcRu[i], out list)) places[srcRu[i]] = list = new List<int>();
            list.Add(i);
        }
        int shift = 0; var result = new string[russian.Length];
        for (int i = 0; i < russian.Length; i++)
        {
            List<int> list; result[i] = own[i];
            if (!HasWords(russian[i]) || !places.TryGetValue(russian[i], out list)) continue;
            int wanted = i - shift, at = list.BinarySearch(wanted); // ayni metin birden cok yerdeyse en yakini
            if (at < 0) { at = ~at; if (at == list.Count || (at > 0 && wanted - list[at - 1] <= list[at] - wanted)) at--; }
            if (list.Count == 1) shift = i - list[0];
            if (srcEn[list[at]].Length > 0) result[i] = srcEn[list[at]];
        }
        return result;
    }

    static readonly Regex TagRe = new Regex("<[^>]*>", RegexOptions.Compiled);
    public static bool HasWords(string s) { return TagRe.Replace(s, "").Any(char.IsLetter); }

    // ---------------------------------------------------------------- ek ceviriler (veri\ek_ceviriler.txt)
    // Satir: ingilizce metnin parmak izi | Turkce metin. {1} {2}.. Ingilizce satirdaki etiketlerin sirasi, \n satir sonudur.
    public static string Fingerprint(string s)
    {
        using (var sha = System.Security.Cryptography.SHA256.Create())
            return BitConverter.ToString(sha.ComputeHash(Encoding.UTF8.GetBytes(s.Replace("\r", ""))), 0, 8).Replace("-", "");
    }

    // Etiketlerin her biri tam bir kez kullanilmadiysa null
    public static string Fill(string template, string english)
    {
        var tags = TagRe.Matches(english); var seen = new HashSet<int>(); bool bad = false;
        string text = template.Replace("\\n", english.Contains("\r\n") ? "\r\n" : "\n");
        text = Regex.Replace(text, @"\{(\d+)\}", m =>
        {
            int n = int.Parse(m.Groups[1].Value);
            if (n < 1 || n > tags.Count || !seen.Add(n)) { bad = true; return ""; }
            return tags[n - 1].Value;
        });
        return bad || seen.Count != tags.Count ? null : Letters(text);
    }

    // Resmi Turkcesi olmayan satirlara ek ceviriyi koyar. Etiketler Ingilizce satirdan geldigi icin sonuc dogrudan english'e yazilir.
    public static int AddOwn(string[] english, string[] turkish, string[] own)
    {
        var map = new Dictionary<string, string>(StringComparer.Ordinal); int used = 0;
        foreach (string line in own) { int at = line.IndexOf('|'); if (at == 16) map[line.Substring(0, 16)] = line.Substring(17); }
        for (int i = 0; i < english.Length; i++)
        {
            string template; if (english[i].Length == 0 || (i < turkish.Length && !string.IsNullOrEmpty(turkish[i]))) continue;
            if (!map.TryGetValue(Fingerprint(english[i]), out template)) continue;
            string text = Fill(template, english[i]); if (text != null) { english[i] = text; used++; }
        }
        return used;
    }

    // Rusca satira bagli ek ceviriler (HerasX'in yontemi gibi: Rusca metin degismedikce ceviri kalir, oyun guncellense de).
    // Satir: "R" + Rusca metnin parmak izi | Turkce. {1} {2}.. Rusca satirdaki etiketlerin sirasi. Ingilizceye bagli ceviriden once gelir.
    public static int AddOwnRussian(string[] english, string[] russian, string[] turkish, string[] own)
    {
        var map = new Dictionary<string, string>(StringComparer.Ordinal); int used = 0;
        foreach (string line in own) if (line.Length > 18 && line[0] == 'R' && line[17] == '|') map[line.Substring(1, 16)] = line.Substring(18);
        if (map.Count == 0) return 0;
        for (int i = 0; i < english.Length && i < russian.Length; i++)
        {
            // Resmi Turkce satir Ingilizcenin aynisiysa cevrilmemis sayilir.
            string template; bool official = i < turkish.Length && !string.IsNullOrEmpty(turkish[i]);
            if (russian[i].Length == 0 || (official && turkish[i] != english[i])) continue;
            if (!map.TryGetValue(Fingerprint(russian[i]), out template)) continue;
            string text = Fill(template, russian[i]); if (text != null) { english[i] = text; if (official) turkish[i] = ""; used++; }
        }
        return used;
    }

    // Resmi cevirinin yanlis satira kaydigi yerler. Anahtar: "!" + parmak izi(Ingilizce, Rusca, yanlis Turkce; hic cevrilmemisse bos)
    public static string WrongKey(string english, string russian, string turkish)
    {
        return "!" + Fingerprint(english + "\n" + russian + "\n" + GameLetters(turkish));
    }

    public static int FixWrong(string[] english, string[] russian, string[] turkish, string[] own)
    {
        var map = new Dictionary<string, string>(StringComparer.Ordinal); int used = 0;
        foreach (string line in own) if (line.Length > 18 && line[0] == '!' && line[17] == '|') map[line.Substring(0, 17)] = line.Substring(18);
        for (int i = 0; i < english.Length && i < turkish.Length && i < russian.Length; i++)
        {
            string template; if (english[i].Length == 0 || english[i].Length > 1500) continue;
            if (!map.TryGetValue(WrongKey(english[i], russian[i], turkish[i] ?? ""), out template)) continue;
            string text = Fill(template, english[i]); if (text != null) { turkish[i] = text; used++; }
        }
        return used;
    }

    // Oyunun okuyacagi paketi yazar: oyun Rusca bolumu okudugu icin Turkce oraya, Rusca ise Ingilizce bolume konur.
    // turkish[i] bos ise Ingilizce satir kalir. Eski surumdeki ic baglantilar (href/id) guncel satirdan alinir.
    public static string Build(string official, string[] english, string[] turkish, string outPak)
    {
        var files = Load(official); var table = new Table(Unpack(files[En]), true); int used = 0;
        var lines = english.Select((line, i) =>
        {
            string t = i < turkish.Length ? turkish[i] : null;
            if (string.IsNullOrEmpty(t)) return line;
            // Resmi Turkcede <html> sarmalayicisi dusmusse oyun etiketleri duz yazi gibi gosterir: Ingilizcedeki gibi sarilir
            if (line.StartsWith("<html>") && t.IndexOf("<html", StringComparison.OrdinalIgnoreCase) < 0) t = "<html>" + t + "</html>";
            var links = new Queue<string>(LinkRe.Matches(line).Cast<Match>().Select(m => m.Value));
            if (LinkRe.Matches(t).Count != links.Count) return line;
            used++; return Letters(LinkRe.Replace(t, m => links.Dequeue()));
        }).ToArray();
        files[En] = files[Ru]; files[Ru] = Pack(table.Save(lines));
        SaveStored(outPak, files);
        return used + " / " + lines.Length + " satir Turkce";
    }
}

// Bir dosyayi hangi programlarin actigini Windows'a sorar (NtQueryInformationFile, FileProcessIdsUsingFileInformation).
// Oyunun surecine dokunmaz.
public static class FileWatch
{
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern SafeFileHandle CreateFile(string path, uint access, FileShare share, IntPtr security, FileMode mode, uint flags, IntPtr template);
    [DllImport("ntdll.dll")]
    static extern uint NtQueryInformationFile(SafeFileHandle file, [Out] IntPtr[] status, [Out] IntPtr[] data, int bytes, int kind);

    const uint ReadAttributes = 0x80; const int ProcessIdsUsingFile = 47;

    // null: sorgu bu bilgisayarda calismiyor ya da dosya acilamadi
    public static int[] Users(string path)
    {
        using (var file = CreateFile(path, ReadAttributes, FileShare.ReadWrite | FileShare.Delete, IntPtr.Zero, FileMode.Open, 0, IntPtr.Zero))
        {
            var data = new IntPtr[1024];
            if (file.IsInvalid || NtQueryInformationFile(file, new IntPtr[2], data, data.Length * IntPtr.Size, ProcessIdsUsingFile) != 0) return null;
            int count = (int)(data[0].ToInt64() & 0xFFFFFFFF);
            return data.Skip(1).Take(count).Select(id => (int)id.ToInt64()).ToArray();
        }
    }
    public static bool UsedBy(string[] paths, int[] processes) { return paths.Any(p => { var u = Users(p); return u != null && u.Any(processes.Contains); }); }

    public static void Overwrite(string path, byte[] content)
    {
        using (var file = new FileStream(path, FileMode.Open, FileAccess.Write, FileShare.ReadWrite)) { file.SetLength(0); file.Write(content, 0, content.Length); }
    }
}