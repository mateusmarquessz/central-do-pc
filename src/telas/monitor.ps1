# Tela Monitor ao vivo.

function Start-Monitor {
    Start-Medicao
    $script:UI.RelogioMonitor.Start()
    $script:UI.PausaMonitor.Text = 'Pausar'
    Update-Monitor
}

function Switch-Monitor {
    if ($script:Monitor -and $script:Monitor.Medidor -and $script:Monitor.Medidor.Medindo) {
        Stop-Medicao
        Update-Monitor
        $script:UI.RelogioMonitor.Stop()
        $script:UI.PausaMonitor.Text = 'Continuar'
        $script:UI.EstadoMonitor.Text = 'Pausado. Os gráficos e os máximos continuam guardados.'
    }
    else { Start-Monitor }
}

function Reset-MaximosMonitor {
    if (-not $script:Monitor) { return }
    $script:Monitor.Maximos = @{}; $script:Monitor.Desde = Get-Date
    if ($script:Monitor.Ultima) { Update-Maximos $script:Monitor.Ultima; Show-Leitura $script:Monitor.Ultima }
    Update-Monitor
}

function Set-PeriodoMonitor([int]$Segundos) {
    foreach ($g in $script:UI.Graficos.Values) { $g.Segundos = $Segundos; $g.Invalidate() }
    foreach ($b in $script:UI.PeriodosMonitor) { $b.Selecionado = ($b.Tag -eq $Segundos); $b.Invalidate() }
}

# Busca o que foi medido desde a última vez e atualiza os gráficos e a faixa de temperatura da Análise.
function Update-Monitor {
    $m = $script:Monitor
    if (-not $m -and $script:PreparoMonitor -and $script:PreparoMonitor.Handle.IsCompleted) { Start-Monitor; return }   # primeira vez: começa assim que o medidor fica pronto
    if (-not $m -or -not $m.Medidor) { return }
    $nova = $null
    while ($l = $m.Medidor.Proxima()) {
        $nova = $l
        Update-Maximos $l
        foreach ($c in $script:UI.Graficos.Keys) { $script:UI.Graficos[$c].Somar($l.Hora, $l.$c) }
        if ($script:Preferencias.AvisoTemperatura) { foreach ($q in Get-AvisosTemperatura $l) { Show-AvisoTemperatura $q } }
    }
    if ($m.Medidor.Erro -and -not $m.Avisou) { $m.Avisou = $true; Write-Log "O Monitor parou de medir: $($m.Medidor.Erro)" 'ERRO' }
    if ($m.Medidor.Medindo) {
        $script:UI.EstadoMonitor.Text = "Medindo desde $($m.Desde.ToString('HH:mm')). Pode minimizar e jogar: a medição continua enquanto a Central estiver aberta."
    }
    elseif ($m.Medidor.Erro) { $script:UI.EstadoMonitor.Text = 'A medição parou por um erro. Veja o Histórico e clique em Continuar para tentar de novo.'; $script:UI.PausaMonitor.Text = 'Continuar' }
    if ($nova) { $m.Ultima = $nova; Show-Leitura $nova }
}

# Mostra o quadro no canto da tela e toca o som de alerta do Windows. O jogo continua em primeiro plano.
function Show-AvisoTemperatura($Item, [switch]$Exemplo) {
    if ($script:UI.Aviso) { $script:UI.Aviso.Close() }
    $titulo = "$($Item.Nome) a $($Item.Valor.ToString('0')) °C"
    $texto = if ($Exemplo) { 'Este é só um exemplo. O aviso de verdade aparece assim, com som, quando algo fica muito quente por 10 segundos.' } else { "Está muito quente. $($script:ConselhoTemperatura[$Item.Medida])" }
    $a = $script:UI.Aviso = New-Object CentralDoPC.Aviso($titulo, $texto, $script:Cores.Desatualizado, 15)
    if ($Autoteste) { $a.Location = New-Object System.Drawing.Point(-20000, -20000) } else { [System.Media.SystemSounds]::Exclamation.Play() }
    $a.Show()
    if (-not $Exemplo) { Write-Log "Temperatura alta: $titulo" 'AVISO' }
}

function Set-AvisoTemperatura([bool]$Sim) {
    $script:Preferencias.AvisoTemperatura = $Sim; $script:AvisosTemperatura = @{}
    $script:UI.BotaoAviso.Selecionado = $Sim; $script:UI.BotaoAviso.Text = "Aviso de temperatura: $(if ($Sim) { 'ligado' } else { 'desligado' })"
}

function Update-FaixaTemperatura($l) {
    $f = $script:UI.Faixa; $t = Get-Temperaturas $l
    $f.Situacao = $t.Situacao; $f.Cor = $script:Cores[$t.Nivel]
    $f.Cores = [System.Drawing.Color[]]@($t.Itens | ForEach-Object { $script:Cores[$_.Nivel] })
    $f.Valores = [string[]]@($t.Itens | ForEach-Object { "$($_.Valor.ToString('0')) °C" }); $f.Nomes = [string[]]@($t.Itens | ForEach-Object { $_.Nome })
    $f.AccessibleName = "Temperatura geral: $($t.Situacao). $(($t.Itens | ForEach-Object { "$($_.Nome): $($_.Valor.ToString('0')) graus" }) -join ', ')"
    $f.Invalidate()
}

function Show-Leitura($l) {
    Update-FaixaTemperatura $l
    if ($l.TempSistema -ge 0 -and -not $script:UI.Graficos.TempSistema.Visible) { $script:UI.Graficos.TempSistema.Visible = $true; $script:UI.LinhaTemperatura.ColumnStyles[2].Width = 33.33; $script:UI.Graficos.TempDisco.Margin = $script:UI.Graficos.Ram.Margin }
    $detalhe = @{
        Cpu  = $(if ($script:UI.Cartoes['Processador'].Valor -notin '...', [string][char]0x2013) { $script:UI.Cartoes['Processador'].Valor } else { "$([Environment]::ProcessorCount) threads" })
        Ram  = "$($l.RamLivre.ToString('0.0')) GB livres de $([math]::Round($l.RamTotal)) GB"
        Gpu  = $(if ($l.Gpu -lt 0) { 'Este PC não informa o uso da placa.' } else {
                (@($(if ($l.Vram -ge 0) { "Memória de vídeo: $($l.Vram.ToString('0.0')) de $([math]::Round($l.VramTotal)) GB" }), $(if ($l.Mhz -ge 0) { "$($l.Mhz) MHz" })) | Where-Object { $_ }) -join '  •  ' })
        TempDisco = $(if ($l.TempDisco -lt 0) { 'Este disco não informa a temperatura.' } elseif ($l.VidaDisco -ge 0) { "Vida útil usada: $($l.VidaDisco.ToString('0'))%" } else { '' })
        TempSistema = 'Medida pelo sensor que a placa-mãe informa ao Windows'
        Temp = $(if ($l.Temp -lt 0) { 'Esta placa não informa a temperatura.' } else {
                (@($(if ($l.Ventoinha -ge 0) { "Ventoinha: $($l.Ventoinha)%" } elseif ($l.Rpm -ge 0) { "Ventoinha: $($l.Rpm) rpm" }), $(if ($l.Watts -ge 0) { "Consumo: $($l.Watts.ToString('0')) W" })) | Where-Object { $_ }) -join '  •  ' })
    }
    foreach ($c in $script:UI.Graficos.Keys) {
        $g = $script:UI.Graficos[$c]; $v = $l.$c; $un = if ($c -like 'Temp*') { ' °C' } else { '%' }
        $sit, $nivel = Get-SituacaoMonitor $c $v
        $g.Valor = if ($v -lt 0) { 'Sem leitura' } else { $v.ToString('0') + $un }
        $g.Detalhe = $detalhe[$c]; $g.Situacao = $sit; $g.Cor = $script:Cores[$nivel]
        $max = $script:Monitor.Maximos[$c]
        $g.Maximo = if ($max) { "Máximo: $($max.Valor.ToString('0'))$un às $($max.Hora.ToString('HH:mm'))" } else { '' }
        $g.Invalidate()
    }
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $margem e os outros atalhos.
function Add-TelaMonitor {
    $script:Monitor = $null
    $ui.Graficos = [ordered]@{}; $ui.PeriodosMonitor = New-Object System.Collections.Generic.List[object]
    # Em cima, o uso; embaixo, as temperaturas. O sensor da placa-mãe só aparece nos PCs que têm um.
    $linhas = New-Object System.Windows.Forms.TableLayoutPanel
    $linhas.Dock = 'Fill'; $linhas.ColumnCount = 1; $linhas.RowCount = 2
    $n = 0
    foreach ($linha in @(@('Cpu', 'Processador', 0xE950, '%'), @('Ram', 'Memória RAM', $script:GlifoRam, '%'), @('Gpu', 'Placa de vídeo', 0xE7F4, '%')),
                       @(@('Temp', 'Placa de vídeo: temperatura', 0xE9CA, '°C'), @('TempDisco', 'SSD: temperatura', 0xE9CA, '°C'), @('TempSistema', 'Placa-mãe: temperatura', 0xE9CA, '°C'))) {
        $tres = New-Object System.Windows.Forms.TableLayoutPanel
        $tres.Dock = 'Fill'; $tres.ColumnCount = 3; $tres.RowCount = 1; $tres.Margin = & $margem 0 $(if ($n) { 6 } else { 0 }) 0 $(if ($n) { 0 } else { 6 })
        [void]$linhas.RowStyles.Add((New-Object System.Windows.Forms.RowStyle('Percent', 50)))
        $i = 0
        foreach ($c in $linha) {
            $g = New-Object CentralDoPC.Grafico
            $g.Rotulo = $c[1]; $g.Glifo = [string][char]$c[2]; $g.Unidade = $c[3]; $g.Dock = 'Fill'; $g.Cor = $script:Cores.Instalado
            $g.Margin = & $margem $(if ($i) { 6 } else { 0 }) 0 $(if ($i -lt 2) { 6 } else { 0 }) 0
            $some = $c[0] -eq 'TempSistema'; $g.Visible = -not $some
            if ($c[0] -eq 'TempDisco') { $g.Margin = & $margem 6 0 0 0 }   # é o último da linha enquanto o da placa-mãe não aparece
            [void]$tres.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', $(if ($some) { 0 } else { 33.33 }))))
            $tres.Controls.Add($g, $i, 0); $ui.Graficos[$c[0]] = $g; $i++
        }
        $linhas.Controls.Add($tres, 0, $n); $n++; $ui.LinhaTemperatura = $tres
    }
    $periodos = New-Object System.Windows.Forms.FlowLayoutPanel
    $periodos.Dock = 'Top'; $periodos.AutoSize = $true; $periodos.Padding = & $margem 0 0 0 6
    foreach ($s in @('1 minuto', 60), @('10 minutos', 600), @('1 hora', 3600)) {
        $b = New-Botao $s[0] { Invoke-Seguro { Set-PeriodoMonitor $this.Tag } }
        $b.Tag = $s[1]; $b.Selecionado = ($s[1] -eq 60); $ui.PeriodosMonitor.Add($b); $periodos.Controls.Add($b)
    }
    $ui.EstadoMonitor = New-Rotulo 'Preparando a medição...'
    $ui.EstadoMonitor.Font = $T::Forte; $ui.EstadoMonitor.Padding = & $margem 0 0 0 10
    $painelM = New-Object System.Windows.Forms.Panel
    $painelM.Dock = 'Fill'
    $painelM.Controls.Add($linhas); $painelM.Controls.Add($periodos); $painelM.Controls.Add($ui.EstadoMonitor)
    $ui.PausaMonitor = New-Botao 'Pausar' { Invoke-Seguro { Switch-Monitor } }
    $ui.BotaoAviso = New-Botao 'Aviso de temperatura: desligado' { Invoke-Seguro { Set-AvisoTemperatura (-not $script:Preferencias.AvisoTemperatura); Export-Preferencias } }
    $ui.AbaMonitor = & $novaAba 'Monitor' ('Em cima, o uso; embaixo, as temperaturas. Uso alto em jogo é normal. Se a placa de vídeo passar de 88 °C ou o SSD de 80 °C, o app avisa com som e um quadro no canto da tela. ' +
        'A temperatura do processador não aparece porque só dá para ler instalando um driver no núcleo do Windows, que os anti-cheats podem bloquear.') $painelM @($ui.PausaMonitor, (New-Botao 'Zerar máximos' { Invoke-Seguro { Reset-MaximosMonitor } }), $ui.BotaoAviso, (New-Botao 'Ver um exemplo do aviso' { Invoke-Seguro { Show-AvisoTemperatura ([pscustomobject]@{ Medida = 'Temp'; Nome = 'Placa de vídeo'; Valor = 90 }) -Exemplo } }))
    Set-AvisoTemperatura $script:Preferencias.AvisoTemperatura
    $ui.RelogioMonitor = New-Object System.Windows.Forms.Timer
    $ui.RelogioMonitor.Interval = 500
    $ui.RelogioMonitor.Add_Tick({ Invoke-Seguro { Update-Monitor } })
    # Começa sozinha logo depois de o app abrir; depois disso só para em Pausar ou ao fechar o app.
    $abas.Add_SelectedIndexChanged({ if ($script:UI.Abas.SelectedTab -eq $script:UI.AbaMonitor -and -not $script:Monitor) { Invoke-Seguro { Start-Monitor } } })
    $form.Add_FormClosed({ $script:UI.RelogioMonitor.Stop(); Stop-Medicao; if ($script:UI.Aviso) { $script:UI.Aviso.Close() } })
}
