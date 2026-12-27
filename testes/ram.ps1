param([string]$App, [string]$Pasta, [string]$Tema = 'Escuro')
# Teste de RAM com pouca memória e defeitos simulados. Não reinicia nem abre o teste do Windows.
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
$ui = $script:UI
try {
    '1) o teste, com 256 MB'
    $c = New-Object System.CodeDom.Compiler.CompilerParameters; $c.CompilerOptions = '/unsafe /optimize+'; $c.ReferencedAssemblies.AddRange(@('System.dll', 'System.Core.dll')); $c.GenerateInMemory = $true
    if (-not ('CentralDoPC.TesteRam' -as [type])) { Add-Type -TypeDefinition $script:CodigoRam -CompilerParameters $c }
    $livre = { [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024) }
    $novo = { param($h) $x = New-Object CentralDoPC.TesteRam; $x.LimiteMB = 256; $x.FolgaMB = 300; $x.Segundos = 1; foreach ($k in $h.Keys) { $x.$k = $h[$k] }; $x }
    $antes = & $livre; $r = & $novo @{}; $r.Rodar(); $bom = $r
    "     $($r.Bytes / 1MB) MB, $($r.Voltas) volta(s) em $($r.Durou.ToString('0.0')) s"
    Check 'memória boa: nenhum erro' ($r.Erros -eq 0 -and $r.Bytes -eq 256MB -and $r.Voltas -ge 1 -and -not $r.Parado)
    Check 'devolve a memória no fim' (($antes - (& $livre)) -lt 200)
    $r = & $novo @{ SimularEm = 5; SimularBits = 1 }; $r.Rodar(); $comErro = $r
    Check 'um bit trocado é achado, com o valor certo e o errado' ($r.Erros -ge 1 -and (($r.Esperado -bxor $r.Veio) -eq 1))
    $r = & $novo @{ SimularEm = 33554431; SimularBits = [uint64]::Parse('9223372036854775808') }; $r.Rodar()   # a última posição dos 256 MB, o último bit
    Check 'acha também na última posição' ($r.Erros -ge 1)
    Check 'com erro, para na primeira volta' ($r.Voltas -eq 1)
    $r = & $novo @{ FolgaMB = 99999999 }; $r.Rodar(); $sem = $r; Check 'sem memória livre: não testa e não inventa resultado' ($r.Bytes -eq 0 -and $r.Voltas -eq 0)
    $r = & $novo @{ Segundos = 60 }; $rel = [Diagnostics.Stopwatch]::StartNew(); $ps = [powershell]::Create().AddScript('param($x) $x.Rodar()').AddArgument($r); $hd = $ps.BeginInvoke(); Start-Sleep -Milliseconds 700; $r.Cancelar = $true; [void]$ps.EndInvoke($hd); $ps.Dispose()
    Check "parar é rápido ($($rel.Elapsed.TotalSeconds.ToString('0.0')) s)" ($rel.Elapsed.TotalSeconds -lt 3 -and $r.Parado)

    '2) o que cada resultado quer dizer'
    $w = { param($id) [pscustomobject]@{ Id = $id; Quando = [datetime]'2026-12-20' } }
    $n = { param($t, $win, $nome) (Get-ParecerRam $t $win 16000 | Where-Object Nome -eq $nome).Nivel }
    Check 'boa, ruim, sem memória' ((& $n $bom $null 'Teste do app') -eq 'EmDia' -and (& $n $comErro $null 'Teste do app') -eq 'Desatualizado' -and (& $n $sem $null 'Teste do app') -eq 'NaoVerificado')
    Check 'diz quanto da memória foi testado' ((Get-ParecerRam $bom $null 16000 | Where-Object Nome -eq 'Quanto foi testado').Tem -like '256 MB de *')
    Check 'resultado do Windows' ((& $n $bom (& $w 1201) 'Teste completo do Windows') -eq 'EmDia' -and (& $n $bom (& $w 1202) 'Teste completo do Windows') -eq 'Desatualizado' -and (& $n $bom (& $w 1103) 'Teste completo do Windows') -eq 'NaoVerificado')
    Check 'só com defeito aparece o que fazer' ((& $n $comErro $null 'O que fazer agora') -and (& $n $bom (& $w 1202) 'O que fazer agora') -and -not (& $n $bom (& $w 1201) 'O que fazer agora'))

    '3) tela'
    $ui.Abas.Ir($ui.AbaRam); Esperar
    Check 'ao abrir, mostra o teste do Windows' ($ui.GradeRam.Rows.Count -eq 1 -and $ui.GradeRam.Rows[0].Cells['Acao'].Value -eq 'Testar tudo')
    $script:CodigoRam = $script:CodigoRam.Replace('LimiteMB = 0, FolgaMB = 0', 'LimiteMB = 256, FolgaMB = 300')
    Start-TesteRam 1; Check 'durante o teste: botões travados e Parar ligado' ($script:Ocupado -and $ui.PararRam.Enabled)
    Esperar; Foto 'ram_boa'
    Check 'terminou e concluiu' ($ui.EstadoRam.Text -like 'Nenhum erro na parte testada*' -and -not $ui.PararRam.Enabled -and -not $ui.RelogioRam.Enabled -and $ui.CartoesRam['Erros'].Valor -eq '0')
    Start-TesteRam 60; Stop-TesteRam; $rel.Restart(); $lim = (Get-Date).AddSeconds(10); while ($script:Tarefas.Count -and -not $script:Tarefas[0].Handle.IsCompleted -and (Get-Date) -lt $lim) { Update-AndamentoRam; Start-Sleep -Milliseconds 50 }; Esperar
    Check 'parar logo no começo funciona' ($rel.Elapsed.TotalSeconds -lt 6 -and $ui.EstadoRam.Text -eq 'O teste não terminou.')
    $script:Ram.Teste = $comErro; Show-ResultadoRam; Foto 'ram_ruim'
    Check 'com defeito: avisa em vermelho e diz o que fazer' ($ui.EstadoRam.Text -like 'A memória tem defeito*' -and $ui.CartoesRam['Erros'].Situacao -eq 'Problema' -and $ui.GradeRam.Rows.Count -eq 4)
    $f.Size = $f.MinimumSize; Foto 'ram_mini'
    $script:abriu = 0; function Start-Process { $script:abriu++ }
    function Show-Mensagem([string]$Texto) { $script:msg = $Texto; 'No' }; Open-TesteWindows; Check 'teste do Windows: sem confirmar, não abre' ($script:abriu -eq 0 -and $script:msg -like '*reiniciar*')
    function Show-Mensagem([string]$Texto) { 'Yes' }; Open-TesteWindows; Check 'confirmando, abre' ($script:abriu -eq 1)
}
finally { $f.Close(); $f.Dispose() }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
