# Janela principal: menu lateral, telas e atualização geral.

function New-JanelaPrincipal {
    Initialize-Visual
    $T = [CentralDoPC.Tema]
    $ui = @{ BotoesAcao = New-Object System.Collections.Generic.List[object]; Nav = New-Object System.Collections.Generic.List[object]; Segmentos = New-Object System.Collections.Generic.List[object]; Cartoes = @{} }
    $script:UI = $ui
    $px = { param($v) [CentralDoPC.Tema]::Px($v) }
    $margem = { param($e, $c, $d, $b) New-Object System.Windows.Forms.Padding((& $px $e), (& $px $c), (& $px $d), (& $px $b)) }

    $form = New-Object System.Windows.Forms.Form
    $form.Text = $script:NomeApp
    $form.Font = $T::Normal; $form.BackColor = $T::Fundo; $form.ForeColor = $T::Texto
    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $form.Size = New-Object System.Drawing.Size([math]::Min((& $px 1360), $area.Width), [math]::Min((& $px 860), $area.Height))
    $form.MinimumSize = New-Object System.Drawing.Size([math]::Min((& $px 1100), $area.Width), [math]::Min((& $px 736), $area.Height))
    $form.StartPosition = 'CenterScreen'
    if ($Autoteste) { $form.StartPosition = 'Manual'; $form.Location = New-Object System.Drawing.Point(-20000, -20000); $form.ShowInTaskbar = $false }
    try { $form.Icon = New-Object System.Drawing.Icon (Join-Path $script:PastaApp 'src\visual\central.ico') } catch { }
    $form.Add_HandleCreated({ [CentralDoPC.Tema]::Janela($this) })
    $ui.Form = $form

    # --- Menu lateral ---
    $lado = New-Object System.Windows.Forms.TableLayoutPanel
    $lado.Dock = 'Left'; $lado.Width = & $px 236; $lado.BackColor = $T::Lateral; $lado.ColumnCount = 1; $lado.Padding = & $margem 12 18 12 14
    [void]$lado.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 100)))
    $addLado = { param($c, $estilo, $alt) [void]$lado.RowStyles.Add((New-Object System.Windows.Forms.RowStyle($estilo, $alt))); $lado.RowCount = $lado.RowStyles.Count; $lado.Controls.Add($c, 0, $lado.RowCount - 1) }
    $ui.Lado = $lado; $ui.Secoes = New-Object System.Collections.Generic.List[object]; $ui.Dica = New-Object System.Windows.Forms.ToolTip
    $botaoLado = { param($texto, $glifo, $acao) $b = New-Botao $texto $acao; $b.Lateral = $true; $b.Glifo = [string][char]$glifo; $b.AutoSize = $false; $b.Dock = 'Fill'; $b.Margin = & $margem 0 1 0 1; $b }
    # No alto: o botão que recolhe o menu e o nome do app.
    $alto = New-Object System.Windows.Forms.Panel
    $alto.Dock = 'Fill'; $alto.Margin = & $margem 0 0 0 0
    $ui.BotaoMenu = & $botaoLado 'Recolher ou abrir o menu' 0xE700 { Invoke-Seguro { Set-MenuRecolhido (-not $script:Preferencias.MenuRecolhido); Export-Preferencias } }
    $ui.BotaoMenu.Compacto = $true; $ui.BotaoMenu.Dock = 'Left'; $ui.BotaoMenu.Width = & $px 40
    $ui.Marca = New-Object System.Windows.Forms.Label
    $ui.Marca.Text = $script:NomeApp; $ui.Marca.Font = $T::Numero; $ui.Marca.Dock = 'Fill'; $ui.Marca.TextAlign = 'MiddleLeft'; $ui.Marca.Padding = & $margem 6 0 0 0
    $alto.Controls.Add($ui.Marca); $alto.Controls.Add($ui.BotaoMenu)
    & $addLado $alto 'Absolute' (& $px 40)
    $secao = { param($nome) $s = New-Object CentralDoPC.Secao; $s.Text = $nome; $s.Dock = 'Fill'; $s.Margin = & $margem 0 0 0 0; $ui.Secoes.Add($s); & $addLado $s 'Absolute' (& $px 24) }

    $abas = New-Object CentralDoPC.Paginas
    $ui.Abas = $abas
    $glifos = @{ 'Análise do PC' = 0xE9D9; 'Modo Jogo' = 0xE7FC; 'Monitor' = 0xE9D2; 'Internet' = 0xE774; 'Saúde do PC' = 0xE95E; 'Teste de RAM' = $script:GlifoRam; 'Antes e depois' = 0xE8AB; 'Limpeza' = 0xE74D; 'Otimizações' = 0xE945; 'Inicialização' = 0xE7E8; 'Aplicativos do Windows' = 0xE71D; 'Drivers' = 0xE772; 'Possíveis upgrades' = 0xE74A; 'Desfazer' = 0xE7A7; 'Histórico' = 0xE81C }
    # Cada página: título e explicação em cima, conteúdo no meio, botões embaixo.
    $novaAba = {
        param($titulo, $texto, $conteudo, $botoes, $onde = $abas)
        $principal = $onde -eq $abas
        $p = New-Object System.Windows.Forms.TabPage
        $p.Text = $titulo; $p.BackColor = $T::Fundo; $p.ForeColor = $T::Texto
        $p.Padding = if ($principal) { & $margem 26 20 26 12 } else { & $margem 0 8 0 0 }
        $p.Controls.Add($conteudo)
        if ($texto) { $r = New-Rotulo $texto; $r.ForeColor = $T::Suave; $r.Padding = & $margem 0 0 0 12; $p.Controls.Add($r) }
        if ($principal) { $r = New-Rotulo $titulo; $r.Font = $T::Titulo; $r.Padding = & $margem 0 0 0 4; $p.Controls.Add($r) }
        if ($botoes) {
            $b = New-PainelBotoes
            $b.Controls.AddRange([System.Windows.Forms.Control[]]$botoes)
            $p.Controls.Add($b)
        }
        [void]$onde.TabPages.Add($p)
        if ($principal) {
            $n = & $botaoLado $titulo $glifos[$titulo] { $script:UI.Abas.Ir($this.Tag) }
            $n.Tag = $p; $ui.Nav.Add($n)
            & $addLado $n 'Absolute' (& $px 34)
        }
        $p
    }
    $abas.Add_SelectedIndexChanged({ foreach ($n in $script:UI.Nav) { $n.Selecionado = ($n.Tag -eq $script:UI.Abas.SelectedTab); $n.Invalidate() } })
    $abas.Add_SelectedIndexChanged({ Invoke-Seguro { Complete-Pendentes $script:FuncoesDaTela[$script:UI.Abas.SelectedTab.Text] } })
    $novaGrade = {
        param($colunas, $selecao)
        $g = if ($selecao) { New-Grade -ComSelecao $colunas } else { New-Grade $colunas }
        $g.DefaultCellStyle.WrapMode = 'True'; $g.AutoSizeRowsMode = 'AllCells'
        if ($selecao) {
            $g.Columns[0].HeaderText = $selecao
            $g.Add_CurrentCellDirtyStateChanged({ param($s, $e) if ($s.IsCurrentCellDirty) { [void]$s.CommitEdit([System.Windows.Forms.DataGridViewDataErrorContexts]::Commit) } })
        }
        $g
    }
    $emoldurar = { param($c) $m = New-Object CentralDoPC.Moldura; $m.Dock = 'Fill'; $m.Margin = & $margem 0 0 0 0; $m.Controls.Add($c); $m }

    # Uma fila de quatro cartões, guardados em $lista pelo nome.
    $novosCartoes = {
        param($lista, $nomes)
        $fila = New-Object System.Windows.Forms.TableLayoutPanel
        $fila.Dock = 'Top'; $fila.ColumnCount = 4; $fila.RowCount = 1; $fila.Height = & $px 132
        $i = 0
        foreach ($c in $nomes) {
            $x = New-Object CentralDoPC.Cartao
            $x.Rotulo = $c[0]; $x.Glifo = [string][char]$c[1]; $x.Valor = [string][char]0x2013; $x.Dock = 'Fill'
            $x.Margin = & $margem $(if ($i) { 6 } else { 0 }) 0 $(if ($i -lt 3) { 6 } else { 0 }) 12
            [void]$fila.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 25)))
            $fila.Controls.Add($x, $i, 0); $lista[$c[0]] = $x; $i++
        }
        $fila
    }

    # --- Telas, na ordem do menu ---
    # O ponto antes do nome faz a tela enxergar $ui, $novaAba, $novaGrade e os outros atalhos criados acima.
    & $secao 'Dia a dia'
    . Add-TelaAnalise
    . Add-TelaMonitor
    . Add-TelaModoJogo
    . Add-TelaInternet
    & $secao 'Melhorar o PC'
    . Add-TelaUpgrades
    . Add-TelaOtimizacoes
    . Add-TelaInicializacao
    . Add-TelaLimpeza
    . Add-TelaAplicativos
    . Add-TelaDrivers
    & $secao 'Acompanhar'
    . Add-TelaSaude
    . Add-TelaRam
    . Add-TelaMedicoes
    . Add-TelaDesfazer
    . Add-TelaLog

    # --- Rodapé do menu: andamento ---
    & $addLado (New-Object System.Windows.Forms.Label) 'Percent' 100
    $ui.StatusTexto = New-Object System.Windows.Forms.Label
    $ui.StatusTexto.Dock = 'Fill'; $ui.StatusTexto.Font = $T::Pequena; $ui.StatusTexto.ForeColor = $T::Suave; $ui.StatusTexto.TextAlign = 'BottomLeft'; $ui.StatusTexto.Padding = & $margem 8 0 4 4
    & $addLado $ui.StatusTexto 'Absolute' (& $px 34)
    $ui.Progresso = New-Object CentralDoPC.Andamento
    $ui.Progresso.Dock = 'Fill'; $ui.Progresso.Margin = & $margem 10 2 10 2; $ui.Progresso.Visible = $false
    & $addLado $ui.Progresso 'Absolute' (& $px 8)

    $ui.BotoesAcao.AddRange([object[]]@($bAna, $bUpA, $bDrv, $bDrv1, $bRel, $bSel, $bTod, $bApl, $bOff, $bOn, $bRem, $bD1, $bD2, $bJog, $bRea, $bLis, $bMed, $bUsA, $bUsD, $bExc, $bLim, $bMdL, $bEsp, $bArq, $bNet, $bPin, $bSau, $bRam, $bRa2))
    $ui.Nav[0].Selecionado = $true
    Set-MenuRecolhido $script:Preferencias.MenuRecolhido
    . Add-FaixaVersao
    $form.Controls.Add($abas); $form.Controls.Add($ui.FaixaVersao); $form.Controls.Add($lado)
    $ui.Relogio = New-Object System.Windows.Forms.Timer
    $ui.Relogio.Interval = 300
    $ui.Relogio.Add_Tick({ Invoke-Relogio })
    $script:Pendentes = New-Object System.Collections.Generic.List[string]
    $ui.RelogioTelas = New-Object System.Windows.Forms.Timer
    $ui.RelogioTelas.Interval = 15
    $ui.RelogioTelas.Add_Tick({ if ($script:Pendentes.Count) { Invoke-Seguro { Complete-Pendentes $script:Pendentes[0] -UmPedaco } } else { $script:UI.RelogioTelas.Stop() } })
    $form.Add_FormClosed({ $script:UI.RelogioTelas.Stop() })
    $form.Add_Shown({ $script:UI.Relogio.Start(); Start-PreparoMonitor; $script:UI.RelogioMonitor.Start(); Invoke-Seguro { Import-Backup; Import-ModoJogo; Import-Medicoes; Update-Medicoes; Start-Analise; if (-not $Autoteste) { Start-BuscaVersao } } })
    $form.Add_FormClosing({
        param($s, $e)
        if ($script:Elevado) { [void](Show-Mensagem 'Aguarde a janela de administrador terminar antes de fechar.' 'Warning'); $e.Cancel = $true }
    })
}

# Recolhido, o menu mostra só os ícones; o nome de cada tela aparece ao passar o mouse.
function Set-MenuRecolhido([bool]$Sim) {
    $ui = $script:UI; $script:Preferencias.MenuRecolhido = $Sim
    [CentralDoPC.Tema]::Congelar($ui.Form, $true)
    try {
        $ui.Form.SuspendLayout()
        foreach ($x in $ui.Nav.ToArray() + $ui.Secoes.ToArray()) { $x.Compacto = $Sim }
        $ui.Marca.Visible = -not $Sim; $ui.StatusTexto.Visible = -not $Sim
        $ui.Lado.Width = [CentralDoPC.Tema]::Px($(if ($Sim) { 64 } else { 236 }))
        $ui.Form.ResumeLayout($true)
    }
    finally { [CentralDoPC.Tema]::Congelar($ui.Form, $false) }
    Update-DicasMenu
}

function Update-DicasMenu {
    $ui = $script:UI; $sim = $script:Preferencias.MenuRecolhido
    foreach ($n in $ui.Nav) { $ui.Dica.SetToolTip($n, $(if ($sim) { $n.Text } else { '' })) }
    $ui.Dica.SetToolTip($ui.BotaoMenu, $(if ($sim) { 'Abrir o menu' } else { 'Recolher o menu' }))
}

# Que funções preenchem cada tela. As que não estão aqui se atualizam sozinhas.
$script:FuncoesDaTela = @{
    'Modo Jogo' = @('Update-GradeJogo'); 'Otimizações' = @('Read-LinhasOtim', 'Update-GradeOtim'); 'Inicialização' = @('Read-Inicio', 'Update-GradeInicio')
    'Possíveis upgrades' = @('Update-GradeUpgrades'); 'Aplicativos do Windows' = @('Update-GradeApps'); 'Desfazer' = @('Update-GradeDesfazer'); 'Drivers' = @('Update-GradeDrivers', 'Update-GradeFontes')
}

# Preenche na hora a tela que está aberta. As outras entram numa fila e são preenchidas uma por vez, para a janela não parar.
function Update-Depois([string[]]$Funcoes) {
    foreach ($f in $Funcoes) { if (-not $script:Pendentes.Contains($f)) { $script:Pendentes.Add($f) } }
    Complete-Pendentes $script:FuncoesDaTela[$script:UI.Abas.SelectedTab.Text]
    if ($script:Pendentes.Count) { $script:UI.RelogioTelas.Start() }
}

# Preenche agora o que ainda está na fila: só as funções pedidas ou, sem pedir nenhuma, todas.
# As funções demoradas trabalham em pedaços e devolvem $true enquanto falta algo; -UmPedaco faz só o próximo.
function Complete-Pendentes([string[]]$Funcoes = $script:Pendentes, [switch]$UmPedaco) {
    foreach ($f in $Funcoes) {
        while ($script:Pendentes.Remove($f)) {
            if ((& $f) -eq $true) { $script:Pendentes.Insert(0, $f) }
            if ($UmPedaco) { return }
        }
    }
}

function Update-Tudo {
    if (-not $script:Analise) { return }
    Update-GradeAnalise
    $script:OtimParcial = $null; $script:InicioLidos = 0   # o que foi lido pela metade pode ter mudado
    Update-Depois 'Update-GradeUpgrades', 'Update-GradeJogo', 'Read-LinhasOtim', 'Update-GradeOtim', 'Read-Inicio', 'Update-GradeInicio', 'Update-GradeApps', 'Update-GradeDesfazer'
}

function Start-Interface {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    Initialize-Visual
    [System.Windows.Forms.Application]::EnableVisualStyles()
    Initialize-App
    New-JanelaPrincipal
    Write-Log "=== $($script:NomeApp) $($script:VersaoApp) iniciado ==="
    # Um erro fora do previsto vira um aviso normal do app, em vez da janela técnica do Windows.
    [System.Windows.Forms.Application]::add_ThreadException({ param($s, $e) Write-Log ([string]$e.Exception) 'ERRO'; Show-Erro "Algo deu errado: $($e.Exception.Message)`n`nO app continua funcionando. O erro ficou guardado no Histórico." })
    [System.Windows.Forms.Application]::Run($script:UI.Form)
}
