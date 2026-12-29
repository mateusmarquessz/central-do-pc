# Janela separada de administrador: só abre quando uma mudança precisa dela.

function Test-Administrador {
    $p = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Invoke-ModoElevado([string]$Caminho) {
    try { $Host.UI.RawUI.WindowTitle = 'Central do PC - aplicando (administrador)' } catch { }
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $resultado = [ordered]@{ PontoCriado = $false; PontoMensagem = ''; Erro = $null; Itens = @(); Linhas = @() }
    try {
        Write-Host "`n  CENTRAL DO PC - não feche esta janela, ela fecha sozinha.`n" -ForegroundColor Cyan
        if (-not (Test-Administrador)) { throw 'Este modo precisa ser executado como administrador.' }
        $tarefa = [System.IO.File]::ReadAllText($Caminho, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
        if ([string]$tarefa.Sid -notmatch '^S-1-[0-9-]+$') { throw 'Usuário inválido no arquivo de tarefa.' }
        $script:SidUsuario = [string]$tarefa.Sid

        if ($tarefa.Modo -in 'aplicar', 'drivers') {
            Write-Log 'Criando ponto de restauração do sistema (pode levar alguns minutos)...'
            $ponto = New-PontoRestauracao
            if (-not $ponto.Ok) {
                Write-Log "Não foi possível criar o ponto de restauração: $($ponto.Mensagem)" 'AVISO'
                $pergunta = "Não foi possível criar o ponto de restauração.`n`nMotivo: $($ponto.Mensagem)`n`n" +
                            "Normalmente a Proteção do Sistema está desligada na unidade $env:SystemDrive.`n`n" +
                            "Deseja LIGAR a Proteção do Sistema e tentar de novo?`n`n(Se escolher Não, nada será alterado.)"
                if ((Show-PerguntaTopo $pergunta) -eq 'Yes') {
                    Enable-ComputerRestore -Drive "$env:SystemDrive\"
                    Write-Log "Proteção do Sistema ligada em $env:SystemDrive (autorizado pelo usuário)."
                    $ponto = New-PontoRestauracao
                }
            }
            $resultado.PontoCriado = [bool]$ponto.Ok
            $resultado.PontoMensagem = [string]$ponto.Mensagem
            if (-not $ponto.Ok) { throw "Sem ponto de restauração nada é alterado. ($($ponto.Mensagem))" }
            Write-Log $ponto.Mensagem 'OK'
        }

        if ($tarefa.Modo -eq 'drivers') {
            $resultado.Itens = @(Install-Drivers @($tarefa.Operacoes | Where-Object { $_.UpdateID -match '^[0-9a-fA-F-]{36}$' }))
        }
        else {
            $ops = @($tarefa.Operacoes | Where-Object { $a = Resolve-Acao $_.Chave; $a -and (Test-PrecisaAdmin $a) })
            Write-Log "Aplicando $($ops.Count) mudança(s) que precisam de administrador..."
            $resultado.Itens = @(Invoke-Operacoes $ops)
        }
    }
    catch {
        $resultado.Erro = $_.Exception.Message
        Write-Log "ERRO: $($resultado.Erro)" 'ERRO'
    }
    finally {
        $resultado.Linhas = $script:LinhasElevado.ToArray()
        [System.IO.File]::WriteAllText("$Caminho.resultado", ($resultado | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
        Write-Host "`nConcluído. Esta janela fecha em 3 segundos..." -ForegroundColor Cyan
        Start-Sleep -Seconds 3
    }
}

# Abre a janela de administrador com a lista do que fazer. Devolve $false se a permissão for negada.
function Start-Elevado([string]$Modo, [object[]]$Operacoes, [object[]]$Guardar) {
    $arq = Join-Path $script:PastaBase ('Temp\tarefa_{0}.json' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    $tarefa = [ordered]@{ Modo = $Modo; Sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value; Operacoes = $Operacoes }
    [System.IO.File]::WriteAllText($arq, ($tarefa | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
    Write-Log 'Pedindo permissão de administrador ao Windows (UAC)...'
    try {
        $proc = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -Verb RunAs -PassThru -ArgumentList (
            '-NoProfile -ExecutionPolicy Bypass -File "{0}" -ArquivoTarefa "{1}"' -f $script:CaminhoScript, $arq)
    }
    catch {
        Remove-Item -LiteralPath $arq -ErrorAction SilentlyContinue
        Write-Log 'Permissão de administrador NÃO concedida. Nada foi alterado.' 'AVISO'
        return $false
    }
    $script:Elevado = [pscustomobject]@{ Processo = $proc; Arquivo = $arq; Modo = $Modo; Guardado = $Guardar }
    Set-Ocupado $true 'Trabalhando... acompanhe na janela de administrador.'
    Start-CenaElevado
    return $true
}

function Complete-Elevado($e) {
    $arqRes = "$($e.Arquivo).resultado"
    if (-not (Test-Path -LiteralPath $arqRes)) {
        Optimize-Backup; Update-Tudo
        Show-Erro 'A janela de administrador fechou antes de terminar. A aba Desfazer mostra o que chegou a mudar.'
        return
    }
    $res = [System.IO.File]::ReadAllText($arqRes, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
    Remove-Item -LiteralPath $arqRes, $e.Arquivo -ErrorAction SilentlyContinue
    foreach ($l in @($res.Linhas)) { if ($l) { Write-Log $l.Mensagem $l.Nivel } }
    if ($res.Erro) {
        Optimize-Backup; Update-Tudo
        Show-Erro "As mudanças não foram concluídas:`n`n$($res.Erro)"
        return
    }
    if ($e.Modo -eq 'drivers') { Complete-Drivers $e.Guardado $res }
    else { Complete-Operacoes $e.Guardado @($res.Itens) ([string]$res.PontoMensagem) }
}
