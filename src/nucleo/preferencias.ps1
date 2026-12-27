# Preferências da janela, guardadas entre uma abertura e outra.

function Import-Preferencias {
    $script:Preferencias = @{ MenuRecolhido = $false; AvisoTemperatura = $true }
    try {
        $lidas = [System.IO.File]::ReadAllText($script:ArquivoPreferencias) | ConvertFrom-Json
        foreach ($k in @($script:Preferencias.Keys)) { if ($lidas.$k -is [bool]) { $script:Preferencias[$k] = $lidas.$k } }
    }
    catch { }   # sem o arquivo, vale o padrão
}

function Export-Preferencias {
    try { [System.IO.File]::WriteAllText($script:ArquivoPreferencias, ($script:Preferencias | ConvertTo-Json)) }
    catch { Write-Log "Não consegui guardar as preferências: $($_.Exception.Message)" 'AVISO' }
}
