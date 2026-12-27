// Instalador da Central do PC: um .exe só, com o app inteiro dentro. Instala, atualiza e desinstala; não baixa nada.
// O padrão é Arquivos de Programas, para todos os usuários: aí o Windows pede a permissão de administrador. Numa pasta comum, instala só para
// o usuário atual, sem pedir nada. A janela nunca roda como administrador: quem faz a cópia é um segundo processo, o ajudante.
// Antes de instalar, confere se o PC tem o que o app precisa e religa o que estiver desligado. O visual (Tema, Botao, Rotulo) é o mesmo do app: vem de src\visual\tema.ps1.
using System; using System.Collections.Generic; using System.Diagnostics; using System.Drawing; using System.IO; using System.IO.Compression; using System.IO.Pipes; using System.Linq;
using System.Management; using System.Reflection; using System.Runtime.InteropServices; using System.Runtime.InteropServices.ComTypes; using System.Security.Principal; using System.Text; using System.Threading; using System.Windows.Forms;
using Microsoft.Win32;

namespace CentralDoPC {

// ---------------------------------------------------------------- Atalhos do Windows
[ComImport, Guid("00021401-0000-0000-C000-000000000046")] class LigacaoDoWindows { }
[ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("000214F9-0000-0000-C000-000000000046")]
interface ILigacao {
    void GetPath([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder s, int n, IntPtr d, int f);
    void GetIDList(out IntPtr p); void SetIDList(IntPtr p);
    void GetDescription([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder s, int n); void SetDescription([MarshalAs(UnmanagedType.LPWStr)] string s);
    void GetWorkingDirectory([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder s, int n); void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)] string s);
    void GetArguments([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder s, int n); void SetArguments([MarshalAs(UnmanagedType.LPWStr)] string s);
    void GetHotkey(out short h); void SetHotkey(short h);
    void GetShowCmd(out int c); void SetShowCmd(int c);
    void GetIconLocation([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder s, int n, out int i); void SetIconLocation([MarshalAs(UnmanagedType.LPWStr)] string s, int i);
    void SetRelativePath([MarshalAs(UnmanagedType.LPWStr)] string s, int r); void Resolve(IntPtr h, int f); void SetPath([MarshalAs(UnmanagedType.LPWStr)] string s);
}
static class Atalho {
    public static void Criar(string onde, string alvo, string argumentos, string icone) {
        var l = (ILigacao)new LigacaoDoWindows();
        l.SetPath(alvo); l.SetArguments(argumentos); l.SetIconLocation(icone, 0); l.SetShowCmd(7); l.SetDescription("Análise, otimização, limpeza e drivers do PC");
        l.SetWorkingDirectory(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile));
        Directory.CreateDirectory(Path.GetDirectoryName(onde)); ((IPersistFile)l).Save(onde, true);
    }
    // Só é nosso se abre o app desta pasta; um atalho com o mesmo nome para outro lugar não é tocado.
    public static bool Nosso(string onde) {
        if (!File.Exists(onde)) return false;
        try { var l = (ILigacao)new LigacaoDoWindows(); ((IPersistFile)l).Load(onde, 0); var s = new StringBuilder(2048); l.GetArguments(s, s.Capacity); return s.ToString().IndexOf(Motor.Script, StringComparison.OrdinalIgnoreCase) >= 0; }
        catch { return false; }
    }
}

// ---------------------------------------------------------------- O trabalho em si, sem janela
static class Motor {
    public const string Nome = "Central do PC", Removedor = "Desinstalar.exe";
    static string destino;
    public static string Destino { get { return destino; } set { destino = Path.GetFullPath(value).TrimEnd('\\'); } }
    public static bool Todos;     // instalado para todos os usuários (precisa de administrador) ou só para este
    public static bool Simular;   // testes: faz o caminho do administrador sem pedir a permissão e sem sair das pastas de mentira
    public static string OutraMesa, OutroMenu;   // testes
    static string Pasta(Environment.SpecialFolder p) { return Environment.GetFolderPath(p); }
    static string Mesa { get { return OutraMesa ?? Pasta(Todos ? Environment.SpecialFolder.CommonDesktopDirectory : Environment.SpecialFolder.DesktopDirectory); } }
    static string Menu { get { return OutroMenu ?? Pasta(Todos ? Environment.SpecialFolder.CommonPrograms : Environment.SpecialFolder.Programs); } }
    static RegistryKey Raiz { get { return Todos && !Simular ? RegistryKey.OpenBaseKey(RegistryHive.LocalMachine, RegistryView.Registry64) : Registry.CurrentUser; } }
    public static bool SouAdmin { get { using (var eu = WindowsIdentity.GetCurrent()) return new WindowsPrincipal(eu).IsInRole(WindowsBuiltInRole.Administrator); } }
    public static bool PedePermissao { get { return Todos && (Simular || !SouAdmin); } }
    public static string Chave = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\CentralDoPC";
    public static string Script { get { return Destino + @"\CentralDoPC.ps1"; } }
    public static string AtalhoMesa { get { return Path.Combine(Mesa, Nome + ".lnk"); } }
    public static string AtalhoMenu { get { return Path.Combine(Menu, Nome + ".lnk"); } }
    static string Lista { get { return Destino + @"\instalado.txt"; } }   // tudo o que o instalador copiou; só isso é apagado depois
    public static string PowerShell { get { return Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe"); } }
    static string Argumentos { get { return "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File \"" + Script + "\""; } }
    public static Version Versao { get { return Assembly.GetExecutingAssembly().GetName().Version; } }
    public static bool Instalado { get { return File.Exists(Lista); } }
    public static Version VersaoInstalada {
        get { try { using (var k = Raiz.OpenSubKey(Chave)) return new Version((string)k.GetValue("DisplayVersion")); } catch { return null; } }
    }
    public static string Curta(Version v) { return v.Major + "." + v.Minor; }

    // Caminho de um arquivo do app, ou null se apontar para fora da pasta dele.
    static string Dentro(string relativo) {
        try {
            if (relativo.Trim() == "" || Path.IsPathRooted(relativo)) return null;
            string c = Path.GetFullPath(Path.Combine(Destino, relativo));
            return c.StartsWith(Destino + "\\", StringComparison.OrdinalIgnoreCase) ? c : null;
        } catch { return null; }
    }
    static List<string> Copiados() { return Instalado ? File.ReadAllLines(Lista).Where(r => Dentro(r) != null).ToList() : new List<string>(); }

    public static bool AppAberto() {
        using (var b = new ManagementObjectSearcher("SELECT CommandLine FROM Win32_Process WHERE Name='powershell.exe'"))
            foreach (ManagementObject p in b.Get()) { var c = p["CommandLine"] as string; if (c != null && c.IndexOf(Script, StringComparison.OrdinalIgnoreCase) >= 0) return true; }
        return false;
    }
    static void ConferirFechado() { if (AppAberto()) throw new InvalidOperationException("A Central do PC está aberta. Feche o app e tente de novo."); }

    // A pasta em que o app já está, segundo o próprio Windows; null se não estiver instalado.
    public static string OndeEsta() {
        foreach (bool todos in new[] { false, true }) {
            Todos = todos || Simular;
            try { using (var k = Raiz.OpenSubKey(Chave)) { var p = (string)k.GetValue("InstallLocation"); if (File.Exists(Path.Combine(p, "instalado.txt"))) return p; } } catch { }
        }
        Todos = Simular; return null;
    }
    // Arquivos de Programas e qualquer outra pasta em que este usuário não consegue gravar.
    public static bool PrecisaAdmin(string p) {
        if (Simular) return true;
        p = Path.GetFullPath(p.Trim()) + "\\";
        foreach (var x in new[] { Environment.SpecialFolder.ProgramFiles, Environment.SpecialFolder.ProgramFilesX86 }) if (p.StartsWith(Pasta(x) + "\\", StringComparison.OrdinalIgnoreCase)) return true;
        string perto = p; while (perto != null && !Directory.Exists(perto)) perto = Path.GetDirectoryName(perto);
        if (perto == null) return false;
        try { using (File.Create(Path.Combine(perto, "teste_" + Guid.NewGuid().ToString("N") + ".tmp"), 1, FileOptions.DeleteOnClose)) return false; } catch { return true; }
    }
    public static void Escolher(string pasta) { Destino = pasta; Todos = PrecisaAdmin(pasta); }
    static void ConferirPermissao() { if (Todos && !Simular && !SouAdmin) throw new InvalidOperationException("Para mexer em " + Destino + " é preciso permissão de administrador."); }
    // Diz por que a pasta não serve, ou null se estiver tudo certo.
    public static string ProblemaNaPasta(string texto) {
        string p;
        try { p = Path.GetFullPath(texto.Trim()).TrimEnd('\\'); } catch { return "Este caminho não é válido."; }
        if (System.Text.RegularExpressions.Regex.IsMatch(texto.Trim(), @"^[A-Za-z]:[\\.]*$")) return "Escolha uma pasta dentro do disco, não o disco inteiro.";
        if (texto.Trim().Length < 3 || texto.Trim()[1] != ':' || texto.Trim()[2] != '\\') return "Escreva o caminho completo, começando pelo disco. Por exemplo: D:\\Programas\\CentralDoPC";
        if (p.Length > 140) return "Este caminho é comprido demais para o Windows. Escolha um mais curto.";
        if (p.StartsWith(Environment.GetFolderPath(Environment.SpecialFolder.Windows) + "\\", StringComparison.OrdinalIgnoreCase)) return "Não dá para instalar dentro da pasta do Windows.";
        if ((p + "\\").StartsWith(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyDocuments), "CentralDoPC") + "\\", StringComparison.OrdinalIgnoreCase)) return "Esta pasta é onde o app guarda os logs e o backup. Escolha outra.";
        var disco = new DriveInfo(Path.GetPathRoot(p)); if (!disco.IsReady) return "O disco " + disco.Name.TrimEnd('\\') + " não está disponível.";
        if (disco.AvailableFreeSpace < 5 << 20) return "O disco " + disco.Name.TrimEnd('\\') + " está cheio.";
        if (File.Exists(p)) return "Já existe um arquivo com este nome.";
        try { if (Directory.Exists(p) && !File.Exists(p + "\\instalado.txt") && Directory.EnumerateFileSystemEntries(p).Any()) return "Esta pasta já tem outros arquivos. Escolha uma vazia ou uma nova."; } catch { return "Não consigo abrir esta pasta."; }
        return null;
    }

    static void TirarPastasVazias() {
        if (!Directory.Exists(Destino)) return;
        foreach (var p in Directory.GetDirectories(Destino, "*", SearchOption.AllDirectories).OrderByDescending(x => x.Length))
            if (!Directory.EnumerateFileSystemEntries(p).Any()) Directory.Delete(p);
    }

    public static void Instalar(bool noMenu, bool naMesa, Action<double, string> passo) {
        string ruim = ProblemaNaPasta(Destino); if (ruim != null) throw new InvalidOperationException(ruim);
        ConferirPermissao(); ConferirFechado();
        var antes = Copiados();
        using (var z = new ZipArchive(Assembly.GetExecutingAssembly().GetManifestResourceStream("app.zip"), ZipArchiveMode.Read)) {
            var novos = z.Entries.Select(e => e.FullName.Replace('/', '\\')).ToList(); novos.Add(Removedor);
            if (novos.Any(r => Dentro(r) == null)) throw new InvalidDataException("O instalador está corrompido. Baixe de novo.");
            Directory.CreateDirectory(Destino);
            // A lista é gravada antes de copiar: se algo parar no meio, dá para instalar de novo ou desinstalar.
            File.WriteAllLines(Lista, novos.Union(antes, StringComparer.OrdinalIgnoreCase));
            int n = 0;
            foreach (var e in z.Entries) {
                passo(++n / (double)novos.Count, "Copiando " + e.Name);
                string para = Dentro(e.FullName.Replace('/', '\\')); Directory.CreateDirectory(Path.GetDirectoryName(para));
                using (var de = e.Open()) using (var f = File.Create(para)) de.CopyTo(f);
            }
            string eu = Application.ExecutablePath, removedor = Dentro(Removedor);
            if (!eu.Equals(removedor, StringComparison.OrdinalIgnoreCase)) File.WriteAllBytes(removedor, File.ReadAllBytes(eu));
            foreach (var velho in antes.Except(novos, StringComparer.OrdinalIgnoreCase)) File.Delete(Dentro(velho));   // arquivos que a versão nova não usa mais
            File.WriteAllLines(Lista, novos); TirarPastasVazias();
        }
        passo(1, "Criando os atalhos...");
        string icone = Destino + @"\src\visual\central.ico";
        foreach (var x in new[] { new { Onde = AtalhoMenu, Quer = noMenu }, new { Onde = AtalhoMesa, Quer = naMesa } })
            if (x.Quer) Atalho.Criar(x.Onde, PowerShell, Argumentos, icone); else if (Atalho.Nosso(x.Onde)) File.Delete(x.Onde);
        using (var k = Raiz.CreateSubKey(Chave)) {
            k.SetValue("DisplayName", Nome); k.SetValue("DisplayVersion", Curta(Versao)); k.SetValue("DisplayIcon", icone); k.SetValue("InstallLocation", Destino);
            k.SetValue("UninstallString", "\"" + Destino + "\\" + Removedor + "\" /desinstalar"); k.SetValue("NoModify", 1); k.SetValue("NoRepair", 1);
            k.SetValue("EstimatedSize", (int)(new DirectoryInfo(Destino).EnumerateFiles("*", SearchOption.AllDirectories).Sum(f => f.Length) / 1024));
        }
    }

    // Devolve true se não sobrou nada na pasta.
    public static bool Desinstalar(Action<double, string> passo) {
        if (!Instalado) throw new InvalidOperationException("Não encontrei a Central do PC em " + Destino + ".");
        ConferirPermissao(); ConferirFechado();
        foreach (var a in new[] { AtalhoMesa, AtalhoMenu }) if (Atalho.Nosso(a)) File.Delete(a);
        var todos = Copiados(); int n = 0; string eu = Application.ExecutablePath;
        foreach (var r in todos) {
            passo(++n / (double)todos.Count, "Retirando " + Path.GetFileName(r)); string c = Dentro(r);
            if (!File.Exists(c)) continue;
            // Um programa aberto não consegue se apagar, mas pode ser movido: este vai para os temporários do Windows.
            if (c.Equals(eu, StringComparison.OrdinalIgnoreCase)) File.Move(c, Path.Combine(Path.GetTempPath(), "CentralDoPC_removido_" + Guid.NewGuid().ToString("N") + ".exe")); else File.Delete(c);
        }
        File.Delete(Lista); TirarPastasVazias(); Raiz.DeleteSubKeyTree(Chave, false);
        if (Directory.EnumerateFileSystemEntries(Destino).Any()) return false;
        Directory.Delete(Destino); return true;
    }

    public static void Abrir() { Process.Start(new ProcessStartInfo(PowerShell, Argumentos) { UseShellExecute = false, CreateNoWindow = true, WorkingDirectory = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile) }); }
}

// ---------------------------------------------------------------- O que o app precisa para funcionar
enum Estado { Conferindo, Certo, Aviso, Falta }
class Requisito {
    public string Id, Nome, Explica, Rotulo = "Conferindo"; public Estado Estado; public bool Obrigatorio, Conserta;
    public void Dizer(Estado e, string rotulo, string explica = null, bool conserta = false) { Estado = e; Rotulo = rotulo; Explica = explica ?? Explica; Conserta = conserta; }
}
static class Requisitos {
    public const string PaginaDoNet = "https://dotnet.microsoft.com/download/dotnet-framework/net48";   // oficial da Microsoft
    public static string[] Falso = new string[0];   // testes: finge que estes estão faltando
    // Serviços do Windows que o app usa e como eles vêm de fábrica. O instalador só mexe nos que estiverem desligados, e só depois do seu clique.
    static readonly Dictionary<string, string[]> servicos = new Dictionary<string, string[]> { { "wmi", new[] { "Winmgmt" } }, { "update", new[] { "wuauserv" } }, { "restauracao", new[] { "VSS", "swprv" } } };

    public static List<Requisito> Lista() {
        return new List<Requisito> {
            new Requisito { Id = "windows", Nome = "Windows 11 ou 10, de 64 bits", Explica = "No Windows 10, a partir da versão 1809.", Obrigatorio = true },
            new Requisito { Id = "powershell", Nome = "Windows PowerShell 5.1", Explica = "É o que faz o app rodar. Já vem no Windows.", Obrigatorio = true },
            new Requisito { Id = "net", Nome = ".NET Framework 4.7.2", Explica = "Desenha as janelas do app. Já vem no Windows.", Obrigatorio = true },
            new Requisito { Id = "wmi", Nome = "Informações do sistema (WMI)", Explica = "É de onde vem a análise do PC.", Obrigatorio = true },
            new Requisito { Id = "update", Nome = "Windows Update", Explica = "Para procurar e instalar drivers. Também usa a internet." },
            new Requisito { Id = "restauracao", Nome = "Ponto de restauração", Explica = "Para voltar atrás se um driver ou ajuste der problema." } };
    }
    static object Ler(string chave, string valor) { using (var r = RegistryKey.OpenBaseKey(RegistryHive.LocalMachine, Environment.Is64BitOperatingSystem ? RegistryView.Registry64 : RegistryView.Default)) using (var k = r.OpenSubKey(chave)) return k == null ? null : k.GetValue(valor); }
    // null = não existe neste PC; 4 = desligado
    static int? Inicio(string servico) { return Ler(@"SYSTEM\CurrentControlSet\Services\" + servico, "Start") as int?; }

    public static void Conferir(Requisito r) {
        bool falso = Falso.Contains(r.Id);
        try {
            if (r.Id == "windows") Windows(r, falso); else if (r.Id == "powershell") PowerShell(r, falso); else if (r.Id == "net") Net(r, falso); else Servico(r, falso);
        } catch (Exception e) { r.Dizer(r.Obrigatorio ? Estado.Falta : Estado.Aviso, "Não consegui conferir", e.Message); }
    }
    public static int Build() { int b; int.TryParse(Ler(@"SOFTWARE\Microsoft\Windows NT\CurrentVersion", "CurrentBuildNumber") as string, out b); return b; }
    static void Windows(Requisito r, bool falso) {
        int b = falso ? 9600 : Build();
        if (!Environment.Is64BitOperatingSystem) r.Dizer(Estado.Falta, "Não serve", "Este Windows é de 32 bits, e o app precisa do de 64 bits.");
        else if (b < 17763) r.Dizer(Estado.Falta, "Não serve", "Este Windows é antigo demais. Atualize para o Windows 11 ou 10.");
        else if ((Environment.GetEnvironmentVariable("PROCESSOR_IDENTIFIER") ?? "").StartsWith("ARM")) r.Dizer(Estado.Aviso, "Não testado", "Este PC usa processador ARM. O app não foi testado nele.");
        else if (b < 22000) r.Dizer(Estado.Certo, "Serve", "Você tem o Windows 10. O app se adapta a ele.");
        else r.Dizer(Estado.Certo, "Certo", "Você tem o Windows 11, para o qual o app foi feito.");
    }
    // Abre o PowerShell do mesmo jeito que o app abre: assim aparecem também os bloqueios feitos por regras do PC.
    static void PowerShell(Requisito r, bool falso) {
        if (falso || !File.Exists(Motor.PowerShell)) { r.Dizer(Estado.Falta, "Faltando", "Ele faz parte do Windows. Repare o Windows para ter de volta."); return; }
        var i = new ProcessStartInfo(Motor.PowerShell, "-NoProfile -NonInteractive -ExecutionPolicy Bypass -Command \"'{0}|{1}|{2}' -f $PSVersionTable.PSVersion, $ExecutionContext.SessionState.LanguageMode, (Get-ExecutionPolicy)\"") { UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true };
        using (var p = Process.Start(i)) {
            var texto = p.StandardOutput.ReadToEndAsync();
            if (!p.WaitForExit(20000)) { try { p.Kill(); } catch { } r.Dizer(Estado.Falta, "Não respondeu", "O PowerShell não respondeu. Reinicie o PC e tente de novo."); return; }
            var x = texto.Result.Trim().Split('|'); Version v;
            if (x.Length < 3 || !Version.TryParse(x[0], out v)) r.Dizer(Estado.Falta, "Bloqueado", "O PowerShell não abriu. Uma regra deste PC pode estar bloqueando.");
            else if (v < new Version(5, 1)) r.Dizer(Estado.Falta, "Antigo", "A versão é a " + v + ". Atualize o Windows.");
            else if (x[1] != "FullLanguage" || x[2] == "Restricted" || x[2] == "AllSigned") r.Dizer(Estado.Falta, "Bloqueado", "Uma regra deste PC limita o PowerShell. Fale com quem o administra.");
            else r.Dizer(Estado.Certo, "Certo");
        }
    }
    static void Net(Requisito r, bool falso) {
        var v = Ler(@"SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full", "Release") as int?;
        if (falso || v == null || v < 461808) r.Dizer(Estado.Falta, "Faltando", "O botão Corrigir abre a página da Microsoft para baixar.", true); else r.Dizer(Estado.Certo, "Certo");
    }
    static void Servico(Requisito r, bool falso) {
        var meus = servicos[r.Id].Select(Inicio).ToList(); var ruim = r.Obrigatorio ? Estado.Falta : Estado.Aviso;
        if (meus.Any(x => x == null)) r.Dizer(ruim, "Faltando", "Foi retirado deste Windows. Repare o Windows para ter de volta.");
        else if (falso || meus.Any(x => x == 4)) r.Dizer(ruim, "Desligado", null, true);
        else if (r.Id == "wmi") {
            using (var b = new ManagementObjectSearcher("SELECT Caption FROM Win32_OperatingSystem")) if (b.Get().Count == 0) throw new InvalidOperationException("O Windows não respondeu à consulta.");
            r.Dizer(Estado.Certo, "Certo");
        }
        else r.Dizer(Estado.Certo, "Certo");
    }

    // Religa os serviços desligados, do jeito que vêm no Windows. Roda no ajudante, com permissão de administrador.
    public static void Consertar(Action<double, string> passo) {
        foreach (var s in servicos.Values.SelectMany(x => x)) {
            if (Motor.Simular) { passo(.5, "Ligando " + s); continue; }
            if (Inicio(s) != 4) continue;
            passo(.5, "Ligando " + s);
            int c = Sc("config " + s + " start= " + (s == "Winmgmt" ? "auto" : "demand")); if (c != 0) throw new InvalidOperationException("O Windows não deixou ligar o serviço " + s + " (código " + c + ").");
            if (s == "Winmgmt") Sc("start " + s);
        }
    }
    static int Sc(string a) { using (var p = Process.Start(new ProcessStartInfo(Path.Combine(Environment.SystemDirectory, "sc.exe"), a) { UseShellExecute = false, CreateNoWindow = true })) { p.WaitForExit(30000); return p.HasExited ? p.ExitCode : -1; } }
}

// ---------------------------------------------------------------- O ajudante: um segundo processo, com permissão de administrador, que faz o serviço e conta o andamento
static class Ajudante {
    public static bool Pedir(string servico, bool noMenu, bool naMesa, Action<double, string> passo) {
        string cano = "CentralDoPC_" + Guid.NewGuid().ToString("N"), parou = "O serviço parou antes de terminar. Tente de novo."; bool remover = servico == "desinstalar", consertar = servico == "consertar";
        string a = "/ajudante " + cano + " /destino \"" + Motor.Destino + "\"" + (servico == "" ? "" : " /" + servico) + (noMenu ? "" : " /semmenu") + (naMesa ? "" : " /semmesa");
        if (Motor.Simular) a += " /comoadmin /chave \"" + Motor.Chave + "\" /mesa \"" + Motor.OutraMesa + "\" /menu \"" + Motor.OutroMenu + "\"";
        using (var s = new NamedPipeServerStream(cano, PipeDirection.In, 1, PipeTransmissionMode.Byte, PipeOptions.Asynchronous)) {
            var chegou = s.BeginWaitForConnection(null, null); Process p;
            passo(0, "Responda ao pedido de permissão do Windows...");
            try { p = Process.Start(new ProcessStartInfo(Application.ExecutablePath, a) { UseShellExecute = true, Verb = Motor.Simular ? "" : "runas" }); }
            catch (System.ComponentModel.Win32Exception e) { if (e.NativeErrorCode != 1223) throw; if (consertar) throw new InvalidOperationException("Sem a sua permissão não dá para ligar o que está desligado. Tente de novo e responda Sim."); throw new InvalidOperationException("Sem a sua permissão não dá para mexer em " + Motor.Destino + ".\n\nTente de novo e responda Sim" + (remover ? "." : ", ou volte e escolha uma pasta sua, que não pede permissão.")); }
            while (!chegou.AsyncWaitHandle.WaitOne(300)) { bool fim = false; try { fim = p.HasExited; } catch { } if (fim) throw new InvalidOperationException(parou); }
            s.EndWaitForConnection(chegou);
            using (var r = new StreamReader(s, Encoding.UTF8)) for (string l; (l = r.ReadLine()) != null; ) {
                var x = l.Split(new[] { '|' }, 3);
                if (x[0] == "fim") return x[1] == "1";
                if (x[0] == "erro") throw new InvalidOperationException(x[2]);
                passo(double.Parse(x[1], System.Globalization.CultureInfo.InvariantCulture), x[2]);
            }
        }
        throw new InvalidOperationException(parou);
    }
    public static int Trabalhar(string cano, bool consertar, bool remover, bool noMenu, bool naMesa) {
        using (var c = new NamedPipeClientStream(".", cano, PipeDirection.Out)) {
            c.Connect(10000); var w = new StreamWriter(c, new UTF8Encoding(false)) { AutoFlush = true };
            Action<string, string, string> dizer = (t, n, m) => { try { w.WriteLine(t + "|" + n + "|" + m.Replace("\r", "").Replace("\n", " ")); } catch (IOException) { } };   // se a janela sumir, termina o serviço mesmo assim
            Action<double, string> passo = (f, m) => dizer("passo", f.ToString(System.Globalization.CultureInfo.InvariantCulture), m);
            try { bool limpo = true; if (consertar) Requisitos.Consertar(passo); else if (remover) limpo = Motor.Desinstalar(passo); else Motor.Instalar(noMenu, naMesa, passo); dizer("fim", limpo ? "1" : "0", ""); return 0; }
            catch (Exception e) { dizer("erro", "", e.Message); return 1; }
        }
    }
}

// ---------------------------------------------------------------- Escolher pasta, com a janela atual do Windows
[ComImport, Guid("DC1C5A9C-E88A-4dde-A5A1-60F82A20AEF7")] class DialogoDoWindows { }
[ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("43826D1E-E718-42EE-BC55-A1E261C37BFE")]
interface IItem {
    void BindToHandler(IntPtr a, ref Guid b, ref Guid c, out IntPtr d); void GetParent(out IItem i);
    void GetDisplayName(uint tipo, [MarshalAs(UnmanagedType.LPWStr)] out string nome); void GetAttributes(uint a, out uint b); void Compare(IItem i, uint a, out int b);
}
[ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("42f85136-db7e-439c-85f1-e4075d135fc8")]
interface IDialogo {
    [PreserveSig] int Show(IntPtr dona); void SetFileTypes(uint n, IntPtr t); void SetFileTypeIndex(uint i); void GetFileTypeIndex(out uint i); void Advise(IntPtr e, out uint c); void Unadvise(uint c);
    void SetOptions(uint o); void GetOptions(out uint o); void SetDefaultFolder(IItem i); void SetFolder(IItem i); void GetFolder(out IItem i); void GetCurrentSelection(out IItem i);
    void SetFileName([MarshalAs(UnmanagedType.LPWStr)] string s); void GetFileName([MarshalAs(UnmanagedType.LPWStr)] out string s); void SetTitle([MarshalAs(UnmanagedType.LPWStr)] string s);
    void SetOkButtonLabel([MarshalAs(UnmanagedType.LPWStr)] string s); void SetFileNameLabel([MarshalAs(UnmanagedType.LPWStr)] string s); void GetResult(out IItem i);
}
static class EscolherPasta {
    public static string Abrir(IntPtr dona) {
        var d = (IDialogo)new DialogoDoWindows(); uint o; d.GetOptions(out o); d.SetOptions(o | 0x20 | 0x40);   // só pastas de verdade
        d.SetTitle("Onde instalar a Central do PC"); d.SetOkButtonLabel("Escolher esta pasta");
        if (d.Show(dona) != 0) return null;
        IItem i; string s; d.GetResult(out i); i.GetDisplayName(0x80058000, out s); return s;
    }
}

// ---------------------------------------------------------------- A janela, em etapas
class Barra : Control {
    double v; public double Valor { set { v = value; Invalidate(); } }
    public Barra() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true); }
    protected override void OnPaint(PaintEventArgs e) { e.Graphics.Clear(Tema.Fundo); Tema.Barra(e.Graphics, new RectangleF(0, 0, Width - 1, Height - 1), v, Tema.Destaque); }
}
class Caixinha : CheckBox {   // caixa de marcar no visual do app, com uma explicação embaixo
    public string Explica = "";
    public Caixinha() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true); Cursor = Cursors.Hand; }
    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics; g.Clear(Tema.Fundo); int l = Tema.Px(17), linha = Tema.Px(22); var r = new RectangleF(1, (linha - l) / 2, l, l);
        Color cor = Enabled ? Tema.Destaque : Tema.Mistura(Tema.Suave, Tema.Fundo, .55);
        Tema.Caixa(g, r, Tema.Px(4), Checked ? cor : Tema.Cartao, Checked ? cor : Tema.Suave);
        if (Checked) using (var c = new Pen(Enabled ? Tema.SobreDestaque : Tema.Fundo, Tema.Px(2))) { g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias; g.DrawLines(c, new[] { new PointF(r.X + l * .24f, r.Y + l * .52f), new PointF(r.X + l * .43f, r.Y + l * .71f), new PointF(r.X + l * .77f, r.Y + l * .31f) }); }
        int x = l + Tema.Px(11); var f = TextFormatFlags.NoPadding | TextFormatFlags.NoPrefix; var t = new Rectangle(x, 0, Width - x, linha);
        TextRenderer.DrawText(g, Text, Explica == "" ? Tema.Normal : Tema.Forte, t, Tema.Texto, f | TextFormatFlags.VerticalCenter);
        TextRenderer.DrawText(g, Explica, Tema.Normal, new Rectangle(x, linha, Width - x, Height - linha), Tema.Suave, f | TextFormatFlags.WordBreak);
        if (Focused && ShowFocusCues) ControlPaint.DrawFocusRectangle(g, t, Tema.Texto, Tema.Fundo);
    }
}
class ItemRequisito : Control {   // uma linha da lista de requisitos: nome, para que serve e situação
    readonly Requisito r;
    public ItemRequisito(Requisito q) { r = q; SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true); TabStop = false; Mostrar(); }
    public void Mostrar() { Text = r.Nome + ": " + r.Rotulo; Invalidate(); }
    public static Color Cor(Estado e) { return e == Estado.Conferindo ? Tema.Suave : ColorTranslator.FromHtml(e == Estado.Certo ? (Tema.Escuro ? "#4CCB8A" : "#17713F") : e == Estado.Aviso ? (Tema.Escuro ? "#F2BC4B" : "#8A5700") : (Tema.Escuro ? "#FF7B7B" : "#C02B2B")); }
    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics; g.Clear(Tema.Fundo); var f = TextFormatFlags.NoPadding | TextFormatFlags.NoPrefix | TextFormatFlags.EndEllipsis; int w = Grade.Pilula(g, r.Rotulo, Cor(r.Estado), Width - 1, Tema.Px(12), true);
        TextRenderer.DrawText(g, r.Nome, Tema.Forte, new Rectangle(0, Tema.Px(2), Width - w - Tema.Px(8), Tema.Px(20)), Tema.Texto, f);
        TextRenderer.DrawText(g, r.Explica, Tema.Pequena, new Rectangle(0, Tema.Px(22), Width, Tema.Px(17)), Tema.Suave, f);
    }
}
class Etapas : Control {   // a coluna da esquerda, que mostra em que passo você está
    public string[] Nomes = new string[0]; public int Atual; public Image Logo;
    public Etapas() { SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true); }
    protected override void OnPaint(PaintEventArgs e) {
        var g = e.Graphics; g.Clear(Tema.Lateral); g.DrawImageUnscaled(Logo, Tema.Px(22), Tema.Px(24)); var f = TextFormatFlags.NoPadding | TextFormatFlags.VerticalCenter;
        TextRenderer.DrawText(g, Motor.Nome, Tema.Numero, new Rectangle(Tema.Px(22), Tema.Px(82), Width, Tema.Px(26)), Tema.Texto, f);
        TextRenderer.DrawText(g, "Versão " + Motor.Curta(Motor.Versao), Tema.Pequena, new Rectangle(Tema.Px(23), Tema.Px(108), Width, Tema.Px(18)), Tema.Suave, f);
        for (int i = 0; i < Nomes.Length; i++) {
            int y = Tema.Px(150 + 34 * i), d = Tema.Px(20); var c = new Rectangle(Tema.Px(22), y, d, d); bool feito = i < Atual, aqui = i == Atual;
            Tema.Caixa(g, new RectangleF(c.X + .5f, c.Y + .5f, d - 1, d - 1), d / 2f, aqui ? Tema.Destaque : feito ? Tema.Mistura(Tema.Destaque, Tema.Lateral, .22) : Tema.Lateral, aqui || feito ? Color.Empty : Tema.Borda);
            if (feito) using (var p = new Pen(Tema.Destaque, Tema.Px(2))) { g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias; g.DrawLines(p, new[] { new PointF(c.X + d * .28f, c.Y + d * .52f), new PointF(c.X + d * .44f, c.Y + d * .68f), new PointF(c.X + d * .72f, c.Y + d * .34f) }); }
            else TextRenderer.DrawText(g, (i + 1).ToString(), Tema.Pequena, c, aqui ? Tema.SobreDestaque : Tema.Suave, f | TextFormatFlags.HorizontalCenter);
            TextRenderer.DrawText(g, Nomes[i], aqui ? Tema.Forte : Tema.Normal, new Rectangle(c.Right + Tema.Px(11), y, Width, d), aqui ? Tema.Texto : Tema.Suave, f);
        }
    }
}

class Janela : Form {
    const int Largura = 452;
    readonly Etapas etapas = new Etapas(); readonly Panel miolo = new Panel(), pe = new Panel(); readonly Barra barra = new Barra(); readonly TextBox pasta = new TextBox(); readonly Label aviso, arquivo;
    readonly Caixinha app = new Caixinha(), menu = new Caixinha(), mesa = new Caixinha(), abrir = new Caixinha();
    readonly Botao voltar = new Botao(), principal = new Botao { Principal = true }, cancelar = new Botao(), procurar = new Botao(), extra = new Botao();
    Action aoVoltar, aoPrincipal, aoCancelar, aoExtra; bool trabalhando, perguntarAoSair; readonly bool jaTinha;

    public Janela(bool remover) {
        Text = "Instalador da " + Motor.Nome; Font = Tema.Normal; BackColor = Tema.Fundo; ForeColor = Tema.Texto; AutoScaleMode = AutoScaleMode.None;
        FormBorderStyle = FormBorderStyle.FixedSingle; MaximizeBox = false; StartPosition = FormStartPosition.CenterScreen; ClientSize = new Size(Tema.Px(720), Tema.Px(440));
        using (var s = Assembly.GetExecutingAssembly().GetManifestResourceStream("central.ico")) Icon = new Icon(s);
        using (var s = Assembly.GetExecutingAssembly().GetManifestResourceStream("central.ico")) using (var i = new Icon(s, 256, 256)) using (var grande = i.ToBitmap()) {   // reduzido uma vez só, para não pesar a cada redesenho
            var b = new Bitmap(Tema.Px(48), Tema.Px(48)); b.SetResolution(grande.HorizontalResolution, grande.VerticalResolution);
            using (var g = Graphics.FromImage(b)) { g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic; g.DrawImage(grande, 0, 0, b.Width, b.Height); }
            etapas.Logo = b;
        }
        etapas.Bounds = R(0, 0, 204, 440); miolo.Bounds = R(204, 0, 516, 372);
        pe.Bounds = R(204, 372, 516, 68);
        pe.Paint += (s, e) => { using (var c = new Pen(Tema.Borda)) e.Graphics.DrawLine(c, 0, 0, pe.Width, 0); };
        pe.Controls.AddRange(new Control[] { extra, voltar, principal, cancelar });   // na ordem em que o Tab passa
        voltar.Click += delegate { aoVoltar(); }; principal.Click += delegate { aoPrincipal(); }; cancelar.Click += delegate { aoCancelar(); }; extra.Click += delegate { aoExtra(); };
        Controls.AddRange(new Control[] { miolo, pe, etapas });

        pasta.BorderStyle = BorderStyle.FixedSingle; pasta.BackColor = Tema.Cartao; pasta.ForeColor = Tema.Texto; pasta.Text = Motor.Destino; pasta.TextChanged += delegate { ConferirPasta(); };
        procurar.Text = "Procurar..."; procurar.Click += delegate {
            string p = EscolherPasta.Abrir(Handle); if (p == null) return;
            string n = Path.GetFileName(p.TrimEnd('\\'));   // como todo instalador: cria uma pasta própria dentro da escolhida
            pasta.Text = n.Equals("CentralDoPC", StringComparison.OrdinalIgnoreCase) || n.Equals(Motor.Nome, StringComparison.OrdinalIgnoreCase) ? p : Path.Combine(p, Motor.Nome);
        };
        aviso = Texto("", 0, 60, Tema.Suave); arquivo = Texto("", 0, 22, Tema.Suave);
        app.Text = Motor.Nome + " (obrigatório)"; app.Explica = "O app completo: análise, Modo Jogo, monitor, limpeza, otimizações e drivers."; app.Checked = true; app.Enabled = false;
        menu.Text = "Atalho no menu Iniciar"; menu.Explica = "Para achar o app pela busca do Windows.";
        mesa.Text = "Atalho na área de trabalho"; mesa.Explica = "Para abrir com dois cliques.";
        abrir.Text = "Abrir a " + Motor.Nome + " agora"; abrir.Checked = true;
        jaTinha = Motor.Instalado; menu.Checked = !jaTinha || Atalho.Nosso(Motor.AtalhoMenu); mesa.Checked = !jaTinha || Atalho.Nosso(Motor.AtalhoMesa);

        AcceptButton = principal; CancelButton = cancelar; HandleCreated += delegate { Tema.Janela(this); };
        FormClosing += (s, e) => {
            if (trabalhando) { e.Cancel = true; return; }   // não fecha no meio da cópia
            if (perguntarAoSair && e.CloseReason == CloseReason.UserClosing && MessageBox.Show(this, "Sair do instalador?\n\nNada foi instalado nem alterado.", Text, MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) e.Cancel = true;
        };
        if (remover) TelaDesinstalar(); else TelaInicio();
    }
    static Rectangle R(int x, int y, int l, int a) { return new Rectangle(Tema.Px(x), Tema.Px(y), Tema.Px(l), Tema.Px(a)); }
    static Label Texto(string t, int y, int altura, Color cor, Font f = null) { return new Label { Text = t, UseMnemonic = false, Bounds = R(32, y, Largura, altura), ForeColor = cor, Font = f ?? Tema.Normal }; }
    static T Em<T>(T c, int x, int y, int l, int a) where T : Control { c.Bounds = R(x, y, l, a); return c; }

    static void Vestir(Botao b, string t, Action a) { b.Visible = a != null; if (a == null) return; b.Text = t; b.Size = new Size(Math.Max(Tema.Px(100), b.GetPreferredSize(Size.Empty).Width), Tema.Px(36)); }
    void Pagina(string etapa, string titulo, string sub, Control[] corpo, Action voltarPara, string b, Action seguir, string c, Action parar, bool perguntar = false) {
        etapas.Nomes = jaTinha ? new[] { "Boas-vindas", "Requisitos", "Opções", "Resumo", "Instalação", "Conclusão" } : new[] { "Boas-vindas", "Requisitos", "Pasta", "Opções", "Resumo", "Instalação", "Conclusão" };
        if (etapa.StartsWith("-")) etapas.Nomes = new[] { "Confirmar", "Retirada", "Conclusão" };
        etapas.Atual = Array.IndexOf(etapas.Nomes, etapa.TrimStart('-')); etapas.Invalidate();
        Tema.Congelar(miolo, true); Tema.Congelar(pe, true); miolo.SuspendLayout(); miolo.Controls.Clear();
        miolo.Controls.Add(Texto(titulo, 26, 36, Tema.Texto, Tema.Titulo)); miolo.Controls.Add(Texto(sub, 66, 40, Tema.Suave)); miolo.Controls.AddRange(corpo); miolo.ResumeLayout();
        aoVoltar = voltarPara; aoPrincipal = seguir; aoCancelar = parar; aoExtra = null; extra.Visible = false; perguntarAoSair = perguntar; principal.Enabled = true;
        Vestir(voltar, "Voltar", voltarPara); Vestir(principal, b, seguir); Vestir(cancelar, c, parar);
        int x = Tema.Px(516 - 24);
        foreach (var k in new[] { cancelar, principal, voltar }) if (k.Visible || (k == cancelar ? parar : k == principal ? seguir : voltarPara) != null) { x -= k.Width; k.Location = new Point(x, Tema.Px(16)); x -= Tema.Px(10); }
        if (seguir != null) principal.Select();
        Tema.Congelar(miolo, false); Tema.Congelar(pe, false); etapas.Update();
    }

    // ----- Instalar
    public void TelaInicio() {
        if (!jaTinha) {
            Pagina("Boas-vindas", "Instalar a " + Motor.Nome, "Este assistente vai guiar você em poucos passos.", new Control[] {
                Texto("A " + Motor.Nome + " analisa o computador, deixa o Windows mais leve, limpa sobras e confere os drivers.\n\nInstalar não muda nenhum ajuste do Windows. Os ajustes só acontecem quando você confirmar dentro do app.\n\nClique em Avançar para continuar.", 122, 180, Tema.Texto) },
                null, "Avançar", TelaRequisitos, "Cancelar", Close, true);
            return;
        }
        var tem = Motor.VersaoInstalada; string esta = Motor.Curta(Motor.Versao); int c = tem == null ? 1 : new Version(Motor.Versao.Major, Motor.Versao.Minor).CompareTo(new Version(tem.Major, tem.Minor));
        Pagina("Boas-vindas", c > 0 ? "Atualizar a " + Motor.Nome : c == 0 ? "Reinstalar a " + Motor.Nome : "Voltar para a versão " + esta,
            c > 0 ? (tem == null ? "Para a versão " : "Da versão " + Motor.Curta(tem) + " para a ") + esta + "." : c == 0 ? "A versão " + esta + " já está instalada." : "Você já tem uma versão mais nova, a " + Motor.Curta(tem) + ".",
            new Control[] { Texto("Ela continua na mesma pasta:\n" + Motor.Destino + "\n\nSeus logs, relatórios, medições e o backup do Desfazer não são apagados.\n\nFeche a " + Motor.Nome + " antes de continuar, se estiver aberta.", 122, 190, Tema.Texto) },
            null, "Avançar", TelaRequisitos, "Cancelar", Close, true);
        aoExtra = TelaDesinstalar; Vestir(extra, "Desinstalar...", aoExtra); extra.Location = new Point(Tema.Px(24), Tema.Px(16));
    }
    // Confere fora da janela e preenche a lista conforme as respostas chegam.
    public void TelaRequisitos() { ConferirRequisitos(null); }
    void ConferirRequisitos(string aviso) {
        var lista = Requisitos.Lista(); var itens = lista.Select((r, i) => (Control)Em(new ItemRequisito(r), 32, 96 + 45 * i, Largura, 42)).ToArray(); var depois = jaTinha ? (Action)TelaOpcoes : TelaPasta;
        Pagina("Requisitos", "O que o app precisa", "Conferindo este PC...", itens, TelaInicio, "Avançar", depois, "Cancelar", Close, true);
        principal.Enabled = false; Conferido = false; var sub = miolo.Controls[1]; sub.Height = Tema.Px(22); int vez = ++conferencia;
        ThreadPool.QueueUserWorkItem(delegate {
            for (int i = 0; i < lista.Count; i++) { int n = i; Requisitos.Conferir(lista[n]); Avisar(delegate { if (vez == conferencia) ((ItemRequisito)itens[n]).Mostrar(); }); }
            Avisar(delegate {
                Conferido = true; if (vez != conferencia || sub.IsDisposed || sub.Parent == null) return;   // a pessoa já mudou de página
                bool trava = lista.Any(r => r.Obrigatorio && r.Estado == Estado.Falta), conserta = lista.Any(r => r.Conserta);
                sub.Text = aviso ?? (conserta ? "Clique em Corrigir para ligar o que está desligado." : trava ? "Falta algo que o instalador não consegue resolver." : "Tudo certo. Pode avançar.");
                if (aviso != null) sub.ForeColor = ItemRequisito.Cor(Estado.Falta);
                principal.Enabled = conserta || !trava; if (!conserta) { if (principal.Enabled) principal.Select(); return; }
                Vestir(principal, "Corrigir", aoPrincipal = delegate { Corrigir(lista); }); principal.Select();
                if (!trava) { aoExtra = depois; Vestir(extra, "Pular", aoExtra); extra.Location = new Point(Tema.Px(24), Tema.Px(16)); }
            });
        });
    }
    int conferencia; public bool Conferido;
    void Avisar(Action a) { try { BeginInvoke(a); } catch (InvalidOperationException) { } }   // a janela pode ter sido fechada
    void Corrigir(List<Requisito> lista) {
        if (lista.Any(r => r.Id == "net" && r.Conserta)) {
            try { Process.Start(Requisitos.PaginaDoNet); } catch (System.ComponentModel.Win32Exception) { }
            miolo.Controls[1].Text = "Instale o .NET pela página que abriu e volte aqui."; Vestir(principal, "Conferir", aoPrincipal = TelaRequisitos); return;
        }
        principal.Enabled = voltar.Enabled = cancelar.Enabled = extra.Enabled = false; trabalhando = true; miolo.Controls[1].Text = "Responda ao pedido de permissão do Windows...";
        ThreadPool.QueueUserWorkItem(delegate {
            string erro = null;
            try { if (Motor.Simular || !Motor.SouAdmin) Ajudante.Pedir("consertar", true, true, (f, m) => { }); else Requisitos.Consertar((f, m) => { }); if (Motor.Simular) Requisitos.Falso = new string[0]; } catch (Exception e) { erro = e.Message; }
            Avisar(delegate { trabalhando = false; voltar.Enabled = cancelar.Enabled = extra.Enabled = true; ConferirRequisitos(erro); });
        });
    }
    public void TelaPasta() {
        procurar.Size = new Size(Tema.Px(108), Tema.Px(36));
        Pagina("Pasta", "Onde instalar", "Use a pasta sugerida ou escolha outra.", new Control[] {
            Texto("Instalar em:", 122, 20, Tema.Texto, Tema.Forte), Em(pasta, 32, 150, 334, 26), Em(procurar, 376, 144, 108, 36), Em(aviso, 32, 192, Largura, 90) },
            TelaRequisitos, "Avançar", delegate { Motor.Escolher(pasta.Text); pasta.Text = Motor.Destino; TelaOpcoes(); }, "Cancelar", Close, true);
        ConferirPasta();
    }
    public void ConferirPasta(string teste = null) {
        if (teste != null) pasta.Text = teste;
        string p = Motor.ProblemaNaPasta(pasta.Text); principal.Enabled = p == null; aviso.ForeColor = p == null ? Tema.Suave : Tema.Escuro ? Color.FromArgb(255, 123, 123) : Color.FromArgb(192, 43, 43);
        if (p != null) { aviso.Text = p; return; }
        var d = new DriveInfo(Path.GetPathRoot(pasta.Text.Trim()));
        aviso.Text = "Espaço necessário: cerca de 1 MB.\nLivre no disco " + d.Name.TrimEnd('\\') + " " + (d.AvailableFreeSpace / 1073741824.0).ToString("0.0") + " GB.\n\n" + (Motor.PrecisaAdmin(pasta.Text) ? "Fica disponível para todos os usuários. O Windows vai pedir a sua permissão." : "Fica só para o seu usuário, sem pedir permissão.");
    }
    public void TelaOpcoes() {
        Pagina("Opções", "O que instalar", "Marque o que você quer.", new Control[] { Em(app, 32, 118, Largura, 62), Em(menu, 32, 188, Largura, 46), Em(mesa, 32, 244, Largura, 46) },
            jaTinha ? (Action)TelaRequisitos : TelaPasta, "Avançar", TelaResumo, "Cancelar", Close, true);
    }
    public void TelaResumo() {
        string at = menu.Checked && mesa.Checked ? "Menu Iniciar e área de trabalho" : menu.Checked ? "Menu Iniciar" : mesa.Checked ? "Área de trabalho" : "Nenhum. Para abrir, use o Iniciar Central do PC.cmd, na pasta do app.";
        Pagina("Resumo", jaTinha ? "Tudo pronto para atualizar" : "Tudo pronto para instalar", "Confira e clique em Instalar. Para mudar algo, clique em Voltar.", new Control[] {
            Texto("Pasta", 122, 20, Tema.Suave), Texto(Motor.Destino, 142, 40, Tema.Texto), Texto("Atalhos", 192, 20, Tema.Suave), Texto(at, 212, 40, Tema.Texto),
            Texto("Para quem", 262, 20, Tema.Suave), Texto(Motor.Todos ? "Todos os usuários deste PC. O Windows vai pedir a sua permissão." : "Só o seu usuário do Windows.", 282, 40, Tema.Texto) }, TelaOpcoes, "Instalar", Instalar, "Cancelar", Close, true);
    }
    public void TelaAndando(bool remover = false) {
        barra.Valor = 0; arquivo.Text = "";
        Pagina(remover ? "-Retirada" : "Instalação", remover ? "Desinstalando..." : "Instalando...", "Leva poucos segundos.", new Control[] { Em(barra, 32, 132, Largura, 8), Em(arquivo, 32, 152, Largura, 22) }, null, null, null, null, null);
    }
    public void TelaPronto() {
        Pagina("Conclusão", "Instalação concluída", "A " + Motor.Nome + " " + Motor.Curta(Motor.Versao) + " está pronta para usar.", new Control[] {
            Texto("Para desinstalar depois: Configurações > Aplicativos > " + (Requisitos.Build() < 22000 ? "" : "Aplicativos instalados > ") + Motor.Nome + ".", 122, 44, Tema.Texto), Em(abrir, 32, 184, Largura, 24) },
            null, "Concluir", delegate { if (abrir.Checked) Motor.Abrir(); Close(); }, null, null);
    }
    public void TelaErro(string etapa, string m, Action deNovo) { Pagina(etapa, "Não deu certo", "Nada foi concluído.", new Control[] { Texto(m, 122, 160, Tema.Texto) }, null, "Tentar de novo", deNovo, "Fechar", Close); }

    // ----- Desinstalar
    public void TelaDesinstalar() {
        Pagina("-Confirmar", "Desinstalar a " + Motor.Nome, "O app e os atalhos saem do PC.", new Control[] {
            Texto("Os ajustes que você aplicou no Windows continuam valendo. Para voltar atrás, cancele, abra o app e use a tela Desfazer antes.\n\nA pasta CentralDoPC, em Documentos (logs, relatórios e backup), não é apagada." + (Motor.PedePermissao ? "\n\nO Windows vai pedir a sua permissão." : ""), 122, 160, Tema.Texto) },
            null, "Desinstalar", Desinstalar, "Cancelar", Close);
    }

    // Faz o trabalho fora da janela, para ela não travar.
    void Trabalhar(bool remover, Action<Action<double, string>> oque, Action depois, Action deNovo) {
        TelaAndando(remover); trabalhando = true;
        ThreadPool.QueueUserWorkItem(delegate {
            Exception erro = null;
            try { oque((f, m) => BeginInvoke((Action)delegate { barra.Valor = f; arquivo.Text = m; })); } catch (Exception e) { erro = e; }
            BeginInvoke((Action)delegate { trabalhando = false; if (erro == null) depois(); else TelaErro(remover ? "-Retirada" : "Instalação", erro.Message, deNovo); });
        });
    }
    void Instalar() { bool a = menu.Checked, b = mesa.Checked; Trabalhar(false, p => { if (Motor.PedePermissao) Ajudante.Pedir("", a, b, p); else Motor.Instalar(a, b, p); }, TelaPronto, TelaResumo); }
    void Desinstalar() {
        bool limpo = true;
        Trabalhar(true, p => limpo = Motor.PedePermissao ? Ajudante.Pedir("desinstalar", true, true, p) : Motor.Desinstalar(p), delegate {
            Pagina("-Conclusão", "Desinstalada", "A " + Motor.Nome + " saiu do PC.", limpo ? new Control[0] : new Control[] { Texto("Em " + Motor.Destino + " ficaram arquivos que não são dela.", 122, 60, Tema.Texto) }, null, "Concluir", Close, null, null);
        }, TelaDesinstalar);
    }
}

static class Programa {
    // Opções usadas nos testes: /silencioso /destino X /mesa X /menu X /chave X /semmesa /semmenu /log X /fotos X /fora /tema claro|escuro /comoadmin /peloTemp /falta wmi,update,net,powershell,windows
    [STAThread] static int Main(string[] a) {
        Func<string, string> valor = n => { int i = Array.FindIndex(a, x => x.Equals("/" + n, StringComparison.OrdinalIgnoreCase)); return i >= 0 && i + 1 < a.Length ? a[i + 1] : null; };
        Func<string, bool> tem = n => a.Any(x => x.Equals("/" + n, StringComparison.OrdinalIgnoreCase));
        Environment.CurrentDirectory = Environment.SystemDirectory;   // para não prender a pasta que vai ser apagada
        string daqui = Path.GetDirectoryName(Application.ExecutablePath);
        bool instalada = Path.GetFileName(Application.ExecutablePath).Equals(Motor.Removedor, StringComparison.OrdinalIgnoreCase) && File.Exists(Path.Combine(daqui, "instalado.txt"));
        Motor.Chave = valor("chave") ?? Motor.Chave;
        Motor.Simular = tem("comoadmin"); Requisitos.Falso = (valor("falta") ?? "").Split(','); Motor.OutraMesa = valor("mesa"); Motor.OutroMenu = valor("menu");
        string onde = Motor.OndeEsta(), pedida = valor("destino") ?? (instalada ? daqui : null);   // OndeEsta também descobre se é de todos os usuários
        if (pedida != null && !pedida.TrimEnd('\\').Equals(onde, StringComparison.OrdinalIgnoreCase)) { try { Motor.Escolher(pedida); } catch (ArgumentException) { return 1; } }
        else if (onde != null) Motor.Destino = onde; else Motor.Escolher(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), Motor.Nome));
        bool remover = tem("desinstalar") || instalada;
        if (valor("ajudante") != null) return Ajudante.Trabalhar(valor("ajudante"), tem("consertar"), remover, !tem("semmenu"), !tem("semmesa"));
        // Um programa aberto não pode ser movido para outro disco. Se o app está em outro, quem desinstala é uma cópia nos temporários.
        if (instalada && !tem("silencioso") && (tem("peloTemp") || Path.GetPathRoot(daqui).ToUpperInvariant() != Path.GetPathRoot(Path.GetTempPath()).ToUpperInvariant())) {
            string copia = Path.Combine(Path.GetTempPath(), "CentralDoPC_removido_" + Guid.NewGuid().ToString("N") + ".exe"); File.Copy(Application.ExecutablePath, copia);
            Process.Start(new ProcessStartInfo(copia, string.Join(" ", a.Select(x => x.Contains(" ") ? "\"" + x + "\"" : x)) + " /desinstalar /destino \"" + daqui + "\"") { UseShellExecute = false }); return 0;
        }
        if (tem("silencioso")) {
            string r; int cod = 0;
            try { if (remover) r = Motor.Desinstalar((f, m) => { }) ? "desinstalada" : "desinstalada, sobraram arquivos de outros"; else { bool at = Motor.Instalado; Motor.Instalar(!tem("semmenu"), !tem("semmesa"), (f, m) => { }); r = at ? "atualizada" : "instalada"; } }
            catch (Exception e) { r = "erro: " + e.Message; cod = 1; }
            if (valor("log") != null) File.WriteAllText(valor("log"), r);
            return cod;
        }
        bool claro = true;
        try { using (var k = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize")) claro = (int)k.GetValue("AppsUseLightTheme", 1) != 0; } catch { }
        if (valor("tema") != null) claro = valor("tema") == "claro";
        Tema.Iniciar(!claro); Application.EnableVisualStyles(); Application.SetCompatibleTextRenderingDefault(false);
        if (valor("fotos") != null) return Fotos(valor("fotos"));
        bool primeira;
        using (var unica = new Mutex(true, "CentralDoPC-Instalador", out primeira)) {
            if (!primeira) { MessageBox.Show("O instalador já está aberto.", Motor.Nome); return 1; }
            var j = new Janela(remover); if (tem("fora")) { j.StartPosition = FormStartPosition.Manual; j.Location = new Point(-20000, -20000); j.ShowInTaskbar = false; }
            Application.Run(j);
        }
        return 0;
    }
    static int Fotos(string pasta) {
        using (var j = new Janela(false)) {
            j.StartPosition = FormStartPosition.Manual; j.Location = new Point(-20000, -20000); j.ShowInTaskbar = false; j.Show();
            var telas = new Dictionary<string, Action> { { "1_inicio", j.TelaInicio }, { "2_requisitos", j.TelaRequisitos }, { "2_requisitos_falta", () => { Requisitos.Falso = new[] { "wmi", "update" }; j.TelaRequisitos(); } }, { "2_pasta", j.TelaPasta }, { "2_pasta_ruim", () => j.ConferirPasta(Environment.GetFolderPath(Environment.SpecialFolder.Windows) + "\\CentralDoPC") },
                { "3_opcoes", j.TelaOpcoes }, { "4_resumo", j.TelaResumo }, { "5_andando", () => j.TelaAndando() }, { "6_pronto", j.TelaPronto }, { "erro", () => j.TelaErro("Instalação", "A Central do PC está aberta. Feche o app e tente de novo.", j.Close) }, { "desinstalar", j.TelaDesinstalar } };
            foreach (var t in telas) { j.Conferido = true; t.Value(); for (int i = 0; i < 400 && !j.Conferido; i++) { Application.DoEvents(); Thread.Sleep(50); } j.Refresh(); for (int i = 0; i < 8; i++) { Application.DoEvents(); Thread.Sleep(50); } using (var b = Tema.Foto(j)) b.Save(Path.Combine(pasta, t.Key + ".png")); }
            j.TelaDesinstalar();   // esta fecha sem perguntar
        }
        return 0;
    }
}
}
