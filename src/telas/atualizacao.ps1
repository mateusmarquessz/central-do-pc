# Aviso de versão nova: uma faixa no alto da janela, com as novidades e o botão de atualizar.

# Procura em segundo plano, sem travar botões. -Avisar conta o resultado mesmo quando não há nada novo.
function Start-BuscaVersao([switch]$Avisar) {
    if ($script:BuscaVersao) { return }
    $ps = [powershell]::Create()
    [void]$ps.AddScript($script:BlocoVersao.ToString()).AddArgument($script:UrlAtualizacao)
    $script:BuscaVersao = @{ PS = $ps; Handle = $ps.BeginInvoke(); Avisar = [bool]$Avisar }
    $script:UI.RelogioVersao.Start()
}

function Complete-BuscaVersao {
    $b = $script:BuscaVersao
    if (-not $b) { $script:UI.RelogioVersao.Stop(); return }
    if (-not $b.Handle.IsCompleted) { return }
    $script:UI.RelogioVersao.Stop(); $script:BuscaVersao = $null; $texto = $null
    try { $texto = [string]@($b.PS.EndInvoke($b.Handle))[0] } catch { Write-Log 'Não deu para ver se há versão nova do app. Pode ser falta de internet.' }
    $b.PS.Dispose()
    $script:VersaoNova = if ($texto) { Read-VersaoNova $texto }
    if ($script:VersaoNova) {
        Write-Log "Há uma versão nova do app: $($script:VersaoNova.Versao)."
        $script:UI.TextoVersao.Text = "Saiu a versão $($script:VersaoNova.Versao) da Central do PC. Você tem a $($script:VersaoApp)."
        $script:UI.FaixaVersao.Visible = $true
    }
    if ($b.Avisar) {
        if ($script:VersaoNova) { Invoke-Atualizar }
        elseif ($texto) { [void](Show-Mensagem "Você já tem a versão mais nova, a $($script:VersaoApp).") }
        else { [void](Show-Mensagem 'Não consegui falar com o GitHub. Confira a internet e tente de novo.' 'Warning') }
    }
}

function Invoke-Atualizar {
    $v = $script:VersaoNova
    if (-not $v) { return }
    if ($script:Ocupado) { [void](Show-Mensagem 'Espere terminar o que está em andamento e tente de novo.'); return }
    $txt = "Atualizar para a versão $($v.Versao)?"
    if ($v.Novidades) { $txt += "`n`nNovidades:`n" + (($v.Novidades | ForEach-Object { "• $_" }) -join "`n") }
    $txt += "`n`nO app baixa o instalador do GitHub, confere, abre e se fecha. " + $(if (Test-Path -LiteralPath (Join-Path $script:PastaApp 'instalado.txt')) { 'A atualização vai para a mesma pasta.' } else { 'Esta cópia não foi instalada, então o instalador vai perguntar onde instalar.' })
    $txt += ' Suas preferências e o que dá para desfazer continuam guardados.'
    if ((Show-Mensagem $txt 'Question' 'YesNo') -ne 'Yes') { return }
    $script:UI.TextoVersao.Text = "Baixando a versão $($v.Versao)..."; $script:UI.CenaVersao.Mostrar('baixar', 'Baixando', '', '', $true)
    Start-Fundo $script:BlocoBaixarVersao 'Complete-Atualizar' "Baixando a versão $($v.Versao)..." @($script:UrlAtualizacao, (Join-Path $script:PastaBase "Temp\Instalar Central do PC $($v.Versao).exe"), $v.Sha256)
}

function Complete-Atualizar($Saida, $Erro) {
    $script:UI.CenaVersao.Parar(); $script:UI.TextoVersao.Text = "Saiu a versão $($script:VersaoNova.Versao) da Central do PC. Você tem a $($script:VersaoApp)."
    if ($Erro -or -not $Saida) { Show-Erro "Não consegui atualizar: $Erro"; return }
    Write-Log "Abrindo o instalador da versão $($script:VersaoNova.Versao)." 'OK'
    Start-Process ([string]$Saida[-1])
    $script:UI.Form.Close()   # o instalador não troca os arquivos com o app aberto
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $T, $px e os outros atalhos.
function Add-FaixaVersao {
    $script:BuscaVersao = $null; $script:VersaoNova = $null
    $faixa = New-Object System.Windows.Forms.TableLayoutPanel
    $faixa.Dock = 'Top'; $faixa.Height = & $px 54; $faixa.BackColor = $T::Realce; $faixa.ColumnCount = 4; $faixa.RowCount = 1; $faixa.Padding = & $margem 26 9 18 5; $faixa.Visible = $false
    [void]$faixa.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('AutoSize')))
    [void]$faixa.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 100)))
    $ui.CenaVersao = New-Object CentralDoPC.Cena
    $ui.CenaVersao.Solta = $true; $ui.CenaVersao.Size = New-Object System.Drawing.Size((& $px 72), (& $px 34)); $ui.CenaVersao.Margin = & $margem 0 1 6 0
    $faixa.Controls.Add($ui.CenaVersao, 0, 0)
    foreach ($i in 1, 2) { [void]$faixa.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('AutoSize'))) }
    $ui.TextoVersao = New-Object System.Windows.Forms.Label
    $ui.TextoVersao.Dock = 'Fill'; $ui.TextoVersao.TextAlign = 'MiddleLeft'; $ui.TextoVersao.Font = $T::Forte; $ui.TextoVersao.ForeColor = $T::Texto; $ui.TextoVersao.UseMnemonic = $false; $ui.TextoVersao.AutoEllipsis = $true
    $faixa.Controls.Add($ui.TextoVersao, 1, 0)
    $faixa.Controls.Add((New-Botao 'Ver novidades e atualizar' { Invoke-Seguro { Invoke-Atualizar } } -Principal), 2, 0)
    $faixa.Controls.Add((New-Botao 'Agora não' { $script:UI.FaixaVersao.Visible = $false }), 3, 0)
    $ui.FaixaVersao = $faixa
    $ui.RelogioVersao = New-Object System.Windows.Forms.Timer
    $ui.RelogioVersao.Interval = 300
    $ui.RelogioVersao.Add_Tick({ Invoke-Seguro { Complete-BuscaVersao } })
    $form.Add_FormClosed({ $script:UI.RelogioVersao.Stop() })
}
