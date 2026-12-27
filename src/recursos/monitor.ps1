# Monitor ao vivo: mede processador, memória e placa de vídeo uma vez por segundo (só leitura).

# A medição roda em uma linha própria, para não travar a janela. A placa NVIDIA é lida pela biblioteca do próprio driver (nvml.dll).
$script:CodigoMonitor = @'
#pragma warning disable 0649, 0169
using System; using System.Collections.Concurrent; using System.Runtime.InteropServices; using System.Threading;
namespace CentralDoPC {
// -1 = sem leitura neste PC.
public class Leitura { public DateTime Hora; public double Cpu = -1, Ram = -1, RamLivre = -1, RamTotal = -1, Gpu = -1, Temp = -1, Vram = -1, VramTotal = -1, Watts = -1, Ventoinha = -1, Rpm = -1, Mhz = -1, TempDisco = -1, VidaDisco = -1, TempSistema = -1; }
public class Medidor {
    struct Memoria { public uint Tam, Carga; public ulong Total, Livre, PagT, PagL, VirT, VirL, Ext; }
    struct Uso { public uint Gpu, Mem; }
    struct Video { public uint Versao; public ulong Total, Reservada, Livre, Usada; }
    struct VideoAntiga { public ulong Total, Livre, Usada; }
    [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out long ocioso, out long nucleo, out long usuario);
    [DllImport("kernel32.dll")] static extern bool GlobalMemoryStatusEx(ref Memoria m);
    [DllImport("nvml.dll"), DefaultDllImportSearchPaths(DllImportSearchPath.System32)] static extern int nvmlInit_v2();
    [DllImport("nvml.dll"), DefaultDllImportSearchPaths(DllImportSearchPath.System32)] static extern int nvmlShutdown();
    [DllImport("nvml.dll"), DefaultDllImportSearchPaths(DllImportSearchPath.System32)] static extern int nvmlDeviceGetHandleByIndex_v2(uint i, out IntPtr placa);
    [DllImport("nvml.dll"), DefaultDllImportSearchPaths(DllImportSearchPath.System32)] static extern int nvmlDeviceGetTemperature(IntPtr placa, int sensor, out uint v);
    [DllImport("nvml.dll"), DefaultDllImportSearchPaths(DllImportSearchPath.System32)] static extern int nvmlDeviceGetUtilizationRates(IntPtr placa, out Uso v);
    [DllImport("nvml.dll"), DefaultDllImportSearchPaths(DllImportSearchPath.System32)] static extern int nvmlDeviceGetMemoryInfo_v2(IntPtr placa, ref Video v);
    [DllImport("nvml.dll"), DefaultDllImportSearchPaths(DllImportSearchPath.System32)] static extern int nvmlDeviceGetMemoryInfo(IntPtr placa, out VideoAntiga v);
    [DllImport("nvml.dll"), DefaultDllImportSearchPaths(DllImportSearchPath.System32)] static extern int nvmlDeviceGetPowerUsage(IntPtr placa, out uint v);
    [DllImport("nvml.dll"), DefaultDllImportSearchPaths(DllImportSearchPath.System32)] static extern int nvmlDeviceGetFanSpeed(IntPtr placa, out uint v);
    [DllImport("nvml.dll"), DefaultDllImportSearchPaths(DllImportSearchPath.System32)] static extern int nvmlDeviceGetClockInfo(IntPtr placa, int tipo, out uint v);

    readonly ConcurrentQueue<Leitura> fila = new ConcurrentQueue<Leitura>(); ManualResetEvent parar; Thread linha; bool semV2;
    public volatile string Erro = ""; public bool SemNvidia;   // SemNvidia: testes, lê a placa como em um PC com outra marca
    public bool Medindo { get { return linha != null && linha.IsAlive; } }
    public Leitura Proxima() { Leitura l; return fila.TryDequeue(out l) ? l : null; }
    public void Iniciar() {
        if (Medindo) return;
        Erro = ""; parar = new ManualResetEvent(false); var fim = parar;
        linha = new Thread(delegate() { Rodar(fim); }) { IsBackground = true, Priority = ThreadPriority.BelowNormal };
        linha.Start();
    }
    public void Parar() { if (linha == null) return; parar.Set(); linha.Join(1500); linha = null; }

    void Rodar(ManualResetEvent fim) {
        bool ligou = false; IntPtr placa = IntPtr.Zero; int volta = 0; double disco = -1, vida = -1; PlacaPeloWindows outra = null; Contadores uso = null, zonas = new Contadores(@"\Thermal Zone Information(*)\Temperature"); var sensor = new SensorDoSistema();
        try {
            try { ligou = !SemNvidia && nvmlInit_v2() == 0; if (!ligou || nvmlDeviceGetHandleByIndex_v2(0, out placa) != 0) placa = IntPtr.Zero; }
            catch (DllNotFoundException) { } catch (EntryPointNotFoundException) { }   // PC sem placa NVIDIA
            if (placa == IntPtr.Zero) { outra = new PlacaPeloWindows(); uso = new Contadores(@"\GPU Engine(*)\Utilization Percentage"); }
            long o0, k0, u0, o, k, u; GetSystemTimes(out o0, out k0, out u0);
            while (!fim.WaitOne(1000)) {
                var l = new Leitura { Hora = DateTime.Now };
                GetSystemTimes(out o, out k, out u);
                double total = (k - k0) + (u - u0);   // o tempo de núcleo já inclui o ocioso
                if (total > 0) l.Cpu = Math.Max(0, Math.Min(100, 100 * (1 - (o - o0) / total)));
                o0 = o; k0 = k; u0 = u;
                var m = new Memoria(); m.Tam = (uint)Marshal.SizeOf(typeof(Memoria));
                if (GlobalMemoryStatusEx(ref m)) { l.RamTotal = m.Total / 1073741824.0; l.RamLivre = m.Livre / 1073741824.0; l.Ram = 100.0 * (m.Total - m.Livre) / m.Total; }
                if (placa != IntPtr.Zero) LerPlaca(placa, l); else { outra.Ler(l); l.Gpu = uso.PlacaDeVideo(); }
                if (volta++ % 5 == 0) Disco.Ler(out disco, out vida);   // muda devagar: a cada 5 segundos basta
                l.TempDisco = disco; l.VidaDisco = vida; l.TempSistema = sensor.Conferir(zonas.Maior());
                fila.Enqueue(l);
            }
        }
        catch (Exception e) { Erro = e.Message; }
        finally { zonas.Dispose(); if (uso != null) uso.Dispose(); if (outra != null) outra.Dispose(); if (ligou) try { nvmlShutdown(); } catch { } }
    }

    void LerPlaca(IntPtr placa, Leitura l) {
        uint v; Uso uso;
        if (nvmlDeviceGetTemperature(placa, 0, out v) == 0) l.Temp = v;
        if (nvmlDeviceGetUtilizationRates(placa, out uso) == 0) l.Gpu = uso.Gpu;
        if (nvmlDeviceGetPowerUsage(placa, out v) == 0) l.Watts = v / 1000.0;
        if (nvmlDeviceGetFanSpeed(placa, out v) == 0) l.Ventoinha = v;
        if (nvmlDeviceGetClockInfo(placa, 0, out v) == 0) l.Mhz = v;
        if (!semV2) try {
            var n = new Video(); n.Versao = (uint)Marshal.SizeOf(typeof(Video)) | (2u << 24);
            if (nvmlDeviceGetMemoryInfo_v2(placa, ref n) == 0) { l.VramTotal = n.Total / 1073741824.0; l.Vram = n.Usada / 1073741824.0; return; }
            semV2 = true;
        } catch (EntryPointNotFoundException) { semV2 = true; }
        VideoAntiga a;
        if (nvmlDeviceGetMemoryInfo(placa, out a) == 0) { l.VramTotal = a.Total / 1073741824.0; l.Vram = a.Usada / 1073741824.0; }
    }
}
}
'@

function New-EstadoMonitor { @{ Medidor = $null; Ultima = $null; Desde = $null; Maximos = @{}; Avisou = $false } }

# O Windows leva um instante para preparar o medidor. Isso é feito em segundo plano ao abrir o app, para a tela Monitor abrir na hora.
function Start-PreparoMonitor {
    if ($script:PreparoMonitor -or 'CentralDoPC.Medidor' -as [type]) { return }
    $ps = [powershell]::Create()
    [void]$ps.AddScript('param($c) Add-Type -TypeDefinition $c').AddArgument($script:CodigoMonitor)
    $script:PreparoMonitor = @{ PS = $ps; Handle = $ps.BeginInvoke() }
}

function Initialize-Medidor {
    if ($script:PreparoMonitor) {
        try { [void]$script:PreparoMonitor.PS.EndInvoke($script:PreparoMonitor.Handle) } catch { }
        $script:PreparoMonitor.PS.Dispose(); $script:PreparoMonitor = $null
    }
    if (-not ('CentralDoPC.Medidor' -as [type])) { Add-Type -TypeDefinition $script:CodigoMonitor }
}

function Start-Medicao {
    Initialize-Medidor
    if (-not $script:Monitor) { $script:Monitor = New-EstadoMonitor }
    if (-not $script:Monitor.Medidor) { $script:Monitor.Medidor = New-Object CentralDoPC.Medidor }
    if (-not $script:Monitor.Desde) { $script:Monitor.Desde = Get-Date }
    $script:Monitor.Medidor.Iniciar()
}

function Stop-Medicao { if ($script:Monitor -and $script:Monitor.Medidor) { $script:Monitor.Medidor.Parar() } }

# Guarda o maior valor de cada medida e a hora em que aconteceu.
function Update-Maximos($Leitura) {
    foreach ($c in 'Cpu', 'Ram', 'Gpu', 'Temp', 'TempDisco', 'TempSistema') {
        $v = $Leitura.$c; $m = $script:Monitor.Maximos[$c]
        if ($v -ge 0 -and (-not $m -or $v -gt $m.Valor)) { $script:Monitor.Maximos[$c] = @{ Valor = $v; Hora = $Leitura.Hora } }
    }
}

# A partir de quantos graus cada componente está quente e muito quente.
$script:LimitesTemperatura = @{ Temp = 80, 88; TempDisco = 70, 80; TempSistema = 85, 95 }

# Uso alto do processador ou da placa é normal em jogo; só memória cheia e temperatura alta pedem atenção.
function Get-SituacaoMonitor([string]$Medida, [double]$Valor) {
    if ($Valor -lt 0) { return @('', 'NaoVerificado') }
    switch -Wildcard ($Medida) {
        'Ram'  { if ($Valor -ge 95) { @('Cheia', 'Desatualizado') } elseif ($Valor -ge 85) { @('Quase cheia', 'Atencao') } else { @('Com folga', 'EmDia') } }
        'Temp*' { $l = $script:LimitesTemperatura[$Medida]; if ($Valor -ge $l[1]) { @('Muito quente', 'Desatualizado') } elseif ($Valor -ge $l[0]) { @('Quente', 'Atencao') } else { @('Normal', 'EmDia') } }
        default { @('', 'Instalado') }
    }
}

# Junta as temperaturas que este PC informa. A situação geral é a do componente mais quente em relação ao limite dele.
function Get-Temperaturas($Leitura) {
    $itens = @(foreach ($x in @('Temp', 'Placa de vídeo'), @('TempDisco', 'SSD do Windows'), @('TempSistema', 'Sensor da placa-mãe')) {
        $v = $Leitura.($x[0]); if ($v -lt 0) { continue }
        $sit, $nivel = Get-SituacaoMonitor $x[0] $v
        [pscustomobject]@{ Medida = $x[0]; Nome = $x[1]; Valor = $v; Situacao = $sit; Nivel = $nivel }
    })
    $pior = $itens | Sort-Object { @{ EmDia = 0; Atencao = 1; Desatualizado = 2 }[$_.Nivel] } -Descending | Select-Object -First 1
    [pscustomobject]@{ Itens = $itens; Situacao = $(if ($pior) { $pior.Situacao } else { 'Sem leitura neste PC' }); Nivel = $(if ($pior) { $pior.Nivel } else { 'NaoVerificado' }) }
}
