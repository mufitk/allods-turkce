// Allods Trium: tek dosyalik kurulum ve baslatici.
// Indirilen AllodsTrium.exe'ye tiklaninca launcher %LOCALAPPDATA%\Allods Trium klasorune kurulur (yonetici izni gerekmez),
// masaustune ve Baslat menusune "Allods Trium" kisayolu konur ve launcher acilir.
// Kurulu klasordeki AllodsTrium.exe launcher'i dogrudan acar (konsol penceresi gorunmez). /kur: yalnizca kurar.
// Derleme: kurulum\Derle.ps1 (launcher dosyalari exe'nin icine zip olarak gomulur).
using System;
using System.Diagnostics;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Windows.Forms;

[assembly: AssemblyTitle("Allods Trium")]
[assembly: AssemblyProduct("Allods Trium")]
[assembly: AssemblyDescription("Allods Online icin Turkce / English / Russian baslatici (topluluk yamasi, resmi degildir)")]

static class AllodsTrium
{
    const string Ad = "Allods Trium";
    const string Exe = "AllodsTrium.exe";

    [STAThread]
    static int Main(string[] args)
    {
        try
        {
            string hedef = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), Ad);
            string ben = Path.GetFullPath(Assembly.GetExecutingAssembly().Location);
            bool kurulu = string.Equals(Path.GetDirectoryName(ben).TrimEnd('\\'), hedef.TrimEnd('\\'), StringComparison.OrdinalIgnoreCase)
                          && File.Exists(Path.Combine(hedef, @"src\Baslat.ps1"));
            if (!kurulu) Kur(hedef, ben);
            // /kur: yalnizca kur, launcher'i acma
            if (Array.Exists(args, a => a.Equals("/kur", StringComparison.OrdinalIgnoreCase))) return 0;
            return Baslat(hedef, args);
        }
        catch (Exception e)
        {
            MessageBox.Show("Allods Trium kurulamadi / acilamadi:\r\n\r\n" + e.Message, Ad, MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }

    // Gomulu zip'teki launcher dosyalarini hedefe yazar. Kullanicinin dosyalarina (cikti, yedek, addons-*) dokunulmaz:
    // zip'te yalnizca launcher'in kendi dosyalari vardir.
    static void Kur(string hedef, string ben)
    {
        Directory.CreateDirectory(hedef);
        using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream("paket.zip"))
        using (ZipArchive z = new ZipArchive(s, ZipArchiveMode.Read))
        {
            foreach (ZipArchiveEntry g in z.Entries)
            {
                if (string.IsNullOrEmpty(g.Name)) continue;
                string yol = Path.GetFullPath(Path.Combine(hedef, g.FullName.Replace('/', '\\')));
                if (!yol.StartsWith(hedef + "\\", StringComparison.OrdinalIgnoreCase)) throw new Exception("beklenmeyen dosya: " + g.FullName);
                Directory.CreateDirectory(Path.GetDirectoryName(yol));
                g.ExtractToFile(yol, true);
            }
        }
        foreach (string d in new[] { "addons-tr", "addons-en", "addons-ru" }) Directory.CreateDirectory(Path.Combine(hedef, d));
        string kopya = Path.Combine(hedef, Exe);
        File.Copy(ben, kopya, true);
        Kisayol(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), Ad + ".lnk"), kopya, hedef);
        string menu = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs), Ad);
        Directory.CreateDirectory(menu);
        Kisayol(Path.Combine(menu, Ad + ".lnk"), kopya, hedef);
    }

    static void Kisayol(string lnk, string hedefExe, string klasor)
    {
        try
        {
            Type t = Type.GetTypeFromProgID("WScript.Shell");
            dynamic kabuk = Activator.CreateInstance(t);
            dynamic k = kabuk.CreateShortcut(lnk);
            k.TargetPath = hedefExe; k.WorkingDirectory = klasor; k.IconLocation = hedefExe + ",0"; k.Description = Ad;
            k.Save();
        }
        catch { }
    }

    // Launcher'i gizli PowerShell ile acar. ATRIUM_EXE: launcher sorulari ve hatalari konsol yerine pencereyle gosterir.
    static int Baslat(string hedef, string[] args)
    {
        string betik = Path.Combine(hedef, @"src\Baslat.ps1");
        string ek = "";
        foreach (string a in args) ek += " \"" + a.Replace("\"", "") + "\"";
        ProcessStartInfo p = new ProcessStartInfo(
            Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), @"WindowsPowerShell\v1.0\powershell.exe"),
            "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + betik + "\"" + ek);
        p.UseShellExecute = false; p.CreateNoWindow = true; p.WorkingDirectory = hedef;
        p.EnvironmentVariables["ATRIUM_EXE"] = "1";
        Process.Start(p);
        return 0;
    }
}
