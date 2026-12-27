# Cópia do estado original: é o que permite desfazer.

function Import-Backup {
    $script:Backup = New-Object System.Collections.Generic.List[object]
    if (-not (Test-Path -LiteralPath $script:ArquivoBackup)) { return }
    try {
        $dados = [System.IO.File]::ReadAllText($script:ArquivoBackup, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
        foreach ($e in @($dados.Itens)) { if ($e) { $script:Backup.Add($e) } }
    }
    catch {
        $copia = $script:ArquivoBackup + '.ilegivel_' + (Get-Date -Format 'yyyyMMdd_HHmmss')
        Move-Item -LiteralPath $script:ArquivoBackup -Destination $copia
        Show-Erro "O arquivo com os valores originais está ilegível e foi guardado em:`n$copia`n`nPara voltar mudanças antigas, use o ponto de restauração (Win+R > rstrui)."
    }
}

function Export-Backup {
    # Grava em um arquivo novo e só então troca, para nunca perder a cópia no meio do caminho.
    $novo = "$($script:ArquivoBackup).novo"
    [System.IO.File]::WriteAllText($novo, ([ordered]@{ Itens = $script:Backup.ToArray() } | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $novo -Destination $script:ArquivoBackup -Force
}

# Tira da lista o que já está igual ao original (foi desfeito ou nem chegou a mudar).
function Optimize-Backup {
    $manter = @(foreach ($e in $script:Backup) {
        if ($e.Tipo -eq 'app') { $e; continue }
        $a = Resolve-Acao $e.Chave
        if ($a -and -not (Test-MesmoEstado $a (Get-EstadoAcao $a) $e.Original)) { $e }
    })
    $script:Backup.Clear()
    foreach ($e in $manter) { $script:Backup.Add($e) }
    Export-Backup
}
