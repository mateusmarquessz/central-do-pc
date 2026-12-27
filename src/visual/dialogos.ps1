# Janelas de aviso, confirmação e erro.

# Monta a janela de aviso ou de confirmação no mesmo visual do app.
function New-Dialogo([string]$Texto, [string]$Icone, [string]$Botoes) {
    $T = [CentralDoPC.Tema]
    $px = { param($v) [CentralDoPC.Tema]::Px($v) }
    $d = New-Object System.Windows.Forms.Form
    $d.Text = $script:NomeApp; $d.Font = $T::Normal; $d.BackColor = $T::Cartao; $d.ForeColor = $T::Texto
    $d.FormBorderStyle = 'FixedDialog'; $d.MaximizeBox = $false; $d.MinimizeBox = $false; $d.ShowInTaskbar = $false; $d.StartPosition = 'CenterParent'
    $d.Add_HandleCreated({ [CentralDoPC.Tema]::Janela($this) })

    $glifo, $cor = switch ($Icone) {
        'Error' { [char]0xEA39; $script:Cores.Desatualizado }
        'Warning' { [char]0xE7BA; $script:Cores.Atencao }
        'Question' { [char]0xE9CE; $T::Destaque }
        default { [char]0xE946; $T::Destaque }
    }
    $larg = & $px 560; $esq = & $px 72; $util = $larg - $esq - (& $px 28)
    # A primeira frase, quando curta, vira título.
    $titulo = ''; $corpo = $Texto.Replace("`r`n", "`n")
    $p = $corpo.IndexOf("`n`n")
    if ($p -gt 0 -and $p -le 90 -and $corpo.Substring(0, $p) -notmatch "`n") { $titulo = $corpo.Substring(0, $p); $corpo = $corpo.Substring($p + 2) }

    $ic = New-Object System.Windows.Forms.Label
    $ic.Text = [string]$glifo; $ic.Font = $T::IconeGrande; $ic.ForeColor = $cor; $ic.AutoSize = $true
    $ic.Location = New-Object System.Drawing.Point((& $px 24), (& $px 24))
    $area = New-Object System.Windows.Forms.Panel
    $area.AutoScroll = $true; $area.Location = New-Object System.Drawing.Point($esq, (& $px 22))
    $y = 0
    foreach ($x in @(@($titulo, $T::Numero), @($corpo, $T::Normal))) {
        if (-not $x[0]) { continue }
        $l = New-Object System.Windows.Forms.Label
        $l.UseMnemonic = $false; $l.Font = $x[1]; $l.Text = $x[0]; $l.AutoSize = $true
        $l.MaximumSize = New-Object System.Drawing.Size(($util - (& $px 20)), 0); $l.Location = New-Object System.Drawing.Point(0, $y)
        $area.Controls.Add($l)
        $y += $l.PreferredSize.Height + (& $px 10)
    }
    $max = [int]([System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Height * 0.65)
    $alt = [math]::Max((& $px 44), [math]::Min($y, $max))
    $area.Size = New-Object System.Drawing.Size($util, $alt)
    $area.Add_HandleCreated({ [CentralDoPC.Tema]::Rolagem($this) })

    $pe = New-Object System.Windows.Forms.FlowLayoutPanel
    $pe.FlowDirection = 'RightToLeft'; $pe.Dock = 'Bottom'; $pe.Height = & $px 60; $pe.BackColor = $T::Fundo; $pe.Padding = New-Object System.Windows.Forms.Padding((& $px 14), (& $px 8), (& $px 20), 0)
    $lista = @(switch ($Botoes) { 'YesNo' { 'Yes', 'No' } 'YesNoCancel' { 'Yes', 'No', 'Cancel' } 'OKCancel' { 'OK', 'Cancel' } default { 'OK' } })
    $nomes = @{ Yes = 'Sim'; No = 'Não'; Cancel = 'Cancelar'; OK = 'OK' }
    $bs = @(foreach ($b in $lista) { $x = New-Botao $nomes[$b] { } -Principal:($b -eq $lista[0]); $x.DialogResult = $b; $x.MinimumSize = New-Object System.Drawing.Size((& $px 96), 0); $x })
    for ($i = $bs.Count - 1; $i -ge 0; $i--) { $bs[$i].TabIndex = $i; $pe.Controls.Add($bs[$i]) }
    $d.AcceptButton = $bs[0]; $d.CancelButton = $bs[-1]
    $d.ClientSize = New-Object System.Drawing.Size($larg, ($alt + (& $px 38) + $pe.Height))
    $d.Controls.AddRange([System.Windows.Forms.Control[]]@($ic, $area, $pe))
    return $d
}

function Show-Mensagem([string]$Texto, [string]$Icone = 'Information', [string]$Botoes = 'OK') {
    if ($Autoteste) { Write-Log "[autoteste] janela de mensagem: $Texto"; return 'No' }
    $d = New-Dialogo $Texto $Icone $Botoes
    try { $r = [string]$d.ShowDialog($script:UI.Form) } finally { $d.Dispose() }
    if ($Botoes -eq 'YesNo' -and $r -ne 'Yes') { return 'No' }   # fechar no X nunca conta como "sim"
    return $r
}

function Show-Erro([string]$Texto) {
    Write-Log $Texto 'ERRO'
    [void](Show-Mensagem $Texto 'Error')
}

function Invoke-Seguro([scriptblock]$Bloco) {
    try { & $Bloco } catch { Show-Erro ('Erro inesperado: ' + $_.Exception.Message) }
}
