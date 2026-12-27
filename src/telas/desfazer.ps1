# Tela Desfazer.

function Update-GradeDesfazer {
    $g = $script:UI.GradeDesfazer
    $g.Comecar()
    foreach ($b in $script:Backup) {
        $orig = if ($b.Tipo -eq 'app') { 'Reinstalar pela Loja da Microsoft' } elseif (-not $b.Original.Existe) { 'Padrão do Windows' } else { [string]$b.Original.Valor }
        Add-Linha $g @($false, (ConvertTo-DataOuNulo $b.Data), "$($b.Nome)`n$($b.Chave)", $orig) $b ''
    }
    $g.Terminar()
}

function Invoke-Desfazer([bool]$Tudo) {
    $itens = @(if ($Tudo) { $script:Backup | Where-Object { $_.Tipo -ne 'app' } } else { Get-Marcadas $script:UI.GradeDesfazer })
    if (-not $itens) { [void](Show-Mensagem $(if ($Tudo) { 'Não há nenhum ajuste para desfazer.' } else { 'Marque pelo menos um item.' })); return }
    $apps = @($itens | Where-Object { $_.Tipo -eq 'app' })
    $ajustes = @($itens | Where-Object { $_.Tipo -ne 'app' })
    if ($ajustes) {
        $txt = "Voltar ao que era antes?`n`n" + (($ajustes.Nome | Select-Object -Unique | ForEach-Object { "• $_" }) -join "`n")
        if ((Show-Mensagem $txt 'Question' 'YesNo') -eq 'Yes') { Start-Operacoes @($ajustes | ForEach-Object { New-Operacao $_.Chave $_.Nome $_.Original }) 'desfazer' }
    }
    foreach ($a in $apps) {
        if ($a.Chave -notmatch '^[\w.-]+$') { continue }
        Write-Log "Abrindo a Loja para reinstalar: $($a.Nome)"
        Start-Process "ms-windows-store://pdp/?PFN=$($a.Chave)"
    }
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaDesfazer {
    $ui.GradeDesfazer = & $novaGrade @(
        @{ N = 'Data'; T = 'Mudado em'; P = 14; F = 'dd/MM/yyyy HH:mm' }; @{ N = 'Nome'; T = 'Item'; P = 60; K = 'dupla' }; @{ N = 'Orig'; T = 'Volta para'; P = 26 }) 'Desfazer'
    $bD1 = New-Botao 'Desfazer marcados...' { Invoke-Seguro { Invoke-Desfazer $false } } -Principal
    $bD2 = New-Botao 'Desfazer todos os ajustes...' { Invoke-Seguro { Invoke-Desfazer $true } }
    $ui.GradeDesfazer.Contador = $bD1; $ui.GradeDesfazer.Vazio = 'Nada para desfazer. Quando você aplicar um ajuste, ele aparece aqui.'
    [void](& $novaAba 'Desfazer' 'Tudo o que este app mudou e ainda está em vigor, com o valor que havia antes. Fica guardado mesmo depois de reiniciar. Para voltar um driver: Gerenciador de Dispositivos > Propriedades > Reverter Driver.' (& $emoldurar $ui.GradeDesfazer) @($bD1, $bD2))
}
