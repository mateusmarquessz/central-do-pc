param([string]$App, [string]$Pasta, [string]$Tema = 'Escuro')
# Confere se as telas são preenchidas certo aos poucos, sem travar a janela. Analisa o PC de verdade, mas não muda nada.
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
$f.Show()
try {
    '1) depois da análise'
    Bombear { $script:Escaneamento -and -not $script:Tarefas.Count -and -not $script:Pendentes.Count } 60
    Check 'a fila esvaziou' ($script:Analise -and $script:Pendentes.Count -eq 0)
    Check 'otimizações: uma linha por ajuste' ($ui.GradeOtim.Rows.Count -eq $script:Catalogo.Count -and $script:LinhasOtim.Count -eq $script:Catalogo.Count)
    Check 'análise e memória completas' ($ui.GradeAnalise.Rows.Count -eq @($script:Parecer).Count -and $ui.GradeTop.Rows.Count -eq @($script:Analise.Top).Count -and $ui.Cartoes['Processador'].Valor -ne '...')
    Check 'inicialização, aplicativos e drivers completos' ($ui.GradeInicio.Rows.Count -eq @($script:Analise.Inicio).Count -and $ui.GradeApps.Rows.Count -eq @($script:Analise.Apps).Count -and $ui.GradeDrivers.Rows.Count -eq @($script:Escaneamento.Drivers).Count)
    Bombear { $script:PreparoMonitor.Handle.IsCompleted } 10
    Check 'o medidor já ficou pronto' ([bool]('CentralDoPC.Medidor' -as [type]))

    '2) trocar de tela antes de a fila terminar'
    Update-Tudo; $ui.GradeOtim.Rows.Clear()
    Check 'só a tela aberta é preenchida na hora' ($script:Pendentes.Contains('Update-GradeOtim') -and $ui.GradeAnalise.Rows.Count -gt 5)
    $aba = $ui.Abas.TabPages | Where-Object Text -eq 'Otimizações'; $ui.Abas.Ir($aba)
    Check 'ao abrir a tela, ela já vem completa' ($ui.Abas.SelectedTab -eq $aba -and $ui.GradeOtim.Rows.Count -eq $script:Catalogo.Count -and -not $script:Pendentes.Contains('Update-GradeOtim'))
    [void](Read-LinhasOtim); Update-Tudo
    $g = $ui.GradeOtim; $w = $g.Rows | Where-Object { $_.Tag.Item.Id -eq 'widgets' }; $guardada = $w.Tag
    $w.Tag = [pscustomobject]@{ Item = $guardada.Item; Situacao = 'Pelo Windows'; Nivel = 'NaoVerificado'; Aplicavel = $false; Recomendado = $false; Efeito = $guardada.Item.PelaTela }
    $script:abriu = ''; function Start-Process($FilePath) { $script:abriu = $FilePath }
    $g.CurrentCell = $w.Cells['Efeito']; Open-TelaOtim; ${function:Start-Process} = $null; Remove-Item function:Start-Process -ErrorAction SilentlyContinue
    Check 'Widgets protegidos: abre a tela certa do Windows' ($script:abriu -eq 'ms-settings:taskbar')
    $marcas = @($g.Rows | ForEach-Object { [string]$_.Cells[0].Value }) -join ','; Update-PelaTela
    Check 'ao voltar, só a linha dos Widgets muda' ($w.Tag.Situacao -eq (Get-LinhaOtim $guardada.Item).Situacao -and $w.Cells['Sit'].Value -eq $w.Tag.Situacao -and $marcas -eq (@($g.Rows | ForEach-Object { [string]$_.Cells[0].Value }) -join ','))
    Check 'uma leitura pela metade recomeça do zero' ($script:LinhasOtim.Count -eq $script:Catalogo.Count -and @($script:LinhasOtim | ForEach-Object { $_.Item.Nome } | Select-Object -Unique).Count -eq $script:Catalogo.Count)
    Complete-Pendentes; Check 'dá para terminar tudo de uma vez (relatório)' ($script:Pendentes.Count -eq 0)
    function Update-GradeApps { throw 'de propósito' }; function Show-Mensagem { $script:avisou = $true }
    Update-Depois 'Update-GradeApps', 'Update-GradeDesfazer'; Bombear { -not $script:Pendentes.Count } 5
    Check 'um erro numa tela não prende as outras nem se repete' ($script:Pendentes.Count -eq 0)

    '3) menu e atalhos das telas'
    Set-MenuRecolhido $true; Export-Preferencias; $estreito = $ui.Lado.Width
    Check 'recolhido: só ícones, com o nome ao passar o mouse' ($ui.Nav[4].Compacto -and -not $ui.Marca.Visible -and $ui.Dica.GetToolTip($ui.Nav[4]) -eq 'Otimizações')
    $script:Preferencias = $null; Import-Preferencias; Check 'a escolha fica guardada' ($script:Preferencias.MenuRecolhido -eq $true)
    $ui.BotaoMenu.PerformClick(); Import-Preferencias
    Check 'o botão abre de novo e guarda' ($ui.Lado.Width -gt 3 * $estreito -and $ui.Marca.Visible -and -not $script:Preferencias.MenuRecolhido -and -not $ui.Dica.GetToolTip($ui.Nav[4]))
    $n = @($ui.GradeOtim.Rows | Where-Object { $_.Cells[0].Value -eq $true }).Count; $l = $ui.GradeOtim.Rows | Where-Object { $_.Cells[0].Value -is [bool] } | Select-Object -First 1
    $l.Cells[0].Value = -not $l.Cells[0].Value; $n += $(if ($l.Cells[0].Value) { 1 } else { -1 }); $bt = $ui.GradeOtim.Contador
    Check 'o botão conta os marcados' ($bt.Text -eq $(if ($n) { "Aplicar marcados ($n)..." } else { 'Aplicar marcados...' }))
    Check 'tabela vazia explica por quê' ($ui.GradeDesfazer.Vazio -like 'Nada para desfazer*' -and $ui.GradeApps.Vazio -like '*nenhum*')
    $links = @($ui.GradeAnalise.Rows | ForEach-Object { [pscustomobject]@{ T = $_.Cells['Acao'].Value; U = $_.Tag.Url } })
    Check 'cada item da análise que tem solução tem o link' (-not ($links | Where-Object { [bool]$_.T -ne [bool]$_.U -or $_.T -isnot [string] }))

    '4) tabelas'
    $g = $ui.GradeOtim; $min = ($g.Rows | Measure-Object Height -Minimum).Minimum
    Check 'as linhas cabem o texto' ($g.AutoSizeRowsMode -eq 'AllCells' -and $min -gt $g.RowTemplate.Height)
    $g.FirstDisplayedScrollingRowIndex = 4; $topo = $g.FirstDisplayedScrollingRowIndex; $f.Width -= 90; [System.Windows.Forms.Application]::DoEvents()
    Check "mudar o tamanho da janela não perde a posição ($topo)" ($g.FirstDisplayedScrollingRowIndex -eq $topo)
    $soma = ($g.Columns | Measure-Object Width -Sum).Sum
    Check 'as colunas ocupam a largura toda' ([math]::Abs($g.ClientSize.Width - $soma) -lt 40)
}
finally { $f.Close() }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
