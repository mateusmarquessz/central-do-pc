param([string]$App, [string]$Pasta, [string]$Tema = 'Escuro')
# Saúde do PC: lê os registros de verdade (sem mudar nada) e testa cada situação com eventos de mentira.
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
Initialize-Medidor
$agora = Get-Date
$ev = { param($tipo, $id, $diasAtras, $dados = @{}) [pscustomobject]@{ Tipo = $tipo; Id = $id; Quando = $agora.AddDays(-$diasAtras); Dados = $dados } }
$disco = { param($windows, $h, $tipo = 'SSD', $sistema = $true) $m = New-Object CentralDoPC.SaudeDisco; foreach ($k in $h.Keys) { $m.$k = $h[$k] }; [pscustomobject]@{ Nome = 'DISCO TESTE'; Tipo = $tipo; Ligacao = 'NVMe'; GB = 1000; Windows = $windows; Sistema = $sistema; Smart = $m } }
$sim = { param($eventos, $discos = @(& $disco 'Healthy' @{ Critico = 0; Usado = 6; Reserva = 100; ReservaMinima = 10; ErrosDeDados = 0; GravadoTB = 19; Horas = 3865 }), $falhas = @()) [pscustomobject]@{ Dias = 30; Eventos = @($eventos); Discos = @($discos); Nota = 7.5; Falhas = $falhas } }
$ver = { param($s, $nome) (Get-ParecerSaude $s | Where-Object Nome -eq $nome).Nivel }
try {
    '1) leitura de verdade'
    $r = [Diagnostics.Stopwatch]::StartNew(); $s = & $script:BlocoSaude 30
    "     $($s.Eventos.Count) registros e $($s.Discos.Count) disco(s) em $($r.Elapsed.TotalSeconds.ToString('0.0')) s"
    Check 'leu todos os registros' ($s.Falhas.Count -eq 0)
    $win = @(try { Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41; StartTime = (Get-Date).AddDays(-30) } -ErrorAction Stop } catch { }).Count
    Check 'desligamentos: mesma conta do Windows' (@($s.Eventos | Where-Object Tipo -eq 'Queda').Count -eq $win)
    Check 'todos os discos aparecem' ($s.Discos.Count -eq @(Get-PhysicalDisk).Count)
    $nvme = @($s.Discos | Where-Object Ligacao -eq 'NVMe'); Check 'SSD NVMe conta o desgaste' (-not $nvme -or ($nvme[0].Smart.Usado -ge 0 -and $nvme[0].Smart.GravadoTB -gt 0 -and $nvme[0].Smart.Horas -gt 0))

    '2) cada situação'
    $limpo = & $sim @(); Check 'PC sem nada registrado: tudo bom' (-not (Get-ParecerSaude $limpo | Where-Object Nivel -ne 'EmDia'))
    Check 'queda de um dia só pede atenção' ((& $ver (& $sim @((& $ev 'Queda' 41 1 @{ BugcheckCode = '0' }), (& $ev 'Queda' 41 1 @{ BugcheckCode = '0' }))) 'Desligamentos inesperados') -eq 'Atencao')
    Check 'quedas em 3 dias são problema' ((& $ver (& $sim @(1, 5, 9 | ForEach-Object { & $ev 'Queda' 41 $_ @{ BugcheckCode = '0' } })) 'Desligamentos inesperados') -eq 'Desatualizado')
    $azul = & $sim @((& $ev 'Queda' 41 2 @{ BugcheckCode = '59' }), (& $ev 'TelaAzul' 1001 2))
    Check 'tela azul conta uma vez e não vira queda' ((Get-ParecerSaude $azul | Where-Object Nome -eq 'Telas azuis').Tem -like '1 vez,*' -and (& $ver $azul 'Desligamentos inesperados') -eq 'EmDia')
    Check 'hardware: corrigido é atenção, grave é problema' ((& $ver (& $sim @(& $ev 'Hardware' 17 1)) 'Erros de hardware') -eq 'Atencao' -and (& $ver (& $sim @(& $ev 'Hardware' 18 1)) 'Erros de hardware') -eq 'Desatualizado')
    $loja = @{ updateTitle = 'App'; serviceGuid = '{855e8a7c-ecb4-4ca3-b045-1dfa50104289}' }; $win11 = @{ updateTitle = 'KB1'; serviceGuid = '{x}' }
    Check 'falha de app da Loja não conta' ((& $ver (& $sim @(& $ev 'Atualizacao' 20 1 $loja)) 'Atualizações do Windows') -eq 'EmDia')
    Check 'falhou e depois instalou: resolvido' ((& $ver (& $sim @((& $ev 'Atualizacao' 20 3 $win11), (& $ev 'Atualizacao' 19 1 $win11))) 'Atualizações do Windows') -eq 'EmDia')
    Check 'instalou e depois falhou: pendente' ((& $ver (& $sim @((& $ev 'Atualizacao' 19 3 $win11), (& $ev 'Atualizacao' 20 1 $win11))) 'Atualizações do Windows') -eq 'Atencao')
    Check 'programa que trava sempre' ((& $ver (& $sim @(1..6 | ForEach-Object { & $ev 'Programa' 1000 $_ @{ '0' = 'jogo.exe' } })) 'Programas que travaram') -eq 'Atencao')
    Check 'disco: falhando, gasto e com erros' (((@{ Critico = 1 }, @{ Critico = 0; Usado = 95 }, @{ Critico = 0; Usado = 5; ErrosDeDados = 3 } | ForEach-Object { & $ver (& $sim @() @(& $disco 'Healthy' $_)) 'SSD do Windows' }) -join ',') -eq 'Desatualizado,Atencao,Atencao')
    Check 'aviso do próprio Windows vale para qualquer disco' ((& $ver (& $sim @() @(& $disco 'Unhealthy' @{} 'HDD' $false)) 'HD') -eq 'Desatualizado')
    Check 'registro bloqueado não vira "tudo bem"' ((& $ver (& $sim @() @(& $disco 'Healthy' @{ Usado = 1 }) @('Hardware')) 'Erros de hardware') -eq 'NaoVerificado')

    '3) tela'
    $script:UI.Abas.SelectedTab = $script:UI.AbaSaude
    Check 'abrir a tela já começa a verificar' ($script:SaudeLendo)
    Esperar; Check 'mostrou o resultado' ($script:Saude -and $script:UI.GradeSaude.Rows.Count -ge 7 -and $script:UI.EstadoSaude.Text -notlike '*System.*')
    $tudo = & $sim @((1, 4, 8 | ForEach-Object { & $ev 'Queda' 41 $_ @{ BugcheckCode = '0' } }), (& $ev 'TelaAzul' 1001 2), (& $ev 'Hardware' 18 3), (& $ev 'Disco' 7 3), (& $ev 'Video' 4101 1), (& $ev 'Atualizacao' 20 1 $win11), (1..6 | ForEach-Object { & $ev 'Programa' 1000 $_ @{ '0' = 'jogo.exe' } }) | ForEach-Object { $_ }) @(& $disco 'Healthy' @{ Critico = 1; Usado = 97; GravadoTB = 310; Horas = 21000 })
    Complete-Saude @($tudo) $null
    Check 'o pior vem primeiro e cada linha tem o que fazer' ($script:UI.GradeSaude.Rows[0].Tag.Nivel -eq 'Desatualizado' -and -not ($script:UI.GradeSaude.Rows | Where-Object { -not $_.Cells['Acao'].Value }))
    Check 'cartões' ($script:UI.CartoesSaude['Desligamentos'].Valor -eq '3' -and $script:UI.CartoesSaude['Disco do Windows'].Situacao -eq 'Problema')
    $f.Size = $f.MinimumSize; Foto 'saude_mini'
}
finally { $f.Close(); $f.Dispose() }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
