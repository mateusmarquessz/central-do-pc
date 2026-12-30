# Trabalhos em segundo plano, para a janela não travar.

function Start-Fundo([scriptblock]$Bloco, [string]$AoTerminar, [string]$Descricao, [object[]]$Argumentos) {
    $ps = [powershell]::Create()
    [void]$ps.AddScript($Bloco.ToString())
    foreach ($x in $Argumentos) { [void]$ps.AddArgument($x) }
    [void]$script:Tarefas.Add([pscustomobject]@{ PS = $ps; Handle = $ps.BeginInvoke(); AoTerminar = $AoTerminar })
    Set-Ocupado $true $Descricao
    Start-CenaTarefa $AoTerminar
}

function Invoke-Relogio {
    $script:UI.Relogio.Stop()
    try {
        foreach ($t in @($script:Tarefas)) {
            if (-not $t.Handle.IsCompleted) { continue }
            [void]$script:Tarefas.Remove($t)
            $saida = $null; $erro = $null
            try { $saida = @($t.PS.EndInvoke($t.Handle)) }
            catch { $erro = if ($_.Exception.InnerException) { $_.Exception.InnerException.Message } else { $_.Exception.Message } }
            $t.PS.Dispose()
            if ($script:Tarefas.Count -eq 0) { Set-Ocupado $false 'Pronto.' }
            Stop-CenaTarefa $t.AoTerminar
            Invoke-Seguro { & $t.AoTerminar $saida $erro }
            if ($Autoteste -and $script:Tarefas.Count -eq 0) {
                if ($script:AutotesteWU) { Complete-Autoteste; return }
                $script:AutotesteWU = $true
                Start-VerificacaoWU
            }
        }
        if ($script:Elevado) {
            $fim = $false
            try { $fim = $script:Elevado.Processo.HasExited } catch { $fim = Test-Path -LiteralPath "$($script:Elevado.Arquivo).resultado" }
            if ($fim) {
                $e = $script:Elevado; $script:Elevado = $null
                Set-Ocupado $false 'Pronto.'
                Stop-CenaTarefa 'elevado'
                Invoke-Seguro { Complete-Elevado $e }
            }
        }
        if ($script:CenasAbertas.Count -and -not $script:Tarefas.Count -and -not $script:Elevado -and -not $script:Pendentes.Count -and -not $script:UI.RelogioUpgrades.Enabled) { Stop-CenaTarefa }   # se algo falhou, nenhuma animação fica para trás
    }
    finally { $script:UI.Relogio.Start() }
}
