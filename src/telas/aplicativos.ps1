# Tela Aplicativos do Windows.

function Update-GradeApps {
    $g = $script:UI.GradeApps
    $g.Comecar()
    foreach ($p in $script:Analise.Apps) { Add-Linha $g @($false, "$($p.Nome)`n$($p.Descricao)", $p.Pacote) $p '' }
    $g.Terminar()
}

function Invoke-RemoverApps {
    $itens = @(Get-Marcadas $script:UI.GradeApps)
    if (-not $itens) { [void](Show-Mensagem 'Marque pelo menos um aplicativo.'); return }
    $txt = "REMOVER estes aplicativos do seu usuário?`n`n" + (($itens | ForEach-Object { "• $($_.Nome): $($_.Descricao)" }) -join "`n") + "`n`nDados guardados só dentro do app são apagados junto. Para ter de volta, é preciso reinstalar pela Loja (a aba Desfazer abre a página certa)."
    if ((Show-Mensagem $txt 'Warning' 'YesNo') -ne 'Yes') { return }
    Write-Log "Remover aplicativos (confirmado pelo usuário): $($itens.Nome -join ', ')"
    Start-Fundo $script:BlocoRemoverApps 'Complete-RemoverApps' 'Removendo aplicativos...' (, $itens)
}

function Complete-RemoverApps($Saida, $Erro) {
    if ($Erro) { Show-Erro "Falha ao remover: $Erro"; return }
    $falhas = @()
    foreach ($r in $Saida) {
        if ($r.Sucesso) {
            Write-Log "  Removido: $($r.Nome)" 'OK'
            $script:Backup.Add([pscustomobject]@{ Tipo = 'app'; Chave = $r.Familia; Nome = "Aplicativo: $($r.Nome)"; Data = (Get-Date).ToString('s'); Original = $null })
        }
        else { Write-Log "  FALHOU: $($r.Nome): $($r.Erro)" 'ERRO'; $falhas += "• $($r.Nome): $($r.Erro)" }
    }
    Export-Backup
    if ($falhas) { [void](Show-Mensagem ("Alguns aplicativos não puderam ser removidos:`n`n" + ($falhas -join "`n")) 'Warning') }
    Start-Analise
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaAplicativos {
    $ui.GradeApps = & $novaGrade @(@{ N = 'Nome'; T = 'Aplicativo'; P = 65; K = 'dupla' }; @{ N = 'Pac'; T = 'Nome técnico'; P = 35 }) 'Remover'
    $bRem = New-Botao 'Remover marcados...' { Invoke-Seguro { Invoke-RemoverApps } } -Principal
    $ui.GradeApps.Contador = $bRem; $ui.GradeApps.Vazio = 'Analisando o PC...'; $ui.GradeApps.SemNada = 'Não sobrou nenhum aplicativo dispensável do Windows.'
    [void](& $novaAba 'Aplicativos do Windows' ('Apps que vieram com o Windows e podem sair sem quebrar nada. Remover libera espaço e limpa o menu Iniciar, ' +
        'mas quase não muda a velocidade. Nenhum vem marcado.') (& $emoldurar $ui.GradeApps) @($bRem))
}
