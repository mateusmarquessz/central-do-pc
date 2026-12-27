# Teste de memória RAM: grava padrões conhecidos na memória livre, lê de volta e confere. Não apaga nem muda nada.

# Alcança só a memória que está livre: o resto está em uso, e nenhum programa pode mexer. Quem testa tudo é o Diagnóstico de Memória do Windows, ao reiniciar.
$script:CodigoRam = @'
using System; using System.Collections.Generic; using System.Diagnostics; using System.Runtime.InteropServices; using System.Threading;
namespace CentralDoPC {
public sealed unsafe class TesteRam {
    [StructLayout(LayoutKind.Sequential)] struct Estado { public uint Tamanho, Uso; public ulong Total, Livre, TotalPag, LivrePag, TotalVirt, LivreVirt, Extra; }
    [DllImport("kernel32.dll")] static extern bool GlobalMemoryStatusEx(ref Estado e);
    [DllImport("kernel32.dll")] static extern IntPtr VirtualAlloc(IntPtr p, UIntPtr n, uint tipo, uint uso);
    [DllImport("kernel32.dll")] static extern bool VirtualFree(IntPtr p, UIntPtr n, uint tipo);
    [DllImport("kernel32.dll")] static extern bool VirtualLock(IntPtr p, UIntPtr n);
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll")] static extern bool GetProcessWorkingSetSize(IntPtr h, out IntPtr min, out IntPtr max);
    [DllImport("kernel32.dll")] static extern bool SetProcessWorkingSetSize(IntPtr h, IntPtr min, IntPtr max);
    const long Bloco = 64L << 20, Palavras = Bloco / 8, Pedaco = 131072;

    public int Segundos = 60; public long LimiteMB = 0, FolgaMB = 0;   // 0 = o app decide
    public long SimularEm = 0; public ulong SimularBits = 0;            // só para os testes do app: estraga um ponto de propósito
    public volatile bool Cancelar; public volatile string Etapa = "Separando a memória livre"; public double Feito;
    public long Bytes, Erros; public int Voltas; public double Durou; public ulong Esperado, Veio; public bool Parado;
    List<IntPtr> blocos = new List<IntPtr>(); object trava = new object();

    static Estado Memoria() { var e = new Estado(); e.Tamanho = (uint)Marshal.SizeOf(typeof(Estado)); GlobalMemoryStatusEx(ref e); return e; }
    public void Rodar() {
        var relogio = Stopwatch.StartNew(); IntPtr min, max; var eu = GetCurrentProcess(); GetProcessWorkingSetSize(eu, out min, out max);
        var m = Memoria(); long folga = FolgaMB > 0 ? FolgaMB << 20 : Math.Max(1024L << 20, (long)(m.Total / 12));   // o que fica para o Windows e os programas abertos
        try {
            long usar = (long)m.Livre - folga; if (LimiteMB > 0) usar = Math.Min(usar, LimiteMB << 20);
            long quantos = usar / Bloco; if (quantos < 1) return;
            // Presa, a memória não vai para o disco no meio do teste.
            SetProcessWorkingSetSize(eu, (IntPtr)(min.ToInt64() + quantos * Bloco + (256L << 20)), (IntPtr)(max.ToInt64() + quantos * Bloco + (512L << 20)));
            for (long i = 0; i < quantos && !Cancelar; i++) {
                var p = VirtualAlloc(IntPtr.Zero, (UIntPtr)(ulong)Bloco, 0x3000, 4); if (p == IntPtr.Zero) break;
                blocos.Add(p); VirtualLock(p, (UIntPtr)(ulong)Bloco);
            }
            Bytes = blocos.Count * Bloco; if (blocos.Count == 0) return;
            relogio.Restart(); ulong semente = (ulong)DateTime.Now.Ticks | 1;
            while (!Cancelar) {
                Etapa = "Gravando e conferindo, volta " + (Voltas + 1);
                // Tudo 0 e tudo 1, bits alternados e valores diferentes em cada endereço. Cada padrão é seguido do seu contrário.
                var padroes = new ulong[][] { new ulong[] { 0, 0 }, new ulong[] { 0x5555555555555555, 0 }, new ulong[] { 0x00FF00FF00FF00FF, 0 }, new ulong[] { 0, 1 }, new ulong[] { semente, 0x9E3779B97F4A7C15 } };
                for (int n = 0; n < padroes.Length && !Cancelar; n++) {
                    ulong b = padroes[n][0], s = padroes[n][1];
                    Passar(0, b, s); if (SimularBits != 0) ((ulong*)blocos[(int)(SimularEm / Palavras)])[SimularEm % Palavras] ^= SimularBits;
                    Passar(1, b, s); Passar(2, b, s);
                    double t = relogio.Elapsed.TotalSeconds / Segundos, v = (n + 1.0) / padroes.Length; Feito = Math.Min(0.99, Voltas == 0 ? Math.Min(t, v) : t);
                    // Se outro programa precisar de memória, devolve uma parte.
                    if (!Cancelar) while (blocos.Count > 1 && (long)Memoria().Livre < folga / 3) { VirtualFree(blocos[blocos.Count - 1], UIntPtr.Zero, 0x8000); blocos.RemoveAt(blocos.Count - 1); Bytes = Math.Min(Bytes, blocos.Count * Bloco); }
                    if (Voltas > 0 && relogio.Elapsed.TotalSeconds >= Segundos) break;
                }
                if (Cancelar) break;
                Voltas++; semente = semente * 6364136223846793005 + 1442695040888963407;
                if (Erros > 0 || relogio.Elapsed.TotalSeconds >= Segundos) break;   // com erro, já dá para concluir
            }
        }
        finally {
            Durou = relogio.Elapsed.TotalSeconds; Parado = Cancelar;
            foreach (var p in blocos) VirtualFree(p, UIntPtr.Zero, 0x8000);
            blocos.Clear(); SetProcessWorkingSetSize(eu, min, max);
        }
    }
    // 0 = grava; 1 = confere e grava o contrário; 2 = confere o contrário. Usa até 4 linhas de trabalho, com prioridade baixa.
    void Passar(int tipo, ulong b, ulong s) {
        int proximo = -1; var linhas = new Thread[Math.Max(1, Math.Min(4, Environment.ProcessorCount / 2))];
        for (int k = 0; k < linhas.Length; k++) { linhas[k] = new Thread(delegate() { int i; while (!Cancelar && (i = Interlocked.Increment(ref proximo)) < blocos.Count) UmBloco(tipo, (ulong*)blocos[i], (ulong)i * (ulong)Palavras, b, s); }) { IsBackground = true, Priority = ThreadPriority.BelowNormal }; linhas[k].Start(); }
        foreach (var l in linhas) l.Join();
    }
    void UmBloco(int tipo, ulong* p, ulong inicio, ulong b, ulong s) {
        ulong x = unchecked(inicio * s);
        for (long de = 0; de < Palavras && !Cancelar; de += Pedaco) {
            ulong* q = p + de, fim = q + Pedaco;
            if (tipo == 0) for (; q < fim; q++) { *q = x ^ b; x = unchecked(x + s); }
            else if (tipo == 1) for (; q < fim; q++) { ulong v = *q, e = x ^ b; if (v != e) Errou(e, v); *q = ~e; x = unchecked(x + s); }
            else for (; q < fim; q++) { ulong v = *q, e = ~(x ^ b); if (v != e) Errou(e, v); x = unchecked(x + s); }
        }
    }
    void Errou(ulong e, ulong v) { if (Interlocked.Increment(ref Erros) == 1) lock (trava) { Esperado = e; Veio = v; } }
}
}
'@

# O último resultado do Diagnóstico de Memória do Windows, que ele grava depois de reiniciar.
$script:LerTesteWindows = @'
    try {
        $e = Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-MemoryDiagnostics-Results'; Id = 1101, 1102, 1103, 1104, 1201, 1202 } -MaxEvents 1 -ErrorAction Stop
        $Estado.Windows = [pscustomobject]@{ Id = [int]$e.Id; Quando = $e.TimeCreated }
    }
    catch { $Estado.Windows = $null }   # nunca foi feito, ou o registro já foi apagado
'@
$script:BlocoLerRam = [scriptblock]::Create("param(`$Estado)`n$($script:LerTesteWindows)")

# O teste fica em $Estado enquanto roda, para a tela mostrar o andamento.
$script:BlocoRam = [scriptblock]::Create(@'
    param($Codigo, $Estado, [int]$Segundos)
    if (-not ('CentralDoPC.TesteRam' -as [type])) {
        $c = New-Object System.CodeDom.Compiler.CompilerParameters; $c.CompilerOptions = '/unsafe /optimize+'; $c.ReferencedAssemblies.AddRange(@('System.dll', 'System.Core.dll')); $c.GenerateInMemory = $true
        Add-Type -TypeDefinition $Codigo -CompilerParameters $c
    }
    $t = New-Object CentralDoPC.TesteRam; $t.Segundos = $Segundos
    if ($Estado.Cancelar) { $t.Cancelar = $true }
    $Estado.Teste = $t; $t.Rodar()
'@ + "`n" + $script:LerTesteWindows)

# Transforma o resultado em situação e explicação.
function Get-ParecerRam($t, $Windows, [int]$RamMB) {
    $add = { param($item, $tem, $nivel, $texto, $url = '') [pscustomobject]@{ Nome = $item; Tem = $tem; Nivel = $nivel; Texto = $texto; Url = $url } }
    $defeito = $false
    if ($t) {
        if ($t.Erros -gt 0) { $defeito = $true; & $add 'Teste do app' "$($t.Erros.ToString('N0')) erro$(if ($t.Erros -ne 1) { 's' })" 'Desatualizado' 'A memória devolveu um valor diferente do que foi gravado. É isso que causa tela azul, travamento e arquivo estragado.' }
        elseif ($t.Bytes -le 0) { & $add 'Teste do app' 'Não deu para testar' 'NaoVerificado' 'Havia pouca memória livre. Feche programas e tente de novo, ou use o teste completo do Windows.' }
        elseif ($t.Voltas -lt 1) { & $add 'Teste do app' 'Parado antes do fim' 'NaoVerificado' 'Não deu tempo de conferir tudo. Teste de novo quando puder esperar.' }
        else { & $add 'Teste do app' 'Nenhum erro' 'EmDia' 'A parte testada guardou e devolveu tudo certo. Se o PC trava ou dá tela azul, faça também o teste completo.' }
        if ($t.Bytes -gt 0) { & $add 'Quanto foi testado' "$(Format-Tamanho $t.Bytes)$(if ($RamMB) { " de $(Format-Tamanho ($RamMB * 1MB))" }), $($t.Voltas) volta$(if ($t.Voltas -ne 1) { 's' }) em $($t.Durou.ToString('0')) s" 'NaoVerificado' 'Só dá para testar o que está livre. Fechar programas antes aumenta essa parte; o teste do Windows alcança tudo.' }
    }
    $quando = if ($Windows) { ", em $($Windows.Quando.ToString('dd/MM/yyyy'))" }
    if (-not $Windows) { & $add 'Teste completo do Windows' 'Nenhum resultado guardado' 'NaoVerificado' 'Reinicia o PC e testa a memória inteira. É o que dá certeza.' 'ram:windows' }
    elseif ($Windows.Id -in 1102, 1202) { $defeito = $true; & $add 'Teste completo do Windows' "Achou erro$quando" 'Desatualizado' 'O Windows confirmou defeito na memória.' 'ram:windows' }
    elseif ($Windows.Id -in 1101, 1201) { & $add 'Teste completo do Windows' "Nenhum erro$quando" 'EmDia' 'O Windows testou a memória e não achou defeito.' 'ram:windows' }
    else { & $add 'Teste completo do Windows' "Não terminou$quando" 'NaoVerificado' 'O teste foi interrompido. Faça de novo e deixe ir até o fim.' 'ram:windows' }
    if ($defeito) { & $add 'O que fazer agora' 'Nesta ordem' 'Atencao' '1) Copie seus arquivos importantes. 2) Na BIOS, desligue o XMP/DOCP/EXPO e qualquer overclock, e teste de novo. 3) Com o PC desligado da tomada, reencaixe os pentes. 4) Teste um pente por vez para achar o ruim. Muitos têm garantia longa.' }
}
