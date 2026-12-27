# Botões, textos e tabelas usados por todas as telas.

function Set-Ocupado([bool]$Ocupado, [string]$Texto) {
    if ($Ocupado -ne $script:Ocupado) {
        $script:Ocupado = $Ocupado
        foreach ($b in $script:UI.BotoesAcao) { $b.Enabled = -not $Ocupado }
        $script:UI.Progresso.Visible = $Ocupado
    }
    # Com o menu recolhido, o andamento aparece no título da janela.
    $script:UI.Form.Text = if ($Ocupado -and $Texto) { "$($script:NomeApp) - $($Texto.TrimEnd('.'))..." } else { $script:NomeApp }
    if ($Texto) { $script:UI.StatusTexto.Text = $Texto }
}

# Troca a caixa de marcar por um espaço vazio. O valor entra ANTES de a célula ir para a tabela:
# com a aba visível, o Windows mede a célula na hora e daria erro se ela ainda estivesse sem valor.
function Hide-Caixa($Linha) {
    $c = New-Object System.Windows.Forms.DataGridViewTextBoxCell
    $c.Style.NullValue = ''
    $c.Value = ''
    $Linha.Cells[0] = $c
    $c.ReadOnly = $true
}

function New-Grade([object[]]$Colunas, [switch]$ComSelecao) {
    $g = New-Object CentralDoPC.Grade
    $g.Add_DataError({ param($s, $e) $e.ThrowException = $false; Write-Log "Erro ao desenhar a tabela: $($e.Exception.Message)" 'ERRO' })
    if ($ComSelecao) {
        $c = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
        $c.Name = 'Sel'; $c.AutoSizeMode = 'None'; $c.Width = [CentralDoPC.Tema]::Px(74)
        $c.DefaultCellStyle.Padding = New-Object System.Windows.Forms.Padding(0)
        [void]$g.Columns.Add($c)
    }
    foreach ($s in $Colunas) {
        $c = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
        $c.Name = $s.N; $c.HeaderText = $s.T; $c.FillWeight = $s.P; $c.ReadOnly = $true; $c.SortMode = 'Automatic'; $c.Tag = $s.K
        if ($s.F) { $c.DefaultCellStyle.Format = $s.F }
        $c.MinimumWidth = [CentralDoPC.Tema]::Px($(if ($s.M) { $s.M } elseif ($s.K -eq 'pilula') { 114 } else { 60 }))
        if ($s.K -eq 'ponto') { $m = $g.DefaultCellStyle.Padding; $m.Left = [CentralDoPC.Tema]::Px(24); $c.DefaultCellStyle.Padding = $m }
        [void]$g.Columns.Add($c)
    }
    return $g
}

# Use entre $Grade.Comecar() e $Grade.Terminar(), que esvaziam e redesenham a tabela uma vez só.
function Add-Linha($Grade, [object[]]$Valores, $Tag, [string]$Nivel, [bool]$Marcavel = $true) {
    $i = $Grade.Rows.Add($Valores)
    $r = $Grade.Rows[$i]
    $r.Tag = $Tag
    if ($Nivel) { $r.DefaultCellStyle.Tag = $script:Cores[$Nivel] }
    if (-not $Marcavel) {
        Hide-Caixa $r
    }
}

function Get-Marcadas($Grade) {
    [void]$Grade.EndEdit()
    foreach ($r in $Grade.Rows) { if ($r.Tag -and $r.Cells[0].Value -eq $true) { $r.Tag } }
}

function New-Botao([string]$Texto, [scriptblock]$AoClicar, [switch]$Principal) {
    $b = New-Object CentralDoPC.Botao
    $b.Text = $Texto
    $b.Principal = [bool]$Principal
    $b.AutoSize = $true
    $b.AutoSizeMode = 'GrowAndShrink'
    $b.Margin = New-Object System.Windows.Forms.Padding(0, 0, [CentralDoPC.Tema]::Px(8), [CentralDoPC.Tema]::Px(4))
    $b.Add_Click($AoClicar)
    return $b
}

function New-Rotulo([string]$Texto) {
    $l = New-Object CentralDoPC.Rotulo
    $l.Text = $Texto
    return $l
}

function New-PainelBotoes {
    $p = New-Object System.Windows.Forms.FlowLayoutPanel
    $p.Dock = 'Bottom'; $p.AutoSize = $true; $p.WrapContents = $true
    $p.Padding = New-Object System.Windows.Forms.Padding(0, [CentralDoPC.Tema]::Px(12), 0, 0)
    return $p
}
