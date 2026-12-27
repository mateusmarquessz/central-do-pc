# Registro do que acontece (log) e conversão de datas.

function Write-Log {
    param(
        [string[]]$Mensagem,   # várias de uma vez são gravadas juntas, o que é bem mais rápido
        [ValidateSet('INFO', 'AVISO', 'ERRO', 'OK')][string]$Nivel = 'INFO'
    )
    if ($script:ModoElevado) {
        # A janela de administrador não grava no log: devolve as linhas e a janela principal registra.
        foreach ($m in $Mensagem) { $script:LinhasElevado.Add([pscustomobject]@{ Nivel = $Nivel; Mensagem = $m }) }
        $cor = switch ($Nivel) { 'ERRO' { 'Red' } 'AVISO' { 'Yellow' } 'OK' { 'Green' } default { 'Gray' } }
        foreach ($m in $Mensagem) { Write-Host $m -ForegroundColor $cor }
        return
    }
    if (-not $Mensagem) { return }
    $hora = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $linha = @(foreach ($m in $Mensagem) { '{0} [{1}] {2}' -f $hora, $Nivel, $m }) -join "`r`n"
    if ($script:ArquivoLog) {
        try { [System.IO.File]::AppendAllText($script:ArquivoLog, $linha + "`r`n", (New-Object System.Text.UTF8Encoding($true))) } catch { }
    }
    if ($script:UI -and $script:UI.CaixaLog) { $script:UI.CaixaLog.AppendText($linha + "`r`n") }
}

function Format-Data($Valor) {
    if ($Valor) { try { return ([datetime]$Valor).ToString('dd/MM/yyyy') } catch { } }
    return ''
}

function ConvertTo-DataOuNulo($Valor) {
    if ($Valor -is [datetime]) { return $Valor }
    if ($Valor) { try { return [datetime]$Valor } catch { } }
    return $null
}
