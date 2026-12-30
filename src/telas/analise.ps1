# Tela Análise do PC.

function Open-Configuracao($Item) {
    if (-not $Item) { $r = $script:UI.GradeAnalise.CurrentRow; if ($r) { $Item = $r.Tag } }
    if (-not $Item -or -not $Item.Url) { [void](Show-Mensagem 'Este item não tem uma tela de configuração.'); return }
    if ($Item.Url -eq 'confiabilidade') { Start-Process perfmon.exe '/rel' } elseif ($Item.Url -match '^aba:(.+)$') { $script:UI.Abas.Ir($script:UI[$Matches[1]]) } else { Start-Process $Item.Url }
}

# O que aparece na coluna que resolve o item com um clique.
function Get-RotuloAcao($Item) {
    if (-not $Item.Url) { '' } elseif ($Item.Url -eq 'aba:AbaInicio') { 'Ver Inicialização' } elseif ($Item.Url -eq 'aba:AbaDrivers') { 'Ver Drivers' } elseif ($Item.Url -eq 'aba:AbaRam') { 'Testar a RAM' } elseif ($Item.Url -eq 'confiabilidade') { 'Ver no Windows' } else { 'Abrir ajuste' }
}

# Os quatro cartões do topo da análise.
function Update-Cartoes {
    $a = $script:Analise
    $usada = $a.RamTotalMB - $a.RamLivreMB
    $g = $a.Gpus | Sort-Object VramGB -Descending | Select-Object -First 1
    $d = $a.Disco
    $dados = @{
        'Memória RAM' = @("$([int](100 * $usada / [math]::Max(1, $a.RamTotalMB)))% em uso", "$(($a.RamLivreMB / 1024).ToString('N1')) GB livres de $($a.RamGB) GB", ($usada / [math]::Max(1, $a.RamTotalMB)))
        'Processador' = @(($a.Cpu -replace '\((R|TM)\)|\s+\d+-Core Processor.*$|^(AMD|Intel)\s+|\s+CPU\s*@.*$', '').Trim(), "$($a.Nucleos) núcleos, $($a.Threads) threads", -1)
        'Placa de vídeo' = if ($g) { @(($g.Nome -replace '^(NVIDIA|AMD|Intel\(R\))\s+'), "$(if ($g.VramGB) { "$($g.VramGB) GB, " })driver de $(Format-Data $g.DataDriver)", -1) } else { @('Não identificada', '', -1) }
        'Disco do Windows' = if ($d) { @("$($d.LivreGB) GB livres", "de $($d.TotalGB) GB, $($d.Midia) $($d.Barramento)", (1 - $d.LivreGB / [math]::Max(1, $d.TotalGB))) } else { @('Não identificado', '', -1) }
    }
    foreach ($nome in $dados.Keys) {
        $c = $script:UI.Cartoes[$nome]
        $p = $script:Parecer | Where-Object { $_.Componente -eq $nome -and ($nome -ne 'Placa de vídeo' -or $_.Tem.StartsWith($g.Nome)) } | Select-Object -First 1
        $c.Valor = $dados[$nome][0]; $c.Detalhe = $dados[$nome][1]; $c.Fracao = $dados[$nome][2]
        $c.Situacao = ''; $c.Tag = $null
        if ($p) { $c.Situacao = $script:NomeNivel[$p.Nivel]; $c.Cor = $script:Cores[$p.Nivel]; if ($p.Url) { $c.Tag = $p; $c.Cursor = 'Hand' } }
        $c.AccessibleName = "$($nome): $($c.Valor), $($c.Detalhe). $($c.Situacao)"
        $c.Invalidate()
    }
}

function Update-GradeAnalise {
    if (-not $script:Analise) { return }
    $ui = $script:UI; $a = $script:Analise
    $script:Parecer = Get-Parecer $a
    $ui.GradeAnalise.Comecar()
    foreach ($p in $script:Parecer) { Add-Linha $ui.GradeAnalise @("$($p.Componente)`n$($p.Tem)", $script:NomeNivel[$p.Nivel], $p.Texto, (Get-RotuloAcao $p)) $p $p.Nivel }
    $ui.GradeAnalise.Terminar()
    $ver = @($script:Parecer | Where-Object { $_.Nivel -in 'Desatualizado', 'Atencao' })
    $ui.Resumo.Text = if ($ver) { "Vale olhar: $(($ver.Componente) -join ', ')." } else { 'Está tudo em ordem com os componentes.' }
    Update-Depois 'Update-Cartoes', 'Update-GradeTop'
}

function Update-GradeTop {
    $g = $script:UI.GradeTop; $a = $script:Analise
    $g.Comecar()
    $g.MaximoBarra = [math]::Max(1, ($a.Top | Measure-Object MB -Maximum).Maximum)
    foreach ($t in $a.Top) { Add-Linha $g @("$($t.Nome)`n$($t.Qtd) processo$(if ($t.Qtd -ne 1) { 's' }), $((100 * $t.MB / $a.RamTotalMB).ToString('0.#'))%", $t.MB) $null '' }
    $g.Terminar()
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaAnalise {
    $ui.GradeAnalise = & $novaGrade @(
        @{ N = 'Comp'; T = 'Componente'; P = 40; K = 'dupla' }; @{ N = 'Sit'; T = 'Situação'; P = 17; K = 'pilula' }; @{ N = 'Txt'; T = 'O que isso significa'; P = 50 }; @{ N = 'Acao'; T = 'Resolver'; P = 18; K = 'link'; M = 128 })
    $ui.GradeAnalise.Vazio = 'Analisando o PC...'
    $ui.GradeAnalise.Add_CellClick({ param($s, $e) if ($e.RowIndex -ge 0 -and $e.ColumnIndex -ge 0 -and $s.Columns[$e.ColumnIndex].Name -eq 'Acao' -and $s.Rows[$e.RowIndex].Tag.Url) { Invoke-Seguro { Open-Configuracao } } })
    $ui.GradeAnalise.Add_KeyDown({ param($s, $e) if ($e.KeyCode -eq 'Enter') { $e.Handled = $true; Invoke-Seguro { Open-Configuracao } } })
    $ui.GradeAnalise.Add_CellDoubleClick({ param($s, $e) if ($e.RowIndex -ge 0 -and $s.Columns[$e.ColumnIndex].Name -ne 'Acao') { Invoke-Seguro { Open-Configuracao } } })
    $ui.GradeTop = & $novaGrade @(
        @{ N = 'Nome'; T = 'Usando memória agora'; P = 58; K = 'dupla' }; @{ N = 'MB'; T = 'Memória (aprox.)'; P = 42; K = 'barra' })
    $cartoes = New-Object System.Windows.Forms.TableLayoutPanel
    $cartoes.Dock = 'Fill'; $cartoes.ColumnCount = 4; $cartoes.RowCount = 1; $cartoes.Margin = & $margem 0 0 0 0
    $i = 0
    foreach ($c in @('Memória RAM', $script:GlifoRam), @('Processador', 0xE950), @('Placa de vídeo', 0xE7F4), @('Disco do Windows', 0xEDA2)) {
        $x = New-Object CentralDoPC.Cartao
        $x.Rotulo = $c[0]; $x.Glifo = [string][char]$c[1]; $x.Dock = 'Fill'; $x.Margin = & $margem $(if ($i) { 6 } else { 0 }) 0 $(if ($i -lt 3) { 6 } else { 0 }) 0
        $x.Add_Click({ if ($this.Tag) { $script:CartaoClicado = $this.Tag; Invoke-Seguro { Open-Configuracao $script:CartaoClicado } } })
        [void]$cartoes.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 25)))
        $cartoes.Controls.Add($x, $i, 0); $ui.Cartoes[$c[0]] = $x; $i++
    }
    $dupla = New-Object System.Windows.Forms.TableLayoutPanel
    $dupla.Dock = 'Fill'; $dupla.ColumnCount = 2; $dupla.RowCount = 1; $dupla.Margin = & $margem 0 12 0 0
    [void]$dupla.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 70)))
    [void]$dupla.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 30)))
    $m1 = & $emoldurar $ui.GradeAnalise; $m2 = & $emoldurar $ui.GradeTop; $m1.Margin = & $margem 0 0 6 0; $m2.Margin = & $margem 6 0 0 0
    $dupla.Controls.Add($m1, 0, 0); $dupla.Controls.Add($m2, 1, 0)
    $painel = New-Object System.Windows.Forms.TableLayoutPanel
    $painel.Dock = 'Fill'; $painel.ColumnCount = 1; $painel.RowCount = 3
    $ui.Faixa = New-Object CentralDoPC.FaixaTemperatura
    $ui.Faixa.Dock = 'Fill'; $ui.Faixa.Margin = & $margem 0 12 0 0; $ui.Faixa.Add_Click({ $script:UI.Abas.Ir($script:UI.AbaMonitor) })
    $ui.Dica.SetToolTip($ui.Faixa, "Clique para ver os gráficos no Monitor.`nA temperatura do processador não aparece: só dá para ler instalando um driver no núcleo do Windows.")
    [void]$painel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle('Absolute', (& $px 146))))
    [void]$painel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle('Absolute', (& $px 82))))
    [void]$painel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle('Percent', 100)))
    $painel.Controls.Add($cartoes, 0, 0); $painel.Controls.Add($ui.Faixa, 0, 1); $painel.Controls.Add($dupla, 0, 2)
    $bAna = New-Botao 'Analisar de novo' { Invoke-Seguro { Start-Analise } } -Principal
    $bDrv1 = New-Botao 'Verificar drivers' { Invoke-Seguro { Start-VerificacaoWU } }
    $bUpg = New-Botao 'Possíveis upgrades' { $script:UI.Abas.Ir($script:UI.AbaUpgrades) }
    $bRel = New-Botao 'Gerar relatório' { Invoke-Seguro { $a = New-Relatorio; Start-Process $a } }
    $pg = & $novaAba 'Análise do PC' 'Analisando os componentes do PC...' $painel @($bAna, $bUpg, $bDrv1, $bRel)
    $ui.Resumo = $pg.Controls | Where-Object { $_ -is [CentralDoPC.Rotulo] } | Select-Object -First 1
}
