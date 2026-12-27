param([string]$App, [string]$Pasta, [string]$Tema = 'Escuro')
# Confere o Monitor contra as medições do próprio Windows e do nvidia-smi, e testa a tela com leituras simuladas.
$src = [IO.File]::ReadAllText($App, [Text.Encoding]::UTF8).Replace('$PSScriptRoot', "'$(Split-Path $App)'")
$corpo = $src.Substring($src.IndexOf('$ErrorActionPreference'))
$corpo = $corpo.Substring(0, $corpo.IndexOf('#  Ponto de entrada'))
$Autoteste = $Pasta; $ArquivoTarefa = ''
. ([scriptblock]::Create($corpo))
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$script:ok = 0; $script:ruim = 0
function Check($nome, $cond) { if ($cond) { $script:ok++; "  ok    $nome" } else { $script:ruim++; "  FALHA $nome" } }
function Bombear([double]$Seg) { $f = (Get-Date).AddSeconds($Seg); while ((Get-Date) -lt $f) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 40 } }
function Media($l, $c) { ($l | Measure-Object $c -Average).Average }
Initialize-App
New-JanelaPrincipal
$f = $script:UI.Form; $f.StartPosition = 'Manual'; $f.Location = New-Object System.Drawing.Point(-20000, -20000); $f.ShowInTaskbar = $false
# A janela aparece sem disparar a análise: só o Monitor interessa aqui.
function Start-Analise { }; function Import-Backup { }; function Import-ModoJogo { }
$f.Show(); $script:UI.Relogio.Stop()
try {
    '1) ligar'
    $ate = (Get-Date).AddSeconds(15); while (-not $script:Monitor -and (Get-Date) -lt $ate) { Bombear 0.1 }
    Check 'começa sozinho, sem abrir a tela' ($script:Monitor -and $script:UI.Abas.SelectedTab -ne $script:UI.AbaMonitor)
    $script:UI.Abas.SelectedTab = $script:UI.AbaMonitor
    $ate = (Get-Date).AddSeconds(10); $n = $script:UI.Graficos.Cpu.Pontos; while ($script:UI.Graficos.Cpu.Pontos -eq $n -and (Get-Date) -lt $ate) { Bombear 0.05 }   # conta a partir de uma leitura: ligar a placa pode demorar com um jogo aberto
    $n = $script:UI.Graficos.Cpu.Pontos; Bombear 4.5
    Check 'medindo uma vez por segundo' (($script:UI.Graficos.Cpu.Pontos - $n) -in 4, 5)
    "     em 4,5 segundos: $($script:UI.Graficos.Cpu.Pontos - $n) leituras"
    Check 'sem erro' ($script:Monitor.Medidor.Erro -eq '')

    '2) números iguais aos do Windows'
    # Carga conhecida: ocupa 4 threads por alguns segundos.
    $med = New-Object CentralDoPC.Medidor; $med.Iniciar()
    $carga = 1..4 | ForEach-Object { $p = [powershell]::Create().AddScript('$f=(Get-Date).AddSeconds(8);while((Get-Date) -lt $f){for($i=0;$i -lt 20000;$i++){}}'); [pscustomobject]@{ P = $p; H = $p.BeginInvoke() } }
    # O contador bruto do Windows, lido no começo e no fim, cobre o mesmo intervalo das leituras do app. Assim um jogo aberto não atrapalha a comparação.
    $bruto = { $x = Get-CimInstance Win32_PerfRawData_PerfOS_Processor -Filter "Name='_Total'"; [pscustomobject]@{ Parado = [double]$x.PercentProcessorTime; Tempo = [double]$x.Timestamp_Sys100NS; Hora = Get-Date } }
    Start-Sleep -Milliseconds 900; $c0 = & $bruto; Start-Sleep -Milliseconds 6000; $c1 = & $bruto
    $win = 100 * (1 - ($c1.Parado - $c0.Parado) / ($c1.Tempo - $c0.Tempo))
    $os = Get-CimInstance Win32_OperatingSystem
    $smi = if (Test-Path "$env:windir\System32\nvidia-smi.exe") { (& "$env:windir\System32\nvidia-smi.exe" --query-gpu=temperature.gpu,memory.used,memory.total,fan.speed --format=csv,noheader,nounits) -split ',\s*' }
    $l = @(while ($x = $med.Proxima()) { $x }); $med.Parar()
    foreach ($c in $carga) { [void]$c.P.EndInvoke($c.H); $c.P.Dispose() }
    $u = $l[-1]; $meu = Media @($l | Where-Object { $_.Hora -gt $c0.Hora.AddSeconds(0.5) -and $_.Hora -le $c1.Hora.AddSeconds(0.5) }) Cpu
    "     processador: app $($meu.ToString('0.0'))%  Windows $($win.ToString('0.0'))%"
    "     memória: app $($u.Ram.ToString('0.0'))%  Windows $((100 * (1 - $os.FreePhysicalMemory / $os.TotalVisibleMemorySize)).ToString('0.0'))%"
    "     placa: app $($u.Temp) C, $([int]($u.Vram * 1024)) de $([int]($u.VramTotal * 1024)) MB, ventoinha $($u.Ventoinha)%, $($u.Watts) W, $($u.Mhz) MHz   nvidia-smi $($smi -join ' / ')"
    Check 'processador (até 8 pontos)' ([math]::Abs($meu - $win) -le 8)
    Check 'memória (até 2 pontos)' ([math]::Abs($u.Ram - 100 * (1 - $os.FreePhysicalMemory / $os.TotalVisibleMemorySize)) -le 2)
    if ($smi) {
        $ptbr = [Globalization.CultureInfo]::InvariantCulture
        # Com um jogo aberto a temperatura oscila: vale a leitura mais próxima entre as três do mesmo momento.
        Check 'temperatura (até 2 graus)' ((@($l | Select-Object -Last 3 | ForEach-Object { [math]::Abs($_.Temp - [double]::Parse($smi[0], $ptbr)) }) | Measure-Object -Minimum).Minimum -le 2)
        Check 'memória de vídeo (até 100 MB)' ([math]::Abs($u.Vram * 1024 - [double]::Parse($smi[1], $ptbr)) -le 100)
        Check 'total de vídeo igual' ([math]::Abs($u.VramTotal * 1024 - [double]::Parse($smi[2], $ptbr)) -le 1)
    }

    # A mesma placa lida pelo caminho das outras marcas (AMD e Intel), que não usa nada da NVIDIA.
    $med = New-Object CentralDoPC.Medidor; $med.SemNvidia = $true; $med.Iniciar(); Start-Sleep -Milliseconds 4300
    $smi2 = if ($smi) { [double]::Parse((& "$env:windir\System32\nvidia-smi.exe" --query-gpu=temperature.gpu --format=csv,noheader,nounits), [Globalization.CultureInfo]::InvariantCulture) }
    $l = @(while ($x = $med.Proxima()) { $x }); $med.Parar(); $o = $l[-1]
    "     pelo Windows: placa $($o.Temp) C, uso $($o.Gpu.ToString('0'))%, ventoinha $($o.Rpm) rpm; SSD $($o.TempDisco) C, vida usada $($o.VidaDisco)%"
    if ($smi) { Check 'placa pelo Windows: temperatura (até 3 graus) e uso' ([math]::Abs($o.Temp - $smi2) -le 3 -and $o.Gpu -ge 0 -and $o.Gpu -le 100) }
    $nvme = @(Get-PhysicalDisk | Where-Object BusType -eq 'NVMe').Count
    Check 'SSD: temperatura e vida usada possíveis' (-not $nvme -or ($o.TempDisco -ge 10 -and $o.TempDisco -le 95 -and $o.VidaDisco -ge 0))

    '3) pausar e continuar'
    Switch-Monitor; $n = $script:UI.Graficos.Cpu.Pontos; Bombear 2.2
    Check 'pausado não mede' ($script:UI.Graficos.Cpu.Pontos -eq $n -and $script:UI.PausaMonitor.Text -eq 'Continuar' -and -not $script:Monitor.Medidor.Medindo)
    Switch-Monitor; Bombear 2.6
    Check 'continua de onde parou' ($script:UI.Graficos.Cpu.Pontos -gt $n -and $script:UI.PausaMonitor.Text -eq 'Pausar')
    $script:UI.Abas.SelectedIndex = 0; $n = $script:UI.Graficos.Cpu.Pontos; Bombear 2.2
    Check 'mede também em outra tela' ($script:UI.Graficos.Cpu.Pontos -gt $n)

    '4) peso do Monitor'
    $eu = Get-Process -Id $PID; $a = $eu.TotalProcessorTime.TotalMilliseconds; $script:UI.Abas.SelectedTab = $script:UI.AbaMonitor
    $r = [Diagnostics.Stopwatch]::StartNew()
    while ($r.ElapsedMilliseconds -lt 6000) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 100 }
    $eu.Refresh(); $gasto = ($eu.TotalProcessorTime.TotalMilliseconds - $a) / $r.ElapsedMilliseconds / [Environment]::ProcessorCount * 100
    "     com a tela aberta: $($gasto.ToString('0.00'))% do processador"
    Check 'gasta menos de 1% do processador' ($gasto -lt 1)
    Switch-Monitor

    '5) leituras simuladas'
    $sim = { param($t, $cpu, $ram, $gpu, $temp) $x = New-Object CentralDoPC.Leitura; $x.Hora = $t; $x.Cpu = $cpu; $x.Ram = $ram; $x.RamTotal = 16; $x.RamLivre = 16 * (100 - $ram) / 100; $x.Gpu = $gpu; $x.Temp = $temp; if ($gpu -ge 0) { $x.Vram = 5.2; $x.VramTotal = 8; $x.Mhz = 2475; $x.Ventoinha = 58; $x.Watts = 97 }; $x }
    $usar = { param($x) Update-Maximos $x; foreach ($c in $script:UI.Graficos.Keys) { $script:UI.Graficos[$c].Somar($x.Hora, $x.$c) }; $script:Monitor.Ultima = $x; Show-Leitura $x }
    Check 'situações da temperatura' ((@(40, 79, 80, 87, 88, -1 | ForEach-Object { (Get-SituacaoMonitor 'Temp' $_)[0] }) -join ',') -eq 'Normal,Normal,Quente,Quente,Muito quente,')
    Check 'limites do SSD são outros' ((@(69, 70, 80 | ForEach-Object { (Get-SituacaoMonitor 'TempDisco' $_)[0] }) -join ',') -eq 'Normal,Quente,Muito quente')
    $s1 = New-Object CentralDoPC.SensorDoSistema; $fixo = @(301, 301, 301 | ForEach-Object { $s1.Conferir($_) }); $s2 = New-Object CentralDoPC.SensorDoSistema; $vivo = @(320, 321, 321 | ForEach-Object { $s2.Conferir($_) })
    Check 'sensor da placa-mãe que nunca muda é ignorado' (($fixo -join ',') -eq '-1,-1,-1' -and ($vivo -join ',') -eq '-1,48,48')
    $x = New-Object CentralDoPC.Leitura; $x.Temp = 60; $x.TempDisco = 74; Show-Leitura $x
    Check 'temperatura geral é a do pior componente' ($script:UI.Faixa.Situacao -eq 'Quente' -and ($script:UI.Faixa.Valores -join ',') -eq '60 °C,74 °C' -and -not $script:UI.Graficos.TempSistema.Visible)
    $x.TempSistema = 50; Show-Leitura $x; [System.Windows.Forms.Application]::DoEvents()
    Check 'o gráfico da placa-mãe aparece quando há sensor' ($script:UI.Graficos.TempSistema.Width -gt 200)
    Show-Leitura (New-Object CentralDoPC.Leitura); Check 'sem nenhum sensor, avisa' ($script:UI.Faixa.Situacao -like 'Sem leitura*' -and $script:UI.Faixa.Nomes.Count -eq 0)
    Check 'situações da memória' ((@(50, 85, 95 | ForEach-Object { (Get-SituacaoMonitor 'Ram' $_)[0] }) -join ',') -eq 'Com folga,Quase cheia,Cheia')
    foreach ($g in $script:UI.Graficos.Values) { $g.Limpar() }; Reset-MaximosMonitor; $script:Monitor.Maximos = @{}
    $agora = Get-Date; $rnd = New-Object Random 7
    foreach ($s in 4000..0) {   # mais que a capacidade, com uma pausa de 5 minutos no meio
        if ($s -le 1500 -and $s -ge 1200) { continue }
        $jogo = $s -lt 3000
        $x = & $sim $agora.AddSeconds(-$s) $(if ($s -eq 700) { 100 } elseif ($jogo) { 38 + $rnd.Next(18) } else { 5 + $rnd.Next(8) }) $(if ($jogo) { 84 + $rnd.Next(3) } else { 52 }) $(if ($jogo) { 88 + $rnd.Next(11) } else { 2 }) $(if ($jogo) { [math]::Min(74, 38 + (3000 - $s) / 12) + $rnd.Next(2) } else { 38 })
        Update-Maximos $x; foreach ($c in $script:UI.Graficos.Keys) { $script:UI.Graficos[$c].Somar($x.Hora, $x.$c) }
    }
    $script:Monitor.Ultima = $x; Show-Leitura $x
    Check 'guarda só a última hora' ($script:UI.Graficos.Cpu.Pontos -eq 3700)
    Check 'máximo e hora do pico' ($script:UI.Graficos.Cpu.Maximo -eq "Máximo: 100% às $($agora.AddSeconds(-700).ToString('HH:mm'))")
    foreach ($p in 60, 600, 3600) {
        Set-PeriodoMonitor $p; [System.Windows.Forms.Application]::DoEvents(); $f.Refresh()
        $b = [CentralDoPC.Tema]::Foto($f); $b.Save("$Pasta\monitor_$p.png"); $b.Dispose()
    }
    Check 'período escolhido fica marcado' ((@($script:UI.PeriodosMonitor | Where-Object Selecionado).Tag -join ',') -eq '3600')
    # Ponteiro em cima do gráfico: mostra hora e valor.
    $gr = $script:UI.Graficos.Temp; $mm = $gr.GetType().GetMethod('OnMouseMove', [Reflection.BindingFlags]'NonPublic,Instance')
    $ev = [System.Windows.Forms.MouseEventArgs](New-Object System.Windows.Forms.MouseEventArgs('None', 0, [int]($gr.Width * 0.5), 100, 0)); $mm.Invoke($gr, [object[]]@($ev.PSObject.BaseObject)); Set-PeriodoMonitor 600
    $f.Size = $f.MinimumSize; $f.Refresh(); $b = [CentralDoPC.Tema]::Foto($f); $b.Save("$Pasta\monitor_mini.png"); $b.Dispose()
    $menu = $script:UI.StatusTexto.Parent
    Check 'menu inteiro visível no tamanho mínimo' (@($menu.Controls | Where-Object { $_.Visible -and $_.Text -and ($_.Bottom -gt $menu.ClientSize.Height -or $_.Height -lt 20) }).Count -eq 0)
    Reset-MaximosMonitor
    Check 'zerar recomeça do valor atual' ($script:Monitor.Maximos.Cpu.Valor -eq $x.Cpu -and $script:UI.Graficos.Cpu.Maximo -notlike '*100%*')

    '6) aviso de temperatura'
    $script:AvisosTemperatura = @{}; $t0 = Get-Date
    $avisar = { param($de, $ate, $temp, $disco = -1) @(foreach ($s in $de..$ate) { $x = New-Object CentralDoPC.Leitura; $x.Hora = $t0.AddSeconds($s); $x.Temp = $temp; $x.TempDisco = $disco; Get-AvisosTemperatura $x }) }
    Check 'pico rápido não avisa' (@(& $avisar 0 8 92).Count -eq 0 -and @(& $avisar 9 12 86).Count -eq 0)
    Check 'muito quente por 10 segundos avisa uma vez' (@(& $avisar 20 28 90).Count -eq 0 -and @(& $avisar 29 29 90).Count -eq 1 -and @(& $avisar 30 200 91).Count -eq 0)
    Check 'continua quente: repete só depois de 10 minutos' (@(& $avisar 201 640 91).Count -eq 1)
    Check 'esfriou e esquentou de novo: avisa' (@(& $avisar 641 650 60).Count -eq 0 -and @(& $avisar 651 660 90).Count -eq 1)
    Check 'o SSD tem o próprio limite' ((& $avisar 700 709 60 81).Nome -eq 'SSD do Windows')
    Show-AvisoTemperatura ([pscustomobject]@{ Medida = 'Temp'; Nome = 'Placa de vídeo'; Valor = 91.0 }); [System.Windows.Forms.Application]::DoEvents()
    $av = $script:UI.Aviso; $b = New-Object System.Drawing.Bitmap($av.Width, $av.Height); $av.DrawToBitmap($b, $av.ClientRectangle); $b.Save("$Pasta\aviso.png")
    Check 'o quadro sai desenhado, com a faixa colorida' ($b.GetPixel(2, 30).ToArgb() -eq $script:Cores.Desatualizado.ToArgb() -and $b.GetPixel($b.Width - 10, $b.Height - 6).ToArgb() -eq [CentralDoPC.Tema]::Cartao.ToArgb()); $b.Dispose()
    $cp = $av.GetType().GetProperty('CreateParams', [Reflection.BindingFlags]'NonPublic,Instance').GetValue($av, $null)
    Check 'aparece por cima sem tirar o foco do jogo' ($av.Visible -and ($cp.ExStyle -band 0x08000008) -eq 0x08000008 -and [System.Windows.Forms.Form]::ActiveForm -ne $av)
    Show-AvisoTemperatura ([pscustomobject]@{ Medida = 'Temp'; Nome = 'Placa de vídeo'; Valor = 90.0 }) -Exemplo; Check 'um aviso novo fecha o anterior' ($av.IsDisposed -and $script:UI.Aviso.Visible)
    $script:UI.BotaoAviso.PerformClick(); $script:Preferencias = $null; Import-Preferencias
    Check 'desligar fica guardado' (-not $script:Preferencias.AvisoTemperatura -and $script:UI.BotaoAviso.Text -like '*desligado')

    '7) PC sem placa NVIDIA'
    foreach ($g in $script:UI.Graficos.Values) { $g.Limpar() }; $script:Monitor.Maximos = @{}
    & $usar (& $sim (Get-Date) 20 50 -1 -1); $f.Refresh()
    Check 'mostra Sem leitura e não quebra' ($script:UI.Graficos.Temp.Valor -eq 'Sem leitura' -and $script:UI.Graficos.Temp.Pontos -eq 0 -and $script:UI.Graficos.Temp.Maximo -eq '' -and $script:UI.Graficos.Cpu.Valor -eq '20%')

    '8) fechar'
    Switch-Monitor; $medidor = $script:Monitor.Medidor; $f.Close()
    Check 'fechar o app encerra a medição e o aviso' ($script:UI.Aviso.IsDisposed -and -not $medidor.Medindo -and -not $script:UI.RelogioMonitor.Enabled)
}
finally { Stop-Medicao; $f.Dispose() }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
