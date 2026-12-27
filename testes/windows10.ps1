param([string]$App, [string]$Pasta, [string]$Tema = 'Escuro')
# O app achando que está no Windows 10. Mostra o que muda, mas roda no Windows deste PC.
$script:BuildWindows = 19045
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
    '1) o que muda'
    $n = $script:Catalogo | Where-Object Id -eq 'noticias'
    Check 'Notícias e interesses no lugar de Widgets' ($script:Win10 -and $n -and -not ($script:Catalogo | Where-Object Id -eq 'widgets') -and $script:Catalogo.Count -eq 15)
    Check 'a política é a do Windows 10' ((Get-ChaveAcao $n.Acoes[0]) -eq 'reg|HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds|EnableFeeds')
    Check 'dá para desfazer os Widgets e as Notícias nos dois' ((Resolve-Acao 'reg|HKLM:\SOFTWARE\Policies\Microsoft\Dsh|AllowNewsAndInterests') -and (Resolve-Acao 'reg|HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds|EnableFeeds'))
    function Test-SoPelaTela($Item) { [bool]$Item.Protecao }
    $l = Get-LinhaOtim $n; Check 'com a proteção do Windows, ensina a mudar na barra' ($l.Situacao -eq 'Pelo Windows' -and $l.Efeito -like '*barra de tarefas*')
    $ui.GradeOtim.Rows.Clear(); Add-Linha $ui.GradeOtim @($false, 'a', 'b', 'c', 'd', 'e') $l 'NaoVerificado' $false; $ui.Abas.SelectedIndex = 4; $ui.GradeOtim.CurrentCell = $ui.GradeOtim.Rows[0].Cells[1]
    $script:abriu = 0; function Start-Process { $script:abriu++ }; $script:msg = ''; Open-TelaOtim; Check 'duplo clique mostra o caminho, sem abrir tela errada' ($script:msg -like '*Notícias e interesses*' -and $script:abriu -eq 0)

    '2) ícones da fonte do Windows 10'
    Add-Type -AssemblyName PresentationCore; $fonte = New-Object Windows.Media.GlyphTypeface ([uri]"$env:SystemRoot\Fonts\segmdl2.ttf")
    $usados = @($ui.Nav | ForEach-Object { $_.Glifo }) + @($ui.Cartoes.Values + $ui.CartoesRam.Values + $ui.CartoesInternet.Values + $ui.CartoesSaude.Values | ForEach-Object { $_.Glifo })
    $falta = @($usados | Where-Object { $_ -and -not $fonte.CharacterToGlyphMap.ContainsKey([int][char]$_) }); Check "os $($usados.Count) ícones existem" ($usados.Count -gt 25 -and -not $falta)
    $T = [CentralDoPC.Tema]; $T::Icone = New-Object Drawing.Font('Segoe MDL2 Assets', 12); $T::IconeGrande = New-Object Drawing.Font('Segoe MDL2 Assets', 17)

    '3) análise'
    $a = & $script:BlocoAnalise $script:AppsRemoviveis; $a = @($a)[-1]; if ($a.PSObject.Properties['Analise']) { $a = $a.Analise }
    $a.Windows = 'Microsoft Windows 10 Pro 22H2 (build 19045.6000)'; $p = @(Get-Parecer $a) | Where-Object Componente -eq 'Windows'
    Check 'avisa do fim do suporte e do programa ESU' ($p.Nivel -eq 'Atencao' -and $p.Texto -like '*ESU*')
    $a.Windows = 'Microsoft Windows 10 Enterprise LTSC (build 19044.1)'; Check 'na edição LTSC, não avisa' ((@(Get-Parecer $a) | Where-Object Componente -eq 'Windows').Texto -notlike '*ESU*')
    Foto 'windows10'; $ui.Abas.Ir($ui.AbaRam); Esperar; Foto 'windows10_ram'
}
finally { $f.Close(); $f.Dispose() }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
