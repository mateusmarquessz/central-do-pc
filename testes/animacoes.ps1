param([string]$App, [string]$Pasta, [string]$Tema = 'Escuro')
# Animações de carregamento: se todo trabalho tem a sua, se aparecem e somem na hora certa e quanto pesam.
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
$Autoteste = ''; $ui = $script:UI
function Girar([int]$Ms) { $r = [Diagnostics.Stopwatch]::StartNew(); while ($r.ElapsedMilliseconds -lt $Ms) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 5 } }
function Contar([int]$Ms) { $q = [CentralDoPC.Ritmo]::Quadros; Girar $Ms; [CentralDoPC.Ritmo]::Quadros - $q }
try {
    '1) todo trabalho tem a sua animação'
    $usadas = @(Get-ChildItem (Join-Path (Split-Path $App) 'src') -Recurse -Filter *.ps1 | ForEach-Object { [regex]::Matches([IO.File]::ReadAllText($_.FullName), "Start-Fundo \`$script:\w+ '(Complete-[\w]+)'") } | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
    $sem = @($usadas | Where-Object { $_ -ne 'Complete-Atualizar' -and -not $script:CenasDaTarefa[$_] }); Check "os $($usadas.Count) trabalhos ($($sem -join ', '))" ($usadas.Count -ge 14 -and -not $sem)
    $todas = @($script:CenasDaTarefa.Values | ForEach-Object { $_ }) + @($script:CenasElevado.Values)
    Check 'as tabelas e os desenhos existem' (-not ($todas | Where-Object { -not $ui[$_.Grade] -or [CentralDoPC.Cenas]::Todas -notcontains $_.Tipo -or -not $_.Titulo }))
    $b = New-Object Drawing.Bitmap 480, 225; $g = [Drawing.Graphics]::FromImage($b); $falhas = @(); $vazias = @()
    foreach ($tipo in [CentralDoPC.Cenas]::Todas) { foreach ($modo in '', 'ping', 'baixar', 'enviar', 'erro', 'abrir', 'procurar', 'remover') { try { for ($s = 0.0; $s -lt 7; $s += .29) { [CentralDoPC.Cenas]::Desenhar($g, $tipo, (New-Object Drawing.RectangleF 0, 0, 480, 225), $s, $modo, -1) }; [CentralDoPC.Cenas]::Desenhar($g, $tipo, (New-Object Drawing.RectangleF 0, 0, 3, 2), 1, $modo, .5) } catch { $falhas += "$tipo $modo" } } }
    Check "desenham em qualquer instante e tamanho $($falhas -join ', ')" (-not $falhas); $g.Dispose(); $b.Dispose()

    '2) aparecer e sumir'
    $lento = { param($ms) Start-Sleep -Milliseconds $ms; 'ok' }; function Complete-Limpeza($Saida, $Erro) { }; function Complete-Espaco($Saida, $Erro) { }
    [CentralDoPC.Ritmo]::Quadros = 0; $ui.Abas.Ir($ui.AbaLimpeza); $ui.AbasLimpeza.SelectedIndex = 0; Girar 60; $gl = $ui.GradeLimpeza; $gl.Rows.Clear()
    Start-Fundo $lento 'Complete-Limpeza' 'x' @(900); Girar 80; $c = $gl.Cena
    $tudo = $gl.Parent.Parent; Check 'a cena cobre a tela toda, menos o título e os botões' ($c.Visible -and $c.Bounds -eq $tudo.Bounds -and $c.Parent -is [System.Windows.Forms.TabPage] -and $c.Parent.Controls.GetChildIndex($c) -eq 0)
    $f.Width -= 90; Girar 60; $segue = $c.Bounds -eq $tudo.Bounds; $f.Width += 90; Girar 60; Check 'acompanha o tamanho da janela' ($segue -and $c.Bounds -eq $tudo.Bounds)
    $n = Contar 600; Check "anda ($n quadros em 0,6 s)" ($n -ge 7 -and $n -le 20)
    $f.WindowState = 'Minimized'; Girar 100; $n = Contar 300; $f.WindowState = 'Normal'; Check 'minimizado, não gasta nada' ($n -eq 0)
    $lim = (Get-Date).AddSeconds(8); while ($script:Tarefas.Count -and (Get-Date) -lt $lim) { Invoke-Relogio; Girar 30 }; $script:UI.Relogio.Stop()
    Girar 60; Check 'terminou: some e mostra o resultado' (-not $c.Visible -and -not $script:CenasAbertas.Count)
    [void]$gl.Rows.Add(); Start-Fundo $lento 'Complete-Limpeza' 'x' @(20); $r = [Diagnostics.Stopwatch]::StartNew(); while ($script:Tarefas.Count -and $r.ElapsedMilliseconds -lt 230) { Girar 15; Invoke-Relogio }; $script:UI.Relogio.Stop(); Stop-CenaTarefa; $piscou = $c.Visible; Girar 400; Check 'trabalho rápido não pisca' (-not $piscou -and -not $c.Visible)
    Start-Fundo $lento 'Complete-Limpeza' 'x' @(1200); Girar 500; Check 'com resultado antigo na tela, cobre também' ($c.Visible -and $c.Bounds -eq $tudo.Bounds)
    Stop-CenaTarefa; $ainda = $c.Visible; Girar 900; Check 'quem apareceu não pisca: fica um instante e sai' ($ainda -and -not $c.Visible)
    Start-CenaTarefa 'Complete-Limpeza'; Girar 400
    $ui.Abas.Ir($ui.AbaMonitor); $n = Contar 300; Check 'em outra tela, para' ($n -eq 0)
    $lim = (Get-Date).AddSeconds(8); while ($script:Tarefas.Count -and (Get-Date) -lt $lim) { Invoke-Relogio; Girar 30 }; $script:UI.Relogio.Stop()
    Show-Cena $script:CenasDaTarefa['Complete-Analise'][2] 'Complete-Analise'; $o = $ui.GradeOtim.Cena; $antes = $o.Ativa; $ui.GradeOtim.Comecar(); $ui.GradeOtim.Terminar(); Check 'some quando a tabela é preenchida' ($antes -and -not $o.Ativa)
    Show-Cena $script:CenasDaTarefa['Complete-Analise'][2] 'Complete-Analise'; $script:Pendentes.Clear(); Invoke-Relogio; $script:UI.Relogio.Stop(); Check 'se a análise falhar, não fica rodando' (-not $o.Ativa -and -not $script:CenasAbertas.Count)

    '3) cada uma no seu lugar'
    $ui.Abas.Ir($ui.AbaInternet); $script:Internet = @{ Teste = $null }; Start-CenaTarefa 'Complete-TesteInternet'; $i = $ui.GradeInternet.Cena; $textos = ''; $modos = foreach ($e in 'Medindo o ping e a perda de pacotes', 'Medindo a velocidade de download', 'Medindo a velocidade de envio') { Update-CenaInternet ([pscustomobject]@{ Etapa = $e; Fora = [pscustomobject]@{ Media = 12.0 }; Baixar = 310.5 }); $i.Modo; $textos += $i.Texto; Girar 900; Foto "rede_$($i.Modo)" }
    Check 'a internet muda com o que está sendo medido' (($modos -join ',') -eq 'ping,baixar,enviar' -and $textos -match 'Ping: 12' -and $textos -match 'Download: 31'); Stop-CenaTarefa
    $ui.Abas.Ir(($ui.Abas.TabPages | Where-Object Text -eq 'Antes e depois'))
    $ui.GradeMedicoes.Rows.Clear(); Start-CenaTarefa 'Complete-Medir'; Girar 200; $n = Contar 2100; Foto 'medir'; Check "medindo o PC, só um quadro por segundo ($n em 2 s)" ($n -ge 1 -and $n -le 3); Stop-CenaTarefa
    foreach ($x in @('Análise do PC', 'Complete-Analise'), @('Teste de RAM', 'Complete-TesteRam'), @('Saúde do PC', 'Complete-Saude'), @('Drivers', 'Complete-Escaneamento'), @('Modo Jogo', 'Complete-FecharJogo')) { $ui.Abas.Ir(($ui.Abas.TabPages | Where-Object Text -eq $x[0])); foreach ($cn in $script:CenasDaTarefa[$x[1]]) { $ui[$cn.Grade].Rows.Clear() }; Start-CenaTarefa $x[1]; if ($x[1] -eq 'Complete-TesteRam') { Update-CenaRam ([pscustomobject]@{ Feito = .42; Erros = 0; Bytes = 2.1GB; Cancelar = $false }); Check 'a memória mostra quanto já foi' ($ui.GradeRam.Cena.Titulo -match '42%' -and $ui.GradeRam.Cena.Texto -match 'nenhum erro') }; Girar 1500; Foto ($x[1] -replace 'Complete-') }
    $c = $ui.GradeRam.Cena; $ui.Abas.Ir($ui.AbaRam); Girar 100; $b = New-Object Drawing.Bitmap $c.Width, $c.Height; $r = [Diagnostics.Stopwatch]::StartNew(); 1..40 | ForEach-Object { $c.DrawToBitmap($b, $c.ClientRectangle) }; $ms = $r.Elapsed.TotalMilliseconds / 40; $b.Dispose()
    Check "pesa pouco: $($ms.ToString('0.0')) ms por quadro, a mais pesada, em $($c.Width)x$($c.Height)" ($ms -lt 16)
    $f.Size = $f.MinimumSize; Girar 200; Foto 'mini_ram'; $ui.Abas.Ir($ui.Abas.TabPages[0]); Girar 200; Foto 'mini_analise'
    Stop-CenaTarefa; Girar 900; Check 'sem carregar nada, o relógio para' ([CentralDoPC.Ritmo]::Vivos -eq 0)
}
finally { $f.Close(); $f.Dispose() }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
