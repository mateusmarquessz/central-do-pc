# Ponto de restauração do Windows, criado antes de qualquer mudança de administrador.

function Show-PerguntaTopo([string]$Texto) {
    $dono = New-Object System.Windows.Forms.Form
    $dono.TopMost = $true; $dono.ShowInTaskbar = $false; $dono.Opacity = 0
    $dono.StartPosition = 'CenterScreen'; $dono.Size = New-Object System.Drawing.Size(1, 1)
    $dono.Show(); $dono.Activate()
    $r = [System.Windows.Forms.MessageBox]::Show($dono, $Texto, $script:NomeApp, 'YesNo', 'Warning')
    $dono.Close(); $dono.Dispose()
    return [string]$r
}

function New-PontoRestauracao {
    $chave = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    $valor = 'SystemRestorePointCreationFrequency'
    $descricao = 'Central do PC ' + (Get-Date -Format 'dd/MM/yyyy HH:mm')
    $anterior = $null
    try { $anterior = (Get-ItemProperty -Path $chave -Name $valor -ErrorAction Stop).$valor } catch { }
    $seqAntes = 0
    try { $seqAntes = [int](@(Get-ComputerRestorePoint -ErrorAction Stop) | Measure-Object -Property SequenceNumber -Maximum).Maximum } catch { }
    $erro = $null
    try {
        # Por padrão o Windows só permite 1 ponto de restauração a cada 24 h.
        # Zeramos esse limite só durante a criação e depois devolvemos o valor original.
        New-ItemProperty -Path $chave -Name $valor -Value 0 -PropertyType DWord -Force | Out-Null
        Checkpoint-Computer -Description $descricao -RestorePointType MODIFY_SETTINGS -ErrorAction Stop -WarningAction SilentlyContinue
    }
    catch { $erro = $_.Exception.Message }
    finally {
        try {
            if ($null -eq $anterior) { Remove-ItemProperty -Path $chave -Name $valor -ErrorAction SilentlyContinue }
            else { New-ItemProperty -Path $chave -Name $valor -Value $anterior -PropertyType DWord -Force | Out-Null }
        } catch { }
    }
    $novo = $null
    try { $novo = @(Get-ComputerRestorePoint -ErrorAction Stop) | Where-Object { $_.SequenceNumber -gt $seqAntes } | Select-Object -Last 1 } catch { }
    if ($novo) {
        return [pscustomobject]@{ Ok = $true; Mensagem = "Ponto de restauração criado: '$descricao' (nº $($novo.SequenceNumber))." }
    }
    if (-not $erro) { $erro = 'O Windows não criou o ponto de restauração.' }
    return [pscustomobject]@{ Ok = $false; Mensagem = $erro }
}
