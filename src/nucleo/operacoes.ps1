# Aplicar e desfazer mudanças já confirmadas.

function Start-Operacoes([object[]]$Operacoes, [string]$Modo) {
    if ($script:Ocupado) { return }
    if ($Modo -eq 'aplicar') {
        foreach ($op in $Operacoes) {
            if (@($script:Backup | Where-Object { $_.Chave -eq $op.Chave }).Count) { continue }   # o primeiro valor guardado é o original
            $script:Backup.Add([pscustomobject]@{ Tipo = 'ajuste'; Chave = $op.Chave; Nome = $op.Nome; Data = (Get-Date).ToString('s'); Original = (Get-EstadoAcao (Resolve-Acao $op.Chave)) })
        }
        Export-Backup
    }
    Write-Log ("{0}: {1} mudança(s) confirmada(s) pelo usuário." -f $(if ($Modo -eq 'aplicar') { 'Aplicar' } else { 'Desfazer' }), $Operacoes.Count)
    $admin = @($Operacoes | Where-Object { Test-PrecisaAdmin (Resolve-Acao $_.Chave) })
    $comuns = @($Operacoes | Where-Object { -not (Test-PrecisaAdmin (Resolve-Acao $_.Chave)) })
    if (-not $admin) { Complete-Operacoes $comuns @() ''; return }

    if (-not (Start-Elevado $Modo $admin $comuns)) {
        Optimize-Backup
        [void](Show-Mensagem 'A permissão de administrador não foi concedida. Nada foi alterado.' 'Warning')
    }
}

function Complete-Operacoes([object[]]$Comuns, [object[]]$Prontos, [string]$Ponto) {
    $todos = @($Prontos | Where-Object { $_ })
    if ($Comuns) { $todos += @(Invoke-Operacoes $Comuns) }
    Optimize-Backup
    Update-Tudo
    $falhas = @($todos | Where-Object { -not $_.Sucesso })
    $txt = "Mudanças feitas: $($todos.Count - $falhas.Count)`nFalhas: $($falhas.Count)"
    if ($falhas) { $txt += "`n`nNão funcionou:`n" + (($falhas | ForEach-Object { "• $($_.Nome): $($_.Erro)" }) -join "`n") }
    if ($Ponto) { $txt += "`n`n$Ponto" }
    if ($todos.Count -gt $falhas.Count) { $txt += "`n`nReinicie o PC para tudo valer. Se não gostar de algo, use a aba Desfazer." }
    elseif ($falhas) { $txt += "`n`nNada foi alterado." }
    [void](Show-Mensagem $txt $(if ($falhas) { 'Warning' } else { 'Information' }))
}
