# Tela Possíveis upgrades: o que vale trocar no PC e o que a placa-mãe aceita.

function Update-GradeUpgrades {
    if (-not $script:Analise) { return }
    Update-GradeOpcoes
    $script:Upgrades = @(Get-Upgrades $script:Analise); $ui = $script:UI
    $ui.GradeUpgrades.Comecar()
    foreach ($u in $script:Upgrades) { Add-Linha $ui.GradeUpgrades @("$($u.Peca)`n$($u.Tem)", $u.Selo, $u.Ideal, $u.Texto, (Get-RotuloUpgrade $u)) $u $u.Nivel }
    $ui.GradeUpgrades.Terminar()
    foreach ($k in $ui.CartoesUpgrades.Keys) {
        $c = $ui.CartoesUpgrades[$k]; $u = $script:Upgrades | Where-Object Peca -eq $k | Select-Object -First 1
        if ($u) { $c.Valor = $u.Ideal -replace ' DDR.*'; $c.Detalhe = if ($u.Nivel -eq 'EmDia') { 'O que você já tem' } else { "Hoje: $($u.Tem)" }; $c.Situacao = $u.Selo; $c.Cor = $script:Cores[$u.Nivel] } else { $c.Valor = [string][char]0x2013; $c.Detalhe = 'Sem leitura'; $c.Situacao = '' }
        $c.AccessibleName = "$($k): $($c.Valor). $($c.Detalhe). $($c.Situacao)"; $c.Invalidate()
    }
    $gratis = @($script:Upgrades | Where-Object Nivel -eq 'Instalado'); $vale = @($script:Upgrades | Where-Object { $_.Nivel -in 'Desatualizado', 'Atencao' })
    $ui.EstadoUpgrades.Text = "$(if ($vale) { "Comece por: $($vale[0].Peca)." } else { 'Nenhuma troca é urgente neste PC.' })$(if ($gratis) { " Dá para ganhar sem gastar em: $($gratis.Peca -join ', ')." })"
}

# Os cartões e a lista de opções nascem da mesma análise. A escolha continua marcada depois de analisar de novo.
function Update-GradeOpcoes {
    if (-not $script:Analise) { return }
    $g = $script:UI.GradeOpcoes; $antes = @(Get-Marcadas $g | ForEach-Object Nome)
    $g.Comecar(); $script:TrocandoEscolha = $true
    try { foreach ($o in Get-OpcoesUpgrade $script:Analise) { Add-Linha $g @(($o.Nome -in $antes), $o.Peca, "$($o.Nome)`n$($o.Detalhe)", $o.Uso, $o.Texto) $o } } finally { $script:TrocandoEscolha = $false; $g.Terminar() }
    Update-Escolha
}

function Update-Escolha { $script:UI.EstadoOpcoes.Text = Get-ResumoEscolha @(Get-Marcadas $script:UI.GradeOpcoes) }

# Uma escolha por peça: marcar outra opção da mesma peça tira a anterior. Discos e Outros podem ser vários.
function Set-Escolha([int]$Linha) {
    if ($script:TrocandoEscolha) { return }
    $g = $script:UI.GradeOpcoes; $r = $g.Rows[$Linha]
    if ($r.Cells[0].Value -eq $true -and $r.Tag.Peca -notin 'Disco', 'Outros') {
        $script:TrocandoEscolha = $true
        try { foreach ($x in $g.Rows) { if ($x.Index -ne $Linha -and $x.Tag.Peca -eq $r.Tag.Peca -and $x.Cells[0].Value -eq $true) { $x.Cells[0].Value = $false } } } finally { $script:TrocandoEscolha = $false }
    }
    Update-Escolha
}

function Copy-Escolha {
    $e = @(Get-Marcadas $script:UI.GradeOpcoes)
    if (-not $e) { [void](Show-Mensagem 'Marque pelo menos uma opção.'); return }
    $t = @('Meus upgrades, pela Central do PC', '') + @($e | ForEach-Object { "$($_.Peca): $($_.Nome) ($($_.Detalhe))"; "  $($_.Texto)"; '' }) + (Get-ResumoEscolha $e)
    [System.Windows.Forms.Clipboard]::SetText(($t -join "`r`n")); $script:UI.EstadoOpcoes.Text = 'Escolha copiada. Cole onde quiser com Ctrl+V.'
}

# A tela já chega pronta, porque a análise roda ao abrir o app. Na primeira visita, a troca de peças toca uma vez e mostra o resultado.
function Start-AberturaUpgrades {
    if ($script:UpgradesVista -or $Autoteste) { return }
    $script:UpgradesVista = $true
    if (-not $script:Analise -or $script:CenasAbertas.ContainsKey('GradeUpgrades') -or -not [CentralDoPC.Ritmo]::Ligado) { return }   # analisando agora: a cena já está na tela
    foreach ($c in $script:CenasDaTarefa['Complete-Analise']) { if ($c.Tipo -eq 'upgrade') { Show-Cena $c 'abertura' -Ja } }
    $script:UI.RelogioUpgrades.Start()
}

function Get-RotuloUpgrade($u) { if (-not $u.Url) { '' } elseif ($u.Url -like 'http*') { 'Conferir a lista' } elseif ($u.Url -like 'aba:*') { 'Ver Limpeza' } else { 'Abrir ajuste' } }

function Open-Upgrade {
    $r = $script:UI.GradeUpgrades.CurrentRow
    if ($r -and $r.Tag.Url) { Open-Configuracao $r.Tag }
}

function Copy-Upgrades {
    if (-not $script:Upgrades) { [void](Show-Mensagem 'Espere a análise do PC terminar.'); return }
    $t = @('Possíveis upgrades, pela Central do PC', '') + @($script:Upgrades | ForEach-Object { "$($_.Peca) ($($_.Selo))"; "  Hoje: $($_.Tem)"; "  Melhor opção: $($_.Ideal)"; "  $($_.Texto)"; '' })
    [System.Windows.Forms.Clipboard]::SetText(($t -join "`r`n")); $script:UI.EstadoUpgrades.Text = 'Lista copiada. Cole onde quiser com Ctrl+V.'
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaUpgrades {
    $script:Upgrades = $null; $script:TrocandoEscolha = $false; $script:UpgradesVista = $false; $ui.CartoesUpgrades = @{}
    $pagU = New-Object CentralDoPC.Paginas
    $ui.AbasUpgrades = $pagU; $ui.SegUpgrades = New-Object System.Collections.Generic.List[object]
    $corpoU = New-Object System.Windows.Forms.Panel
    $corpoU.Dock = 'Fill'
    $segU = New-Object System.Windows.Forms.FlowLayoutPanel
    $segU.Dock = 'Top'; $segU.AutoSize = $true; $segU.Padding = & $margem 0 0 0 4
    $corpoU.Controls.Add($pagU); $corpoU.Controls.Add($segU)
    $ui.AbaUpgrades = & $novaAba 'Possíveis upgrades' '' $corpoU $null
    $pagU.Add_SelectedIndexChanged({ foreach ($n in $script:UI.SegUpgrades) { $n.Selecionado = ($n.Tag -eq $script:UI.AbasUpgrades.SelectedTab); $n.Invalidate() } })
    $ui.RelogioUpgrades = New-Object System.Windows.Forms.Timer
    $ui.RelogioUpgrades.Interval = [int](1000 * (4 * [CentralDoPC.Cenas]::PassoUpgrade + .8 * [CentralDoPC.Cenas]::FimUpgrade))   # as quatro trocas e o PC aceso
    $ui.RelogioUpgrades.Add_Tick({ $script:UI.RelogioUpgrades.Stop(); Stop-CenaTarefa 'abertura' })
    $form.Add_FormClosed({ $script:UI.RelogioUpgrades.Stop() })
    $abas.Add_SelectedIndexChanged({ if ($script:UI.Abas.SelectedTab -eq $script:UI.AbaUpgrades) { Invoke-Seguro { Start-AberturaUpgrades } } })
    $quatro = & $novosCartoes $ui.CartoesUpgrades @(@('Processador', 0xE950), @('Memória RAM', $script:GlifoRam), @('Placa de vídeo', 0xE7F4), @('Disco', 0xEDA2))
    $ui.GradeUpgrades = & $novaGrade @(
        @{ N = 'Peca'; T = 'O que você tem'; P = 30; K = 'dupla' }; @{ N = 'Sit'; T = 'Vale a pena?'; P = 15; K = 'pilula'; M = 124 }; @{ N = 'Ideal'; T = 'Melhor opção'; P = 20 }; @{ N = 'Txt'; T = 'Por quê'; P = 48 }; @{ N = 'Acao'; T = 'Conferir'; P = 13; K = 'link'; M = 118 }) ''
    $ui.GradeUpgrades.Vazio = 'Analisando o PC...'
    $ui.GradeUpgrades.Add_CellClick({ param($s, $e) if ($e.RowIndex -ge 0 -and $e.ColumnIndex -ge 0 -and $s.Columns[$e.ColumnIndex].Name -eq 'Acao') { Invoke-Seguro { Open-Upgrade } } })
    $ui.GradeUpgrades.Add_KeyDown({ param($s, $e) if ($e.KeyCode -eq 'Enter') { $e.Handled = $true; Invoke-Seguro { Open-Upgrade } } })
    $ui.EstadoUpgrades = New-Rotulo 'Vendo as peças...'
    $ui.EstadoUpgrades.Font = $T::Forte; $ui.EstadoUpgrades.Padding = & $margem 0 0 0 10
    $painelU = New-Object System.Windows.Forms.Panel
    $painelU.Dock = 'Fill'
    $painelU.Controls.Add((& $emoldurar $ui.GradeUpgrades)); $painelU.Controls.Add($quatro); $painelU.Controls.Add($ui.EstadoUpgrades)
    $bUpA = New-Botao 'Analisar de novo' { Invoke-Seguro { Start-Analise } } -Principal
    [void](& $novaAba 'O que vale trocar' 'O que mais compensa neste PC, a partir da sua placa-mãe. O Windows não informa a fonte nem o espaço no gabinete.' $painelU @($bUpA, (New-Botao 'Copiar a lista' { Invoke-Seguro { Copy-Upgrades } })) $pagU)

    $ui.GradeOpcoes = & $novaGrade @(
        @{ N = 'Peca'; T = 'Peça'; P = 16; M = 118 }; @{ N = 'Nome'; T = 'Opção'; P = 32; K = 'dupla' }; @{ N = 'Uso'; T = 'Boa para'; P = 22 }; @{ N = 'Txt'; T = 'Antes de escolher'; P = 48 }) 'Escolher'
    $ui.GradeOpcoes.Vazio = 'Analisando o PC...'
    $ui.GradeOpcoes.Add_CellValueChanged({ param($s, $e) if ($e.ColumnIndex -eq 0 -and $e.RowIndex -ge 0) { Invoke-Seguro { Set-Escolha $e.RowIndex } } })
    $ui.EstadoOpcoes = New-Rotulo 'Marque o que você está pensando em trocar.'
    $ui.EstadoOpcoes.Font = $T::Forte; $ui.EstadoOpcoes.Padding = & $margem 0 0 0 10
    $painelO = New-Object System.Windows.Forms.Panel
    $painelO.Dock = 'Fill'
    $painelO.Controls.Add((& $emoldurar $ui.GradeOpcoes)); $painelO.Controls.Add($ui.EstadoOpcoes)
    [void](& $novaAba 'Escolher opções' ('Só aparece o que cabe neste PC e é melhor que o que você tem. Modelos conferidos em dezembro de 2026: antes de comprar, confirme na lista da fabricante da placa-mãe. O app não compra nada nem mostra preços.') $painelO @(
        (New-Botao 'Copiar minha escolha' { Invoke-Seguro { Copy-Escolha } } -Principal), (New-Botao 'Conferir na fabricante' { Invoke-Seguro { $c = $script:Upgrades | Where-Object { $_.Url -like 'http*' } | Select-Object -First 1; if ($c) { Open-Configuracao $c } else { [void](Show-Mensagem 'Neste PC não há uma lista de processadores para conferir.') } } })) $pagU)
    foreach ($p in $pagU.TabPages) {
        $b = New-Botao $p.Text { $script:UI.AbasUpgrades.Ir($this.Tag) }
        $b.Tag = $p; $b.Selecionado = ($p -eq $pagU.TabPages[0]); $b.Margin = & $margem 0 0 8 4
        $ui.SegUpgrades.Add($b); $segU.Controls.Add($b)
    }
}
