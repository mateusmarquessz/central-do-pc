# Tela Modo Jogo.

function Start-ListaJogo {
    if ($script:Ocupado) { return }
    Start-Fundo $script:BlocoListarJogo 'Complete-ListaJogo' 'Vendo os programas abertos...' @($script:CodigoJogo.ToString())
}

function Complete-ListaJogo($Saida, $Erro) {
    if ($Erro) { Show-Erro "Não consegui listar os programas abertos: $Erro"; return }
    $script:AbertosJogo = @($Saida | Where-Object { $_ -and $_.Id } | Sort-Object MB -Descending)
    Update-GradeJogo
}

function Update-GradeJogo {
    $ui = $script:UI
    $script:PreenchendoJogo = $true
    try {
        $ui.GradeJogo.Comecar()
        $ui.GradeJogo.MaximoBarra = [math]::Max(1, ($script:AbertosJogo | Measure-Object MB -Maximum).Maximum)
        foreach ($g in $script:AbertosJogo) {
            $como = if ($g.Preso) { 'Em uso pelo jogo' } elseif ($g.Forcar) { 'Fecha direto' } else { 'Pede para fechar' }
            $nivel = if ($g.Preso) { 'NaoVerificado' } elseif ($g.MB -ge 500) { 'Desatualizado' } elseif ($g.MB -ge 150) { 'Atencao' } else { 'NaoVerificado' }
            Add-Linha $ui.GradeJogo @(($script:Jogo.Escolhas -contains $g.Id), $g.Nome, $g.MB, $como, $g.Nota) $g $nivel (-not $g.Preso)
        }
    }
    finally { $ui.GradeJogo.Terminar(); $script:PreenchendoJogo = $false }
    $n = @($script:Jogo.Fechados).Count
    $ui.NavJogo.Text = if ($n) { 'Modo Jogo (ligado)' } else { 'Modo Jogo' }
    Update-DicasMenu
    $ui.EstadoJogo.Text = if ($n) {
        "Ligado desde $((ConvertTo-DataOuNulo $script:Jogo.Desde).ToString('dd/MM HH:mm')). Fechados: $(($script:Jogo.Fechados.Nome) -join ', '). Quando terminar de jogar, clique em Reabrir programas."
    } else { 'Desligado. Marque o que pode fechar enquanto você joga; o app lembra da sua escolha.' }
}

function Save-EscolhasJogo {
    if ($script:PreenchendoJogo) { return }
    # Guarda também a escolha dos programas que não estão abertos agora.
    $visiveis = @($script:AbertosJogo | ForEach-Object { $_.Id })
    $marcados = @(Get-Marcadas $script:UI.GradeJogo | ForEach-Object { $_.Id })
    $script:Jogo.Escolhas = @(@($script:Jogo.Escolhas | Where-Object { $visiveis -notcontains $_ }) + $marcados | Select-Object -Unique)
    Export-ModoJogo
}

function Invoke-ModoJogo {
    if ($script:Ocupado) { return }
    $itens = @(Get-Marcadas $script:UI.GradeJogo | Where-Object { -not $_.Preso })
    if (-not $itens) { [void](Show-Mensagem 'Marque pelo menos um programa para fechar.'); return }
    $txt = "Ligar o Modo Jogo?`n`nVou fechar:`n" + (($itens | ForEach-Object { "• $($_.Nome): $($_.Nota)" }) -join "`n") +
           "`n`nSalve antes o que estiver aberto neles. Nada é desinstalado, e depois o botão Reabrir programas traz tudo de volta."
    if ((Show-Mensagem $txt 'Question' 'YesNo') -ne 'Yes') { return }
    Save-EscolhasJogo
    # Anota antes de fechar: se algo der errado no meio, ainda dá para reabrir.
    $ids = @($itens | ForEach-Object { $_.Id })
    $novos = @($itens | Select-Object Id, Nome, Exe, Args, Aumid)
    $script:Jogo.Fechados = @(@($script:Jogo.Fechados | Where-Object { $ids -notcontains $_.Id }) + $novos)
    if (-not $script:Jogo.Desde) { $script:Jogo.Desde = (Get-Date).ToString('s') }
    Export-ModoJogo
    Write-Log "Modo Jogo (confirmado pelo usuário), fechando: $($itens.Nome -join ', ')"
    Start-Fundo $script:BlocoFecharJogo 'Complete-FecharJogo' 'Fechando os programas escolhidos...' @($script:CodigoJogo.ToString(), [string[]]$ids)
}

function Complete-FecharJogo($Saida, $Erro) {
    if ($Erro) { Show-Erro "O Modo Jogo parou no meio: $Erro"; Start-ListaJogo; return }
    $res = @($Saida | Where-Object { $_ -and $_.Id })
    $livre = [int](($Saida | Where-Object { $_ -and $null -ne $_.LiberadoMB } | Select-Object -Last 1).LiberadoMB)
    $ficaram = @($res | Where-Object { -not $_.Fechou })
    $fechou = @($res | Where-Object { $_.Fechou })
    $script:Jogo.Fechados = @($script:Jogo.Fechados | Where-Object { @($ficaram | ForEach-Object { $_.Id }) -notcontains $_.Id })
    $script:Jogo.LiberadoMB = [int]$script:Jogo.LiberadoMB + $livre
    if (-not $script:Jogo.Fechados) { $script:Jogo.Desde = $null; $script:Jogo.LiberadoMB = 0 }
    Export-ModoJogo
    foreach ($r in $res) { if ($r.Fechou) { Write-Log "  Fechado: $($r.Nome)" 'OK' } else { Write-Log "  Continua aberto: $($r.Nome)" 'AVISO' } }
    Write-Log "Memória liberada: $livre MB"
    $txt = "$(if ($fechou) { 'Modo Jogo ligado' } else { 'Nada foi fechado' })`n`nProgramas fechados: $($fechou.Count)`nMemória liberada: $(($livre / 1024).ToString('N1')) GB"
    if ($ficaram) { $txt += "`n`nContinuam abertos, porque não forcei:`n" + (($ficaram | ForEach-Object { "• $($_.Nome)" }) -join "`n") + "`nVeja se estão perguntando algo ou feche você mesmo." }
    if ($fechou) { $txt += "`n`nBom jogo! Pode fechar a Central; a lista para reabrir fica guardada." }
    [void](Show-Mensagem $txt $(if ($ficaram) { 'Warning' } else { 'Information' }))
    Start-ListaJogo
}

function Invoke-ReabrirJogo {
    if ($script:Ocupado) { return }
    $itens = @($script:Jogo.Fechados)
    if (-not $itens) { [void](Show-Mensagem 'O Modo Jogo não fechou nenhum programa.'); return }
    Write-Log "Reabrindo: $($itens.Nome -join ', ')"
    Start-Fundo $script:BlocoReabrirJogo 'Complete-ReabrirJogo' 'Reabrindo os programas...' @($script:CodigoJogo.ToString(), [object[]]$itens)
}

function Complete-ReabrirJogo($Saida, $Erro) {
    if ($Erro) { Show-Erro "Não consegui reabrir os programas: $Erro"; return }
    $falhas = @($Saida | Where-Object { $_ -and $_.Id -and -not $_.Sucesso })
    foreach ($r in @($Saida | Where-Object { $_ -and $_.Id })) { if ($r.Sucesso) { Write-Log "  Reaberto: $($r.Nome)" 'OK' } else { Write-Log "  FALHOU ao reabrir $($r.Nome): $($r.Erro)" 'ERRO' } }
    $script:Jogo.Fechados = @(); $script:Jogo.Desde = $null; $script:Jogo.LiberadoMB = 0
    Export-ModoJogo
    if ($falhas) { [void](Show-Mensagem ("Alguns programas não abriram`n`n" + (($falhas | ForEach-Object { "• $($_.Nome): $($_.Erro)" }) -join "`n")) 'Warning') }
    Start-ListaJogo
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaModoJogo {
    $ui.GradeJogo = & $novaGrade @(
        @{ N = 'Nome'; T = 'Programa aberto'; P = 24 }; @{ N = 'MB'; T = 'Memória agora'; P = 18; K = 'barra' }; @{ N = 'Como'; T = 'Como fecha'; P = 16; K = 'pilula'; M = 134 }
        @{ N = 'Nota'; T = 'Se você fechar'; P = 46 }) 'Fechar'
    $ui.GradeJogo.Vazio = 'Procurando os programas abertos...'; $ui.GradeJogo.SemNada = 'Nenhum programa que dê para fechar. O PC já está livre para o jogo.'
    $ui.GradeJogo.Columns['Nome'].DefaultCellStyle.Font = $T::Forte
    $ui.GradeJogo.Add_CellValueChanged({ param($s, $e) if ($e.ColumnIndex -eq 0 -and $e.RowIndex -ge 0) { Invoke-Seguro { Save-EscolhasJogo } } })
    $ui.EstadoJogo = New-Rotulo ''
    $ui.EstadoJogo.Font = $T::Forte; $ui.EstadoJogo.Padding = & $margem 0 0 0 10
    $painelJ = New-Object System.Windows.Forms.Panel
    $painelJ.Dock = 'Fill'
    $painelJ.Controls.Add((& $emoldurar $ui.GradeJogo)); $painelJ.Controls.Add($ui.EstadoJogo)
    $bJog = New-Botao 'Ligar Modo Jogo...' { Invoke-Seguro { Invoke-ModoJogo } } -Principal
    $bRea = New-Botao 'Reabrir programas' { Invoke-Seguro { Invoke-ReabrirJogo } }
    $bLis = New-Botao 'Atualizar lista' { Invoke-Seguro { Start-ListaJogo } }
    $ui.AbaJogo = & $novaAba 'Modo Jogo' ('Fecha os programas que você marcar para sobrar memória para o jogo, e reabre depois. "Pede para fechar" é como clicar no X: nada é forçado. ' +
        'Jogos, anti-cheats, drivers e peças do Windows ficam sempre de fora.') $painelJ @($bJog, $bRea, $bLis)
    $ui.NavJogo = $ui.Nav[$ui.Nav.Count - 1]
    $abas.Add_SelectedIndexChanged({ if (-not $Autoteste -and $script:UI.Abas.SelectedTab -eq $script:UI.AbaJogo) { Invoke-Seguro { Start-ListaJogo } } })
}
