# Tela Limpeza de espaço: o que dá para limpar, as pastas e os arquivos que mais ocupam o disco.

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
    foreach ($g in $script:UI.GradeEspaco, $script:UI.GradeArquivos) { $g.Rows.Clear(); $g.Vazio = 'Medindo o disco. Pode levar um minuto...'; $g.Invalidate() }
    Start-Fundo $script:BlocoEspaco 'Complete-Espaco' 'Medindo as pastas do disco. Pode levar um minuto...' @([double]1, $null, $script:CodigoLimpador)
}

function Complete-Espaco($Saida, $Erro) {
    $ui = $script:UI
    foreach ($g in $ui.GradeEspaco, $ui.GradeArquivos) { $g.Vazio = 'Nada grande por aqui.' }
    if ($Erro) { Show-Erro "Não consegui medir as pastas: $Erro"; return }
    $script:Espaco = @{ Itens = @($Saida | Where-Object { $_ -and $_.Pasta }); Varredura = ($Saida | Where-Object { $_ -and $_.Varredura } | Select-Object -Last 1).Varredura; Pasta = ''; Tipos = New-Object System.Collections.Generic.List[object] }
    Show-Espaco ''
    Update-Depois 'Read-TiposArquivos', 'Update-GradeArquivos'   # a outra lista entra em seguida, para a janela não travar
}

# Sem pasta, mostra a lista principal; com pasta, o que há dentro dela.
function Show-Espaco([string]$Pasta) {
    $ui = $script:UI; $e = $script:Espaco
    if (-not $e) { return }
    $e.Pasta = $Pasta
    $itens = if ($Pasta) { @(Get-ConteudoEspaco $e.Varredura $Pasta) } else { $e.Itens }
    $g = $ui.GradeEspaco
    $g.Comecar()
    foreach ($x in $itens) { Add-Linha $g @("$($x.Nome)`n$($x.Pasta)", [double]$x.GB, $x.Tipo, $x.Uso) $x '' }
    $g.Terminar()
    $ui.VoltarEspaco.Enabled = [bool]$Pasta
    $jogos = @($itens | Where-Object { $_.Tipo -like 'Jogo*' })
    $ui.ResumoEspaco.Text = if ($Pasta) { "$Pasta - $(($e.Varredura.Pastas[$Pasta] / 1GB).ToString('0.0')) GB" } elseif (-not $itens) { 'Nada com 1 GB ou mais.' }
        elseif ($jogos) { "Os jogos somam $(($jogos | Measure-Object GB -Sum).Sum.ToString('0')) GB. Para liberar bastante espaço, comece pelos que você não joga mais." } else { "$($itens.Count) pastas com 1 GB ou mais." }
}

# Duplo clique: entra na pasta. No que não dá para entrar, mostra no Explorador.
function Enter-Espaco {
    $r = $script:UI.GradeEspaco.CurrentRow
    if (-not $r) { return }
    if ($r.Tag.Tipo -eq 'Pasta' -and ($script:Espaco.Varredura.Filhas($r.Tag.Pasta).Count -or @(Get-ConteudoEspaco $script:Espaco.Varredura $r.Tag.Pasta).Count -gt 1)) { Show-Espaco $r.Tag.Pasta } else { Open-PastaEspaco }
}

# Volta para a pasta de cima; acima da pasta por onde você entrou está a lista principal.
function Exit-Espaco {
    $p = $script:Espaco.Pasta
    if (-not $p) { return }
    if ($script:Espaco.Itens.Pasta -contains $p) { Show-Espaco '' } else { Show-Espaco ([System.IO.Path]::GetDirectoryName($p)) }
}

# Descobre de quem é cada arquivo, em pedaços: devolve $true enquanto falta algum.
function Read-TiposArquivos {
    $l = $script:Espaco.Varredura.Arquivos; $t = $script:Espaco.Tipos; $fim = [math]::Min($t.Count + 60, $l.Count)
    while ($t.Count -lt $fim) { $t.Add((Get-TipoArquivo $l[$t.Count].Caminho)) }
    $t.Count -lt $l.Count
}

function Update-GradeArquivos {
    $ui = $script:UI; $l = $script:Espaco.Varredura.Arquivos; $g = $ui.GradeArquivos; $seus = 0.0
    $g.Comecar()
    for ($i = 0; $i -lt [math]::Min(100, $l.Count); $i++) {
        $a = $l[$i]; $tipo, $dono, $nivel = $script:Espaco.Tipos[$i]
        $onde = [System.IO.Path]::GetDirectoryName($a.Caminho) + $(if ($a.Lugares -gt 1) { "`nEstá em $($a.Lugares) pastas, mas ocupa o espaço uma vez só" })
        Add-Linha $g @("$([System.IO.Path]::GetFileName($a.Caminho))`n$onde", ($a.Bytes / 1GB), $tipo, $a.Data, $dono) ([pscustomobject]@{ Pasta = $a.Caminho; Tipo = 'Arquivo' }) $nivel
    }
    $g.Terminar()
    for ($i = 0; $i -lt $l.Count; $i++) { if ($script:Espaco.Tipos[$i][1] -eq 'Você decide') { $seus += $l[$i].Bytes } }
    $ui.ResumoArquivos.Text = if (-not $l.Count) { 'Nenhum arquivo com 100 MB ou mais.' } else { "$(if ($l.Count -gt 100) { "Os 100 maiores de $($l.Count) arquivos" } else { "$($l.Count) arquivos" }) com 100 MB ou mais. $(Format-Tamanho $seus) estão em arquivos que você decide se quer manter." }
}

# Abre a pasta no Explorador; se for um arquivo, já deixa ele selecionado.
function Open-PastaEspaco($Grade = $script:UI.GradeEspaco) {
    $r = $Grade.CurrentRow
    if (-not $r) { [void](Show-Mensagem 'Clique primeiro em uma linha da lista.'); return }
    if (-not (Test-Path -LiteralPath $r.Tag.Pasta)) { [void](Show-Mensagem "$(if ($r.Tag.Tipo -eq 'Arquivo') { 'Este arquivo não existe' } else { 'Esta pasta não existe' }) mais."); return }
    Start-Process explorer.exe $(if ($r.Tag.Tipo -eq 'Arquivo') { "/select,`"$($r.Tag.Pasta)`"" } else { "`"$($r.Tag.Pasta)`"" })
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
    $limpas.Add_SelectedIndexChanged({ Invoke-Seguro { Complete-Pendentes 'Read-TiposArquivos', 'Update-GradeArquivos' }; foreach ($n in $script:UI.SegLimpeza) { $n.Selecionado = ($n.Tag -eq $script:UI.AbasLimpeza.SelectedTab); $n.Invalidate() } })
    $comResumo = { param($grade, $rotulo) $rotulo.Font = $T::Forte; $rotulo.Padding = & $margem 0 0 0 10; $p = New-Object System.Windows.Forms.Panel; $p.Dock = 'Fill'; $p.Controls.Add((& $emoldurar $grade)); $p.Controls.Add($rotulo); $p }

    $ui.GradeLimpeza = & $novaGrade @(
        @{ N = 'Nome'; T = 'O que é'; P = 42; K = 'dupla' }; @{ N = 'MB'; T = 'Ocupa'; P = 14; K = 'barra'; M = 110 }
        @{ N = 'Efeito'; T = 'Efeito de limpar'; P = 32 }; @{ N = 'Sit'; T = 'Situação'; P = 14; K = 'pilula'; M = 124 }) 'Limpar'
    $ui.GradeLimpeza.Add_CellValueChanged({ param($s, $e) if ($e.RowIndex -ge 0 -and $e.ColumnIndex -eq 0) { Update-ResumoLimpeza } })
    $ui.ResumoLimpeza = New-Rotulo 'Medindo...'
    $bLim = New-Botao 'Limpar marcados...' { Invoke-Seguro { Invoke-Limpeza } } -Principal
    $bMdL = New-Botao 'Medir de novo' { Invoke-Seguro { Start-ListaLimpeza } }
    $bLix = New-Botao 'Ver a Lixeira' { Invoke-Seguro { Start-Process explorer.exe 'shell:RecycleBinFolder' } }
    $bWin = New-Botao 'Limpeza do próprio Windows' { Invoke-Seguro { Start-Process $(if ($script:Win10) { 'ms-settings:storagesense' } else { 'ms-settings:storagerecommendations' }) } }
    $ui.GradeLimpeza.Contador = $bLim; $ui.GradeLimpeza.Vazio = 'Medindo...'
    [void](& $novaAba 'Dá para limpar' ('Libera espaço, mas não deixa o PC mais rápido, a não ser que o disco esteja quase cheio. ' +
        'Sobras de atualizações do Windows exigem administrador e ficam no botão Limpeza do próprio Windows.') (& $comResumo $ui.GradeLimpeza $ui.ResumoLimpeza) @($bLim, $bMdL, $bLix, $bWin) $limpas)

    $ui.GradeEspaco = & $novaGrade @(
        @{ N = 'Nome'; T = 'Jogo ou pasta'; P = 54; K = 'dupla' }; @{ N = 'GB'; T = 'Ocupa'; P = 14; F = "0.0' GB'" }; @{ N = 'Tipo'; T = 'Tipo'; P = 16 }; @{ N = 'Uso'; T = 'Usado pela última vez'; P = 18; F = 'dd/MM/yyyy'; M = 150 }) ''
    $ui.GradeEspaco.Columns['GB'].DefaultCellStyle.Font = $T::Forte
    $ui.GradeEspaco.Add_CellDoubleClick({ param($s, $e) if ($e.RowIndex -ge 0) { Invoke-Seguro { Enter-Espaco } } })
    $ui.GradeEspaco.Add_KeyDown({ param($s, $e) if ($e.KeyCode -eq 'Enter') { $e.Handled = $true; Invoke-Seguro { Enter-Espaco } } elseif ($e.KeyCode -eq 'Back') { $e.Handled = $true; Invoke-Seguro { Exit-Espaco } } })
    $ui.GradeEspaco.Vazio = 'Clique em Procurar para ver os jogos e as pastas que mais ocupam o disco.'
    $ui.ResumoEspaco = New-Rotulo 'Procurar pode levar um minuto.'
    $bEsp = New-Botao 'Procurar' { Invoke-Seguro { Start-Espaco } } -Principal
    $ui.VoltarEspaco = New-Botao 'Voltar' { Invoke-Seguro { Exit-Espaco } }; $ui.VoltarEspaco.Enabled = $false
    [void](& $novaAba 'Jogos e pastas' ('Jogos da Steam e da Epic e pastas com 1 GB ou mais, de todos os discos. Dê duplo clique em uma pasta para ver o que há dentro. O app só mostra, não apaga: ' +
        'desinstale jogos pela loja deles e programas pelo Windows. A pasta do Windows fica de fora.') (& $comResumo $ui.GradeEspaco $ui.ResumoEspaco) @($bEsp, $ui.VoltarEspaco, (New-Botao 'Abrir no Explorador' { Invoke-Seguro { Open-PastaEspaco } }), (New-Botao 'Desinstalar programas' { Invoke-Seguro { Start-Process 'ms-settings:appsfeatures' } })) $limpas)
    $ui.GradeArquivos = & $novaGrade @(
        @{ N = 'Nome'; T = 'Arquivo'; P = 54; K = 'dupla' }; @{ N = 'GB'; T = 'Ocupa'; P = 12; F = "0.0' GB'" }; @{ N = 'Tipo'; T = 'O que é'; P = 16; M = 110 }; @{ N = 'Data'; T = 'Mudou em'; P = 13; F = 'dd/MM/yyyy'; M = 96 }; @{ N = 'Dono'; T = 'Apagar?'; P = 16; K = 'pilula'; M = 130 }) ''
    $ui.GradeArquivos.Columns['GB'].DefaultCellStyle.Font = $T::Forte
    $ui.GradeArquivos.Add_CellDoubleClick({ param($s, $e) if ($e.RowIndex -ge 0) { Invoke-Seguro { Open-PastaEspaco $script:UI.GradeArquivos } } })
    $ui.GradeArquivos.Vazio = 'Clique em Procurar para ver os maiores arquivos do disco.'
    $ui.ResumoArquivos = New-Rotulo 'Procurar pode levar um minuto.'
    $bArq = New-Botao 'Procurar' { Invoke-Seguro { Start-Espaco } } -Principal
    [void](& $novaAba 'Arquivos grandes' ('Os maiores arquivos fora da Steam, da Epic e da pasta do Windows. Apague só os marcados como Você decide, e só se reconhecer: o app não apaga nada. ' +
        'Os que são de um programa saem quando você desinstala o programa.') (& $comResumo $ui.GradeArquivos $ui.ResumoArquivos) @($bArq, (New-Botao 'Mostrar no Explorador' { Invoke-Seguro { Open-PastaEspaco $script:UI.GradeArquivos } })) $limpas)
    foreach ($p in $limpas.TabPages) {
        $b = New-Botao $p.Text { $script:UI.AbasLimpeza.SelectedTab = $this.Tag }
        $b.Tag = $p; $b.Selecionado = ($p -eq $limpas.TabPages[0]); $b.Margin = & $margem 0 0 8 4
        $ui.SegLimpeza.Add($b); $segL.Controls.Add($b)
    }
}
