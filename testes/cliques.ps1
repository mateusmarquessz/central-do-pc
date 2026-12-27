param([string]$App, [string]$Pasta, [string]$Tema = 'Escuro')
# Clica em todos os botões e ordena todas as colunas de todas as telas. Responde Não às confirmações e não deixa abrir nenhum programa: nada muda no PC.
$src = [IO.File]::ReadAllText($App, [Text.Encoding]::UTF8).Replace('$PSScriptRoot', "'$(Split-Path $App)'")
$corpo = $src.Substring($src.IndexOf('$ErrorActionPreference'))
$corpo = $corpo.Substring(0, $corpo.IndexOf('#  Ponto de entrada'))
$Autoteste = $Pasta; $ArquivoTarefa = ''
. ([scriptblock]::Create($corpo))
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$script:ok = 0; $script:ruim = 0
function Check($nome, $cond) { if ($cond) { $script:ok++; "  ok    $nome" } else { $script:ruim++; "  FALHA $nome" } }
function Bombear([scriptblock]$Ate, [double]$Seg) { $f = (Get-Date).AddSeconds($Seg); while ((Get-Date) -lt $f -and -not (& $Ate)) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 10 } }
Initialize-App
New-JanelaPrincipal
$Autoteste = ''
$ui = $script:UI; $f = $ui.Form
$script:UrlAtualizacao = 'file:///nada'   # não vai à internet procurar versão nova
$f.Show()
try {
    Bombear { $script:Escaneamento -and -not $script:Tarefas.Count -and -not $script:Pendentes.Count } 60

    # --- simulações: nada pode sair do teste ---
    $script:erros = @(); $script:abriu = @(); $script:perguntas = 0; $script:mudou = @()
    function Show-Mensagem([string]$Texto, [string]$Icone = 'Information', [string]$Botoes = 'OK') { if ($Icone -eq 'Error') { $script:erros += $Texto }; if ($Botoes -ne 'OK') { $script:perguntas++ }; 'No' }
    function Start-Process { $script:abriu += ($args -join ' ') }
    function Start-Operacoes { $script:mudou += 'operações' }; function Start-Elevado { $script:mudou += 'administrador'; $false }; function Invoke-Operacoes { $script:mudou += 'operações' }
    function Start-TesteInternet($Completo) { $script:abriu += "internet $Completo" }   # tem teste próprio, e o completo gasta dados
    function Start-TesteRam($Segundos) { $script:abriu += "ram $Segundos" }; function Start-BuscaVersao { $script:abriu += 'versão nova' }   # têm teste próprio
    function Start-VerificacaoWU { $script:abriu += 'windows update' }                 # tem teste próprio

    '1) comparar valores diferentes'
    $c = { param($a, $b) [CentralDoPC.Grade]::Comparar($a, $b) }
    Check 'inteiro com decimal' ((& $c 0 12.5) -lt 0 -and (& $c 12.5 0) -gt 0 -and (& $c 3 3.0) -eq 0)
    Check 'célula vazia vem antes' ((& $c $null 1.5) -lt 0 -and (& $c 1.5 $null) -gt 0 -and (& $c $null $null) -eq 0)
    Check 'texto com número dentro' ((& $c '9 GB' '10 GB') -lt 0 -and (& $c '7,9 GB' '10,2 GB') -lt 0)
    Check 'datas, e data com texto' ((& $c ([datetime]'2026-01-02') ([datetime]'2026-10-01')) -lt 0 -and (& $c ([datetime]'2026-01-02') 'abc') -is [int])

    '2) ordenar todas as colunas de todas as tabelas'
    function Achar($Pai, $Tipo) { foreach ($x in $Pai.Controls) { if ($x -is $Tipo) { $x }; Achar $x $Tipo } }
    $grades = @(Achar $f ([CentralDoPC.Grade])); $colunas = 0
    $clicar = [System.Windows.Forms.DataGridView].GetMethod('OnColumnHeaderMouseClick', [Reflection.BindingFlags]'Instance,NonPublic')
    foreach ($aba in $ui.Abas.TabPages) {
        $ui.Abas.Ir($aba); Complete-Pendentes; [System.Windows.Forms.Application]::DoEvents()
        foreach ($g in @(Achar $aba ([CentralDoPC.Grade]))) {
            $n = $g.Rows.Count
            # Se a tabela tiver pouca coisa neste PC, põe valores misturados, que são os que dão problema.
            if ($n -ge 1) { foreach ($v in 0, 12.5, $null, 'texto') { $l = [object[]]@(foreach ($k in $g.Columns) { if ($k -is [System.Windows.Forms.DataGridViewCheckBoxColumn]) { $false } elseif ($k.Tag -eq 'barra' -and $v -is [string]) { 7 } else { $v } }); [void]$g.Rows.Add($l) } }
            foreach ($k in $g.Columns) {
                if ($k.SortMode -ne 'Automatic') { continue }
                foreach ($vez in 1, 2) {
                    try { [void]$clicar.Invoke($g, @([System.Windows.Forms.DataGridViewCellMouseEventArgs](New-Object System.Windows.Forms.DataGridViewCellMouseEventArgs($k.Index, -1, 5, 5, (New-Object System.Windows.Forms.MouseEventArgs('Left', 1, 5, 5, 0)))))) }
                    catch { $script:erros += "$($aba.Text) / $($k.HeaderText): $($_.Exception.GetBaseException().Message)" }
                    $vs = @($g.Rows | ForEach-Object { , $_.Cells[$k.Index].Value }); $s = if ($vez -eq 1) { 1 } else { -1 }
                    for ($i = 1; $i -lt $vs.Count; $i++) { if ($s * [CentralDoPC.Grade]::Comparar($vs[$i - 1], $vs[$i]) -gt 0) { $script:erros += "$($aba.Text) / $($k.HeaderText): fora de ordem"; break } }
                    $colunas++
                }
            }
            [System.Windows.Forms.Application]::DoEvents()
        }
    }
    Check "nenhum erro em $($grades.Count) tabelas ($colunas ordenações)" ($colunas -gt 60 -and -not $script:erros)
    $script:erros; $script:erros = @()
    Update-Tudo; Complete-Pendentes

    '3) clicar em todos os botões'
    $clicados = 0
    foreach ($aba in $ui.Abas.TabPages) {
        $ui.Abas.Ir($aba); Complete-Pendentes
        foreach ($b in @(Achar $aba ([CentralDoPC.Botao]))) {
            if ($b.Text -like 'Ver um exemplo*') { continue }   # toca um som e aparece na tela; o teste do Monitor confere o aviso
            Bombear { -not $script:Ocupado } 25
            $antes = $script:erros.Count; $tinha = $b.Enabled
            if ($b.Parent -and -not $b.Visible) { foreach ($pg in @(Achar $aba ([System.Windows.Forms.TabPage]))) { if (@(Achar $pg ([CentralDoPC.Botao])) -contains $b) { $pg.Parent.SelectedTab = $pg } } }
            [void]$b.GetType().GetMethod('OnClick', [Reflection.BindingFlags]'Instance,NonPublic').Invoke($b, @([EventArgs]::Empty)); $clicados++
            [System.Windows.Forms.Application]::DoEvents()
            if ($script:erros.Count -gt $antes) { "     $($aba.Text) > $($b.Text): $($script:erros[-1])" }
        }
    }
    Bombear { -not $script:Ocupado -and -not $script:Tarefas.Count -and -not $script:Pendentes.Count } 30
    Check "nenhum erro em $clicados botões" ($clicados -gt 40 -and -not $script:erros)
    Check "nada mudou sem confirmar ($($script:perguntas) perguntas, todas com Não)" ($script:perguntas -gt 2 -and -not $script:mudou)
    Check "as telas do Windows e os sites seriam abertos ($(@($script:abriu).Count))" (@($script:abriu -match '^ms-settings:').Count -ge 1 -and @($script:abriu -match '^https://').Count -ge 1)
}
finally { $f.Close() }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
