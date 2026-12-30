param([string]$App, [string]$Pasta, [string]$Tema = 'Escuro')
# Teste de internet contra um servidor de mentira neste PC. Para fora só vão alguns pings.
$src = [IO.File]::ReadAllText($App, [Text.Encoding]::UTF8).Replace('$PSScriptRoot', "'$(Split-Path $App)'")
$corpo = $src.Substring($src.IndexOf('$ErrorActionPreference'))
$corpo = $corpo.Substring(0, $corpo.IndexOf('#  Ponto de entrada'))
$Autoteste = $Pasta; $ArquivoTarefa = ''
. ([scriptblock]::Create($corpo))
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$script:ok = 0; $script:ruim = 0
function Check($nome, $cond) { if ($cond) { $script:ok++; "  ok    $nome" } else { $script:ruim++; "  FALHA $nome" } }
function Show-Mensagem([string]$Texto) { $script:msg = $Texto; 'OK' }
function Start-Analise { }
function Esperar { $lim = (Get-Date).AddSeconds(40); while ($script:Tarefas.Count -and (Get-Date) -lt $lim) { [System.Windows.Forms.Application]::DoEvents(); foreach ($t in @($script:Tarefas)) { if ($t.Handle.IsCompleted) { $script:Tarefas.Remove($t); $s = @($t.PS.EndInvoke($t.Handle)); $t.PS.Dispose(); Set-Ocupado $false 'Pronto.'; & $t.AoTerminar $s $null } }; Start-Sleep -Milliseconds 30 } }
function Foto($n) { [System.Windows.Forms.Application]::DoEvents(); $f.Refresh(); $b = [CentralDoPC.Tema]::Foto($f); $b.Save("$Pasta\$n.png"); $b.Dispose() }
Initialize-App
New-JanelaPrincipal; $f = $script:UI.Form; $f.Show()
$script:UI.Relogio.Interval = 2147483647   # quem conclui os trabalhos é o Esperar
$script:UI.Abas.SelectedTab = $script:UI.AbaInternet
Add-Type -TypeDefinition $script:CodigoInternet
Add-Type -TypeDefinition @'
using System; using System.IO; using System.Net; using System.Threading;
public static class Falso {
    public static long Recebeu, Pedidos; static HttpListener h;
    public static void Ligar(int porta) {
        h = new HttpListener(); h.Prefixes.Add("http://localhost:" + porta + "/"); h.Start();
        new Thread(delegate() { while (h.IsListening) try { var c = h.GetContext(); ThreadPool.QueueUserWorkItem(delegate { Responder(c); }); } catch { return; } }) { IsBackground = true }.Start();
    }
    static void Responder(HttpListenerContext c) {
        try {
            Interlocked.Increment(ref Pedidos); var b = new byte[65536]; int m;
            if (c.Request.Url.AbsolutePath.StartsWith("/ruim")) { c.Response.StatusCode = 500; c.Response.Close(); return; }
            if (c.Request.HttpMethod == "POST") { while ((m = c.Request.InputStream.Read(b, 0, b.Length)) > 0) Interlocked.Add(ref Recebeu, m); c.Response.Close(); return; }
            long n = long.Parse(c.Request.QueryString["bytes"]); c.Response.ContentLength64 = n;
            for (; n > 0; n -= m) { m = (int)Math.Min(n, b.Length); c.Response.OutputStream.Write(b, 0, m); Thread.Sleep(5); }   // no máximo uns 100 Mbps por conexão
            c.Response.Close();
        } catch { }
    }
    public static void Desligar() { h.Stop(); }
}
'@
$porta = 0; foreach ($p in 47811..47830) { try { [Falso]::Ligar($p); $porta = $p; break } catch { } }
try {
    '1) ping'
    $t = New-Object CentralDoPC.TesteInternet
    $r = $t.Pingar('127.0.0.1', 12, 10); Check 'este PC responde sem perda' ($r.Perda -eq 0 -and $r.Enviados -eq 12 -and $r.Media -ge 0 -and $r.Media -lt 20)
    $r = $t.Pingar('192.0.2.1', 2, 10); Check 'endereço que não existe: perda total, sem inventar ping' ($r.Perda -eq 100 -and $r.Media -eq -1)

    '2) velocidade'
    $t = New-Object CentralDoPC.TesteInternet; $t.Alvos = @('127.0.0.1'); $t.Quantos = 5; $t.Segundos = 4; $t.LimiteBaixar = 1000MB; $t.LimiteEnviar = 60MB; $t.Servidor = "http://localhost:$porta"
    $r = [Diagnostics.Stopwatch]::StartNew(); $t.Rodar($true); $seg = $r.Elapsed.TotalSeconds
    "     download $($t.Baixar.ToString('0')) Mbps, envio $($t.Enviar.ToString('0')) Mbps, usou $([int]($t.Usados / 1MB)) MB em $($seg.ToString('0.0')) s"
    Check 'mede download e envio' ($t.Baixar -gt 20 -and $t.Baixar -lt 450 -and $t.Enviar -gt 20 -and -not $t.ErroVelocidade)
    Check 'para no tempo combinado' ($seg -lt 20)
    Check "respeita o limite de dados do envio ($([int]([Falso]::Recebeu / 1MB)) MB de 60)" ([Falso]::Recebeu -le 60MB)
    Check 'mede o ping com a internet ocupada' ($t.PingOcupado -ge 0)
    $t = New-Object CentralDoPC.TesteInternet; $t.Alvos = @('127.0.0.1'); $t.Quantos = 2; $t.Segundos = 2; $t.Servidor = "http://localhost:$porta/ruim"; $t.Rodar($true)
    Check 'servidor com defeito: diz que não mediu' ($t.Baixar -eq -1 -and $t.Enviar -eq -1 -and $t.ErroVelocidade)
    $t = New-Object CentralDoPC.TesteInternet; $t.Cancelar = $true; $r.Restart(); $t.Rodar($true); Check 'cancelar para logo' ($r.Elapsed.TotalSeconds -lt 3)

    '3) o que cada resultado quer dizer'
    $sim = { param($h) $x = New-Object CentralDoPC.TesteInternet; $x.TemRede = $true; $x.Enlace = 1000; foreach ($k in $h.Keys) { $x.$k = $h[$k] }; $x }
    $png = { param($m, $v, $perda) $x = New-Object CentralDoPC.Pings; $x.Media = $m; $x.Variacao = $v; $x.Perda = $perda; $x.Pior = $m + 3 * $v; $x.Enviados = 50; $x }
    $ver = { param($t, $nome) (Get-ParecerInternet $t | Where-Object Nome -eq $nome).Nivel }
    $boa = & $sim @{ Casa = & $png 1 0 0; Fora = & $png 10 1 0; PingOcupado = 25; Baixar = 400; Enviar = 200 }
    Check 'tudo bom' ((Get-ConclusaoInternet @(Get-ParecerInternet $boa))[0] -eq 'Sua internet está boa.')
    $pessima = & $sim @{ SemFio = $true; Enlace = 72; Casa = & $png 24 18 6; Fora = & $png 130 45 8; PingOcupado = 480; Baixar = 6; Enviar = 1.2 }
    Check 'tudo ruim' (@('Do PC até o roteador', 'Ping', 'Perda de pacotes', 'Variação do ping', 'Ping com a internet ocupada', 'Download', 'Envio' | Where-Object { (& $ver $pessima $_) -ne 'Desatualizado' }).Count -eq 0)
    Check 'perda que começa em casa aponta para casa' ((Get-ParecerInternet $pessima | Where-Object Nome -eq 'Perda de pacotes').Texto -like '*roteador*')
    $fora = & $sim @{ Casa = & $png 1 0 0; Fora = & $png 12 1 4 }; Check 'perda só lá fora aponta para o provedor' ((Get-ParecerInternet $fora | Where-Object Nome -eq 'Perda de pacotes').Texto -like '*provedor*')
    Check 'sem rede' ((& $ver (& $sim @{ TemRede = $false }) 'Conexão') -eq 'Desatualizado')
    $mudo = New-Object CentralDoPC.Pings; Check 'ping bloqueado, mas com internet, não é defeito' ((& $ver (& $sim @{ Fora = $mudo; Baixar = 100; Enviar = 50 }) 'Ping') -eq 'NaoVerificado')
    Check 'na rede, mas sem internet' ((& $ver (& $sim @{ Fora = $mudo }) 'Ping') -eq 'Desatualizado')
    Check 'cabo que limita em 100 Mbps' ((& $ver (& $sim @{ Enlace = 100; Baixar = 94; Fora = & $png 10 1 0 }) 'Conexão') -eq 'Atencao')

    '4) tela'
    Start-TesteInternet $false
    Check 'durante o teste os botões ficam travados' ($script:Ocupado -and $script:UI.EstadoInternet.Text -like '*...')
    Esperar
    Check 'só o ping: mostra a conclusão e não gasta dados' ($script:UI.GradeInternet.Rows.Count -ge 2 -and -not $script:UI.RelogioInternet.Enabled -and $script:Internet.Teste.Usados -eq 0 -and $script:UI.EstadoInternet.Text -like '*Testado às*')
    $script:Internet.Teste = $boa; $boa.Usados = 560MB; Complete-TesteInternet @() $null; Foto 'internet_boa'
    $script:Internet.Teste = $pessima; Complete-TesteInternet @() $null
    Check 'cartões com situação' ($script:UI.CartoesInternet['Ping'].Situacao -eq 'Problema' -and $script:UI.CartoesInternet['Download'].Valor -eq "$((6.0).ToString('0.0')) Mbps" -and $script:UI.EstadoInternet.Text -like 'Tem problema: *')
    $f.Size = $f.MinimumSize; Foto 'internet_ruim_mini'
}
finally { $f.Close(); $f.Dispose(); [Falso]::Desligar() }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
