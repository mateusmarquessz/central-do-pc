# Tela Otimizações.

# Como está um ajuste agora e se ele pode ser marcado.
function Get-LinhaOtim($i) {
    $estados = @(foreach ($x in $i.Acoes) { $e = Get-EstadoAcao $x; if ($e) { Test-MesmoEstado $x $e (Get-EstadoDesejado $x) } })
    $tela = Test-SoPelaTela $i
    if ($tela -and (Test-MesmoEstado $i.Conferir (Get-EstadoAcao $i.Conferir) (Get-EstadoDesejado $i.Conferir))) { $estados = @($true) }
    if ($estados.Count -eq 0) { $sit = 'Não se aplica'; $nivel = 'NaoVerificado' }
    elseif ($estados -notcontains $false) { $sit = 'Já aplicado'; $nivel = 'EmDia' }
    elseif ($tela) { $sit = 'Pelo Windows'; $nivel = 'NaoVerificado' }
    elseif ([bool](& $i.Rec $script:Analise)) { $sit = 'Recomendado'; $nivel = 'Atencao' }
    else { $sit = 'Opcional'; $nivel = 'NaoVerificado' }
    [pscustomobject]@{ Item = $i; Situacao = $sit; Nivel = $nivel; Recomendado = ($sit -eq 'Recomendado'); Aplicavel = ($sit -in 'Recomendado', 'Opcional'); Efeito = $(if ($sit -eq 'Pelo Windows') { $i.PelaTela } else { $i.Efeito }) }
}

# Vê no Windows como está cada ajuste, um pouco por vez. Devolve $true enquanto faltar algum.
function Read-LinhasOtim {
    $tempo = [System.Diagnostics.Stopwatch]::StartNew()
    if (-not $script:OtimParcial) { $script:OtimParcial = New-Object System.Collections.ArrayList }
    while ($script:OtimParcial.Count -lt $script:Catalogo.Count) {
        if ($tempo.ElapsedMilliseconds -gt 25) { return $true }
        [void]$script:OtimParcial.Add((Get-LinhaOtim $script:Catalogo[$script:OtimParcial.Count]))
    }
    $script:LinhasOtim = $script:OtimParcial.ToArray(); $script:OtimParcial = $null
}

function Update-GradeOtim {
    $g = $script:UI.GradeOtim
    $g.Comecar()
    foreach ($l in $script:LinhasOtim) { $i = $l.Item; Add-Linha $g @($l.Recomendado, "$($i.Nome)`n$($i.Faz)", $l.Efeito, $i.Grupo, $i.Ganho, $l.Situacao) $l $l.Nivel $l.Aplicavel }
    $g.Terminar()
}

# Ajuste que o Windows protege: abre a tela certa dele, e a pessoa muda lá.
function Open-TelaOtim {
    $r = $script:UI.GradeOtim.CurrentRow
    if (-not $r -or -not $r.Tag -or $r.Tag.Situacao -ne 'Pelo Windows') { return }
    if (-not $r.Tag.Item.Tela) { [void](Show-Mensagem "$($r.Tag.Item.Nome)`n`n$($r.Tag.Item.PelaTela)"); return }
    Write-Log "Abrindo a tela do Windows: $($r.Tag.Item.Nome)."; Start-Process $r.Tag.Item.Tela
}

# Na volta para o app, confere só esses ajustes. As outras linhas ficam como a pessoa marcou.
function Update-PelaTela {
    foreach ($r in $script:UI.GradeOtim.Rows) {
        if (-not $r.Tag -or $r.Tag.Situacao -ne 'Pelo Windows') { continue }
        $l = Get-LinhaOtim $r.Tag.Item
        if ($l.Situacao -eq $r.Tag.Situacao) { continue }
        $script:LinhasOtim = @($script:LinhasOtim | ForEach-Object { if ($_.Item.Id -eq $l.Item.Id) { $l } else { $_ } })
        $r.Tag = $l; $r.Cells['Efeito'].Value = $l.Efeito; $r.Cells['Sit'].Value = $l.Situacao; $r.DefaultCellStyle.Tag = $script:Cores[$l.Nivel]
    }
}

function Invoke-AplicarOtimizacoes {
    $itens = @(Get-Marcadas $script:UI.GradeOtim)
    if (-not $itens) { [void](Show-Mensagem 'Marque pelo menos um ajuste na coluna "Aplicar".'); return }
    $ops = @(foreach ($i in $itens) { foreach ($a in $i.Item.Acoes) {
        $atual = Get-EstadoAcao $a; $quero = Get-EstadoDesejado $a
        if ($atual -and -not (Test-MesmoEstado $a $atual $quero)) { New-Operacao (Get-ChaveAcao $a) $i.Item.Nome $quero }
    } })
    if (-not $ops) { [void](Show-Mensagem 'Esses ajustes já estão aplicados.'); return }
    $precisa = @($ops | Where-Object { Test-PrecisaAdmin (Resolve-Acao $_.Chave) }).Count
    $txt = "Aplicar $($itens.Count) ajuste(s)?`n`n" + (($itens | ForEach-Object { "• $($_.Item.Nome)`n    Efeito: $($_.Item.Efeito)" }) -join "`n") + "`n`nO valor original de cada um fica guardado na aba Desfazer."
    if ($precisa) { $txt += "`nO Windows vai pedir permissão de administrador e será criado um ponto de restauração antes." }
    if ((Show-Mensagem $txt 'Question' 'YesNo') -eq 'Yes') { Start-Operacoes $ops 'aplicar' }
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaOtimizacoes {
    $ui.GradeOtim = & $novaGrade @(
        @{ N = 'Nome'; T = 'Ajuste'; P = 50; K = 'dupla' }; @{ N = 'Efeito'; T = 'Efeito colateral'; P = 34 }; @{ N = 'Grupo'; T = 'Grupo'; P = 12; M = 80 }
        @{ N = 'Ganho'; T = 'Ganho'; P = 9 }; @{ N = 'Sit'; T = 'Situação'; P = 13; K = 'pilula' }) 'Aplicar'
    $ui.GradeOtim.Add_CellDoubleClick({ param($s, $e) if ($e.RowIndex -ge 0) { Invoke-Seguro { Open-TelaOtim } } })
    $ui.GradeOtim.Add_KeyDown({ param($s, $e) if ($e.KeyCode -eq 'Enter') { $e.Handled = $true; Invoke-Seguro { Open-TelaOtim } } })
    $ui.Form.Add_Activated({ Invoke-Seguro { Update-PelaTela } })
    $bApl = New-Botao 'Aplicar marcados...' { Invoke-Seguro { Invoke-AplicarOtimizacoes } } -Principal
    $bRec = New-Botao 'Marcar só os recomendados' { Invoke-Seguro { foreach ($r in $script:UI.GradeOtim.Rows) { if ($r.Tag.Aplicavel) { $r.Cells[0].Value = $r.Tag.Recomendado } } } }
    $bNao = New-Botao 'Desmarcar todos' { Invoke-Seguro { foreach ($r in $script:UI.GradeOtim.Rows) { if ($r.Tag.Aplicavel) { $r.Cells[0].Value = $false } } } }
    $ui.GradeOtim.Contador = $bApl; $ui.GradeOtim.Vazio = 'Analisando o PC...'
    [void](& $novaAba 'Otimizações' ('Os recomendados já vêm marcados, mas nada muda até você clicar em Aplicar e confirmar. Tudo pode ser desfeito. ' +
        'O app não mexe em antivírus, firewall, Windows Update nem em proteções que os anti-cheats usam.') (& $emoldurar $ui.GradeOtim) @($bApl, $bRec, $bNao))
}
