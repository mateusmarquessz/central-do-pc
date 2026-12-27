# Tela Saúde do PC: desgaste dos discos e erros recentes do Windows.

function Start-Saude {
    Initialize-Medidor   # a leitura dos discos vem no mesmo pacote do Monitor
    $script:SaudeLendo = $true
    $script:UI.GradeSaude.Vazio = 'Lendo os registros do Windows...'
    Start-Fundo $script:BlocoSaude 'Complete-Saude' 'Verificando a saúde do PC...' @($script:DiasSaude)
}

function Complete-Saude($Saida, $Erro) {
    $script:SaudeLendo = $false
    if ($Erro -or -not $Saida) { $script:UI.GradeSaude.Vazio = 'Não deu para ler. Clique em Verificar de novo.'; $script:UI.GradeSaude.Invalidate(); Show-Erro "Não consegui verificar a saúde do PC: $Erro"; return }
    $s = $Saida[-1]; $peso = @{ Desatualizado = 0; Atencao = 1; NaoVerificado = 2; EmDia = 3 }; $i = 0
    $linhas = @(Get-ParecerSaude $s | ForEach-Object { $_ | Add-Member Ordem ($i++) -PassThru } | Sort-Object @{ e = { $peso[$_.Nivel] } }, Ordem)
    $script:Saude = @{ Dados = $s; Linhas = $linhas; Quando = Get-Date }
    $g = $script:UI.GradeSaude
    $g.Comecar()
    foreach ($l in $linhas) { Add-Linha $g @("$($l.Nome)`n$($l.Tem)", $script:NomeNivel[$l.Nivel], $l.Texto, (Get-RotuloAcao $l)) $l $l.Nivel }
    $g.Terminar()
    Update-CartoesSaude $s $linhas
    $ver = @($linhas | Where-Object { $_.Nivel -in 'Desatualizado', 'Atencao' })
    $script:UI.EstadoSaude.ForeColor = $script:Cores[$(if (-not $ver) { 'EmDia' } else { $ver[0].Nivel })]
    $script:UI.EstadoSaude.Text = if ($ver) { "Vale olhar: $($ver.Nome -join ', ')." } else { "Nenhum problema nos últimos $($s.Dias) dias." }
    Write-Log @(@('Saúde do PC:') + @($linhas | ForEach-Object { "  [$($script:NomeNivel[$_.Nivel])] $($_.Nome): $($_.Tem)" }))
}

function Update-CartoesSaude($s, $Linhas) {
    $traco = [string][char]0x2013; $d = $s.Discos | Sort-Object Sistema -Descending | Select-Object -First 1
    $conta = { param($item) $l = $Linhas | Where-Object Nome -eq $item; if (-not $l -or $l.Tem -eq 'Sem leitura') { $traco } elseif ($l.Tem -like 'Nenhum*') { '0' } else { ($l.Tem -split ' ')[0] } }
    $dados = @{
        'Disco do Windows'  = @($(if (-not $d) { $traco } elseif ($d.Smart.Usado -ge 0) { "$([math]::Max(0, 100 - $d.Smart.Usado).ToString('0'))% de vida útil" } elseif ($d.Windows -eq 'Healthy') { 'Saudável' } else { 'Sem leitura' }), $(if ($d) { $d.Nome } else { '' }), ($Linhas | Where-Object { $d -and $_.Nome -like '*do Windows' -and $_.Tem.StartsWith($d.Nome) } | Select-Object -First 1))
        'Desligamentos'     = @((& $conta 'Desligamentos inesperados'), "inesperados, em $($s.Dias) dias", ($Linhas | Where-Object Nome -eq 'Desligamentos inesperados'))
        'Erros de hardware' = @((& $conta 'Erros de hardware'), "em $($s.Dias) dias", ($Linhas | Where-Object Nome -eq 'Erros de hardware'))
        'Estabilidade'      = @($(if ($null -ne $s.Nota) { "$(([double]$s.Nota).ToString('0.0')) de 10" } else { $traco }), $(if ($null -ne $s.Nota) { 'Nota dada pelo próprio Windows' } else { 'O Windows não calculou a nota' }), $null)
    }
    foreach ($k in $dados.Keys) {
        $c = $script:UI.CartoesSaude[$k]; $c.Valor, $c.Detalhe, $l = $dados[$k]; $c.Situacao = ''
        if ($l) { $c.Situacao = $script:NomeNivel[$l.Nivel]; $c.Cor = $script:Cores[$l.Nivel] }
        $c.AccessibleName = "$($k): $($c.Valor), $($c.Detalhe). $($c.Situacao)"; $c.Invalidate()
    }
}

function Open-ItemSaude {
    $r = $script:UI.GradeSaude.CurrentRow
    if ($r -and $r.Tag.Url) { Open-Configuracao $r.Tag }
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaSaude {
    $script:Saude = $null; $script:SaudeLendo = $false
    $ui.CartoesSaude = @{}
    $quatro = & $novosCartoes $ui.CartoesSaude @(@('Disco do Windows', 0xEDA2), @('Desligamentos', 0xE7E8), @('Erros de hardware', 0xE950), @('Estabilidade', 0xE9D2))
    $ui.GradeSaude = & $novaGrade @(
        @{ N = 'Item'; T = 'O que foi verificado'; P = 36; K = 'dupla' }; @{ N = 'Sit'; T = 'Situação'; P = 14; K = 'pilula' }; @{ N = 'Txt'; T = 'O que isso significa'; P = 50 }; @{ N = 'Acao'; T = 'Resolver'; P = 16; K = 'link'; M = 128 }) ''
    $ui.GradeSaude.Vazio = 'Lendo os registros do Windows...'
    $ui.GradeSaude.Add_CellClick({ param($s, $e) if ($e.RowIndex -ge 0 -and $e.ColumnIndex -ge 0 -and $s.Columns[$e.ColumnIndex].Name -eq 'Acao') { Invoke-Seguro { Open-ItemSaude } } })
    $ui.GradeSaude.Add_KeyDown({ param($s, $e) if ($e.KeyCode -eq 'Enter') { $e.Handled = $true; Invoke-Seguro { Open-ItemSaude } } })
    $ui.EstadoSaude = New-Rotulo 'Verificando...'
    $ui.EstadoSaude.Font = $T::Forte; $ui.EstadoSaude.Padding = & $margem 0 0 0 10
    $painelS = New-Object System.Windows.Forms.Panel
    $painelS.Dock = 'Fill'
    $painelS.Controls.Add((& $emoldurar $ui.GradeSaude)); $painelS.Controls.Add($quatro); $painelS.Controls.Add($ui.EstadoSaude)
    $bSau = New-Botao 'Verificar de novo' { Invoke-Seguro { if (-not $script:Ocupado) { Start-Saude } } } -Principal
    $ui.AbaSaude = & $novaAba 'Saúde do PC' "O desgaste dos discos e os erros que o Windows registrou nos últimos $($script:DiasSaude) dias. O app só lê, não corrige nada sozinho." $painelS @($bSau, (New-Botao 'Ver o histórico do Windows' { Invoke-Seguro { Open-Configuracao ([pscustomobject]@{ Url = 'confiabilidade' }) } }))
    # Lê na primeira vez que a tela é aberta, para não pesar ao abrir o app.
    $abas.Add_SelectedIndexChanged({ if ($script:UI.Abas.SelectedTab -eq $script:UI.AbaSaude -and -not $script:Saude -and -not $script:SaudeLendo) { Invoke-Seguro { Start-Saude } } })
}
