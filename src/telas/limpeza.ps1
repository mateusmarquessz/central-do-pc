# Tela Limpeza de espaço: o que dá para limpar e o que mais ocupa o disco.

function Start-ListaLimpeza {
    Start-Fundo $script:BlocoMedirLimpeza 'Complete-ListaLimpeza' 'Medindo o que dá para limpar...' @($script:CodigoLimpeza.ToString(), $script:CodigoLimpador)
}

function Complete-ListaLimpeza($Saida, $Erro) {
    if ($Erro) { Show-Erro "Não consegui medir o que dá para limpar: $Erro"; return }
    $script:Limpeza = @($Saida | Where-Object { $_ -and $_.Id } | Sort-Object @{ e = 'Marcado'; Descending = $true }, @{ e = 'Bytes'; Descending = $true })
    $g = $script:UI.GradeLimpeza
    $g.Comecar()
    $g.MaximoBarra = [math]::Max(1, ($script:Limpeza | Measure-Object Bytes -Maximum).Maximum / 1MB)
    foreach ($x in $script:Limpeza) {
        $vazio = $x.Bytes -lt 1MB
        $sit, $nivel = if ($vazio) { 'Já está limpo', 'NaoVerificado' } elseif ($x.Aberto) { 'Aberto agora', 'Atencao' } elseif ($x.Marcado) { 'Pode limpar', 'EmDia' } else { 'Opcional', 'NaoVerificado' }
        $pode = -not $vazio -and -not $x.Aberto
        $efeito = if ($x.Aberto -and -not $vazio) { 'Feche o programa (veja também perto do relógio) e clique em Medir de novo.' } else { $x.Efeito }
        Add-Linha $g @(($pode -and $x.Marcado), "$($x.Nome)`n$($x.Faz)", [int]($x.Bytes / 1MB), $efeito, $sit) $x $nivel $pode
    }
    $g.Terminar()
    Update-ResumoLimpeza
}

function Update-ResumoLimpeza {
    $d = New-Object System.IO.DriveInfo $env:SystemDrive
    $total = ($script:Limpeza | Measure-Object Bytes -Sum).Sum
    $marcado = (@($script:UI.GradeLimpeza.Rows | Where-Object { $_.Cells[0].Value -eq $true } | ForEach-Object { $_.Tag }) | Measure-Object Bytes -Sum).Sum
    $script:UI.ResumoLimpeza.Text = "Marcado: $(Format-Tamanho $marcado), de $(Format-Tamanho $total) que dá para limpar. O disco $($env:SystemDrive) tem $(Format-Tamanho $d.AvailableFreeSpace) livres."
}

function Invoke-Limpeza {
    if ($script:Ocupado) { return }
    $itens = @(Get-Marcadas $script:UI.GradeLimpeza)
    if (-not $itens) { [void](Show-Mensagem 'Marque pelo menos um item para limpar.'); return }
    $txt = "Apagar $(Format-Tamanho ($itens | Measure-Object Bytes -Sum).Sum) de vez?`n`n" + (($itens | ForEach-Object { "• $($_.Nome): $(Format-Tamanho $_.Bytes)`n    Efeito: $($_.Efeito)" }) -join "`n") +
        "`n`nIsso não passa pela Lixeira e a tela Desfazer não traz de volta. O que estiver em uso fica como está."
    if ((Show-Mensagem $txt 'Warning' 'YesNo') -ne 'Yes') { return }
    Write-Log "Limpar (confirmado pelo usuário): $($itens.Nome -join ', ')"
    Start-Fundo $script:BlocoLimpar 'Complete-Limpeza' 'Limpando...' @($script:CodigoLimpeza.ToString(), [string[]]@($itens.Id))
}

function Complete-Limpeza($Saida, $Erro) {
    if ($Erro) { Show-Erro "A limpeza parou: $Erro"; Start-ListaLimpeza; return }
    $r = @($Saida | Where-Object { $_ -and $_.Nome })
    foreach ($x in $r) {
        if ($x.Aviso) { Write-Log "  $($x.Nome): $($x.Aviso)" 'AVISO' }
        else { Write-Log "  $($x.Nome): $(Format-Tamanho $x.Bytes) em $($x.Arquivos) arquivos$(if ($x.Presos) { ", $($x.Presos) em uso ficaram" })" 'OK' }
    }
    $presos = ($r | Measure-Object Presos -Sum).Sum
    $txt = "Pronto: $(Format-Tamanho ($r | Measure-Object Bytes -Sum).Sum) liberados."
    if ($presos) { $txt += "`n`n$presos arquivo$(if ($presos -ne 1) { 's estavam em uso e ficaram.' } else { ' estava em uso e ficou.' })" }
    $avisos = @($r | Where-Object { $_.Aviso })
    if ($avisos) { $txt += "`n`n" + (($avisos | ForEach-Object { "• $($_.Nome): $($_.Aviso)." }) -join "`n") }
    [void](Show-Mensagem $txt)
    Start-ListaLimpeza
}

function Start-Espaco {
    if ($script:Ocupado) { return }
    Initialize-Limpador
    Start-Fundo $script:BlocoEspaco 'Complete-Espaco' 'Medindo as pastas do disco. Pode levar um minuto...' @([double]1)
}

function Complete-Espaco($Saida, $Erro) {
    if ($Erro) { Show-Erro "Não consegui medir as pastas: $Erro"; return }
    $itens = @($Saida | Where-Object { $_ -and $_.Pasta })
    $g = $script:UI.GradeEspaco
    $g.Rows.Clear()
    foreach ($x in $itens) { Add-Linha $g @("$($x.Nome)`n$($x.Pasta)", [double]$x.GB, $x.Tipo, $x.Uso) $x '' }
    $jogos = @($itens | Where-Object { $_.Tipo -like 'Jogo*' })
    $script:UI.ResumoEspaco.Text = if (-not $itens) { 'Nada com 1 GB ou mais.' } elseif ($jogos) { "Os jogos somam $(($jogos | Measure-Object GB -Sum).Sum.ToString('0')) GB. Para liberar bastante espaço, comece pelos que você não joga mais." } else { "$($itens.Count) pastas com 1 GB ou mais." }
}

function Open-PastaEspaco {
    $r = $script:UI.GradeEspaco.CurrentRow
    if (-not $r) { [void](Show-Mensagem 'Clique primeiro em uma linha da lista.'); return }
    if (-not (Test-Path -LiteralPath $r.Tag.Pasta)) { [void](Show-Mensagem 'Esta pasta não existe mais.'); return }
    Start-Process explorer.exe "`"$($r.Tag.Pasta)`""
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaLimpeza {
    $limpas = New-Object CentralDoPC.Paginas
    $ui.AbasLimpeza = $limpas; $ui.SegLimpeza = New-Object System.Collections.Generic.List[object]
    $corpoL = New-Object System.Windows.Forms.Panel
    $corpoL.Dock = 'Fill'
    $segL = New-Object System.Windows.Forms.FlowLayoutPanel
    $segL.Dock = 'Top'; $segL.AutoSize = $true; $segL.Padding = & $margem 0 0 0 4
    $corpoL.Controls.Add($limpas); $corpoL.Controls.Add($segL)
    $ui.AbaLimpeza = & $novaAba 'Limpeza' '' $corpoL $null
    $limpas.Add_SelectedIndexChanged({ foreach ($n in $script:UI.SegLimpeza) { $n.Selecionado = ($n.Tag -eq $script:UI.AbasLimpeza.SelectedTab); $n.Invalidate() } })
    $comResumo = { param($grade, $rotulo) $rotulo.Font = $T::Forte; $rotulo.Padding = & $margem 0 0 0 10; $p = New-Object System.Windows.Forms.Panel; $p.Dock = 'Fill'; $p.Controls.Add((& $emoldurar $grade)); $p.Controls.Add($rotulo); $p }

    $ui.GradeLimpeza = & $novaGrade @(
        @{ N = 'Nome'; T = 'O que é'; P = 42; K = 'dupla' }; @{ N = 'MB'; T = 'Ocupa'; P = 14; K = 'barra'; M = 110 }
        @{ N = 'Efeito'; T = 'Efeito de limpar'; P = 32 }; @{ N = 'Sit'; T = 'Situação'; P = 14; K = 'pilula'; M = 124 }) 'Limpar'
    $ui.GradeLimpeza.Add_CellValueChanged({ param($s, $e) if ($e.RowIndex -ge 0 -and $e.ColumnIndex -eq 0) { Update-ResumoLimpeza } })
    $ui.ResumoLimpeza = New-Rotulo 'Medindo...'
    $bLim = New-Botao 'Limpar marcados...' { Invoke-Seguro { Invoke-Limpeza } } -Principal
    $bMdL = New-Botao 'Medir de novo' { Invoke-Seguro { Start-ListaLimpeza } }
    $bLix = New-Botao 'Ver a Lixeira' { Invoke-Seguro { Start-Process explorer.exe 'shell:RecycleBinFolder' } }
    $bWin = New-Botao 'Limpeza do próprio Windows' { Invoke-Seguro { Start-Process 'ms-settings:storagerecommendations' } }
    $ui.GradeLimpeza.Contador = $bLim; $ui.GradeLimpeza.Vazio = 'Medindo...'
    [void](& $novaAba 'Dá para limpar' ('Libera espaço, mas não deixa o PC mais rápido, a não ser que o disco esteja quase cheio. ' +
        'Sobras de atualizações do Windows exigem administrador e ficam no botão Limpeza do próprio Windows.') (& $comResumo $ui.GradeLimpeza $ui.ResumoLimpeza) @($bLim, $bMdL, $bLix, $bWin) $limpas)

    $ui.GradeEspaco = & $novaGrade @(
        @{ N = 'Nome'; T = 'Jogo ou pasta'; P = 54; K = 'dupla' }; @{ N = 'GB'; T = 'Ocupa'; P = 14; F = "0.0' GB'" }; @{ N = 'Tipo'; T = 'Tipo'; P = 16 }; @{ N = 'Uso'; T = 'Jogado pela última vez'; P = 18; F = 'dd/MM/yyyy'; M = 150 }) ''
    $ui.GradeEspaco.Columns['GB'].DefaultCellStyle.Font = $T::Forte
    $ui.GradeEspaco.Add_CellDoubleClick({ param($s, $e) if ($e.RowIndex -ge 0) { Invoke-Seguro { Open-PastaEspaco } } })
    $ui.GradeEspaco.Vazio = 'Clique em Procurar para ver os jogos e as pastas que mais ocupam o disco.'
    $ui.ResumoEspaco = New-Rotulo 'Procurar pode levar um minuto.'
    $bEsp = New-Botao 'Procurar' { Invoke-Seguro { Start-Espaco } } -Principal
    [void](& $novaAba 'O que mais ocupa' ('Jogos da Steam e da Epic e pastas com 1 GB ou mais. O app só mostra, não apaga: desinstale jogos pela loja deles e programas pelo Windows. ' +
        'Não apague pastas de programas na mão.') (& $comResumo $ui.GradeEspaco $ui.ResumoEspaco) @($bEsp, (New-Botao 'Abrir a pasta' { Invoke-Seguro { Open-PastaEspaco } }), (New-Botao 'Desinstalar programas' { Invoke-Seguro { Start-Process 'ms-settings:appsfeatures' } })) $limpas)
    foreach ($p in $limpas.TabPages) {
        $b = New-Botao $p.Text { $script:UI.AbasLimpeza.SelectedTab = $this.Tag }
        $b.Tag = $p; $b.Selecionado = ($p -eq $limpas.TabPages[0]); $b.Margin = & $margem 0 0 8 4
        $ui.SegLimpeza.Add($b); $segL.Controls.Add($b)
    }
}
