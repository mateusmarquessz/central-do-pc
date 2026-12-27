# Ler, comparar e mudar o estado de cada ajuste (registro, serviço, tarefa, energia).

function New-AcaoReg([string]$Caminho, [string]$Nome, $Valor, [string]$Tipo = 'DWord') {
    [pscustomobject]@{ T = 'Reg'; Caminho = $Caminho; Nome = $Nome; Valor = $Valor; Tipo = $Tipo }
}

function New-AcaoServico([string]$Nome)                 { [pscustomobject]@{ T = 'Servico'; Caminho = ''; Nome = $Nome; Valor = 'disabled'; Tipo = 'Servico' } }
function New-AcaoTarefa([string]$Pasta, [string]$Nome)  { [pscustomobject]@{ T = 'Tarefa'; Caminho = $Pasta; Nome = $Nome; Valor = 'desativada'; Tipo = 'Tarefa' } }
function New-AcaoEnergia([string]$Guid)                 { [pscustomobject]@{ T = 'Energia'; Caminho = ''; Nome = 'plano'; Valor = $Guid; Tipo = 'Energia' } }

function Get-ChaveAcao($Acao) {
    switch ($Acao.T) {
        'Reg'     { "reg|$($Acao.Caminho)|$($Acao.Nome)" }
        'Servico' { "servico||$($Acao.Nome)" }
        'Tarefa'  { "tarefa|$($Acao.Caminho)|$($Acao.Nome)" }
        'Energia' { 'energia||plano' }
    }
}

# Traduz uma chave gravada em arquivo de volta para uma ação conhecida. Fora do catálogo, só aceita itens de inicialização.
function Resolve-Acao([string]$Chave) {
    # As duas versões de Notícias entram para dar para desfazer mesmo depois de passar do Windows 10 para o 11.
    foreach ($i in @($script:Catalogo) + @($script:Noticias)) { foreach ($a in $i.Acoes) { if ((Get-ChaveAcao $a) -eq $Chave) { return $a } } }
    $partes = $Chave -split '\|', 3
    if ($partes.Count -eq 3 -and $partes[0] -eq 'reg') {
        if ($partes[1] -match '^HK(CU|LM):\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\StartupApproved\\(Run|Run32|StartupFolder)$') {
            return New-AcaoReg $partes[1] $partes[2] '030000000000000000000000' 'Binary'
        }
        if ($partes[1] -match '^HKCU:\\Software\\Classes\\Local Settings\\Software\\Microsoft\\Windows\\CurrentVersion\\AppModel\\SystemAppData\\[^\\]+\\[^\\]+$' -and $partes[2] -eq 'State') {
            return New-AcaoReg $partes[1] 'State' 1
        }
    }
    return $null
}

function Test-PrecisaAdmin($Acao) {
    return ($Acao.T -in 'Servico', 'Tarefa') -or ($Acao.T -eq 'Reg' -and $Acao.Caminho -match '^HKLM:|^HKCU:\\Software\\Policies\\')
}

# O Windows protege este ajuste e só deixa mudar na tela dele?
function Test-SoPelaTela($Item) {
    if (-not $Item.Protecao) { return $false }
    $k = Open-ChaveReg "HKLM:\SYSTEM\CurrentControlSet\Services\$($Item.Protecao)" $false
    if (-not $k) { return $false }
    try { return [int]$k.GetValue('Start', 4) -ne 4 } finally { $k.Close() }   # 4 = desligado
}

function Open-ChaveReg([string]$Caminho, [bool]$Escrita) {
    $raiz, $sub = $Caminho -split ':\\', 2
    if ($raiz -eq 'HKLM') { $base = [Microsoft.Win32.Registry]::LocalMachine }
    elseif ($script:SidUsuario) { $base = [Microsoft.Win32.Registry]::Users; $sub = "$($script:SidUsuario)\$sub" }
    else { $base = [Microsoft.Win32.Registry]::CurrentUser }
    if ($Escrita) { return $base.CreateSubKey($sub) }
    return $base.OpenSubKey($sub)
}

function New-Estado([bool]$Existe, $Valor, [string]$Tipo) { [pscustomobject]@{ Existe = $Existe; Valor = $Valor; Tipo = $Tipo } }

function Get-TarefaAgendada($Acao) {
    $svc = New-Object -ComObject Schedule.Service
    $svc.Connect()
    return $svc.GetFolder($Acao.Caminho).GetTask($Acao.Nome)
}

# Devolve como o ajuste está agora, ou $null se ele não existe neste PC.
function Get-EstadoAcao($Acao) {
    switch ($Acao.T) {
        'Reg' {
            $k = Open-ChaveReg $Acao.Caminho $false
            if (-not $k) { return New-Estado $false $null $Acao.Tipo }
            try {
                $v = $k.GetValue($Acao.Nome, $null, 'DoNotExpandEnvironmentNames')
                if ($null -eq $v) { return New-Estado $false $null $Acao.Tipo }
                $tipo = [string]$k.GetValueKind($Acao.Nome)
                if ($tipo -eq 'Binary') { $v = ($v | ForEach-Object { $_.ToString('X2') }) -join '' }
                return New-Estado $true $v $tipo
            }
            finally { $k.Close() }
        }
        'Servico' {
            $k = Open-ChaveReg "HKLM:\SYSTEM\CurrentControlSet\Services\$($Acao.Nome)" $false
            if (-not $k) { return $null }
            try {
                $modo = switch ([int]$k.GetValue('Start', 3)) { 2 { 'auto' } 3 { 'demand' } 4 { 'disabled' } default { 'outro' } }
                if ($modo -eq 'auto' -and [int]$k.GetValue('DelayedAutostart', 0) -eq 1) { $modo = 'delayed-auto' }
                return New-Estado $true $modo 'Servico'
            }
            finally { $k.Close() }
        }
        'Tarefa' {
            try { $t = Get-TarefaAgendada $Acao } catch { return $null }
            return New-Estado $true $(if ($t.Enabled) { 'ativada' } else { 'desativada' }) 'Tarefa'
        }
        'Energia' {
            $planos = (& powercfg.exe /list) -join "`n"
            if ($planos -notmatch [regex]::Escape($Acao.Valor)) { return $null }
            $m = [regex]::Match($planos, '(?m)([0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}).*\*\s*$')   # o asterisco marca o plano em uso
            if (-not $m.Success) { return $null }
            return New-Estado $true $m.Groups[1].Value.ToLowerInvariant() 'Energia'
        }
    }
}

function Get-EstadoDesejado($Acao) { New-Estado $true $Acao.Valor $Acao.Tipo }

function Test-InicioAtivo($Estado) {
    # O Gerenciador de Tarefas grava o 1º byte ímpar quando o programa está desativado. Ausente = ativado.
    if (-not $Estado.Existe -or -not $Estado.Valor) { return $true }
    return (([Convert]::ToInt32(([string]$Estado.Valor).Substring(0, 2), 16) -band 1) -eq 0)
}

function Test-MesmoEstado($Acao, $A, $B) {
    if (-not $A -or -not $B) { return $false }
    if ($Acao.Tipo -eq 'Binary') { return (Test-InicioAtivo $A) -eq (Test-InicioAtivo $B) }
    if ([bool]$A.Existe -ne [bool]$B.Existe) { return $false }
    if (-not $A.Existe) { return $true }
    return [string]$A.Valor -eq [string]$B.Valor
}

function Set-EstadoAcao($Acao, $Destino) {
    switch ($Acao.T) {
        'Reg' {
            if (-not $Destino.Existe) {
                $k = Open-ChaveReg $Acao.Caminho $false
                if (-not $k) { return }
                $k.Close()
            }
            $k = Open-ChaveReg $Acao.Caminho $true
            try {
                if (-not $Destino.Existe) { $k.DeleteValue($Acao.Nome, $false); return }
                $tipo = [Microsoft.Win32.RegistryValueKind][string]$Destino.Tipo
                $valor = $Destino.Valor
                if ($tipo -eq 'Binary') {
                    $hex = [string]$valor
                    $valor = [byte[]]@(for ($i = 0; $i -lt $hex.Length; $i += 2) { [Convert]::ToByte($hex.Substring($i, 2), 16) })
                }
                elseif ($tipo -eq 'DWord') { $valor = [int]$valor }
                $k.SetValue($Acao.Nome, $valor, $tipo)
            }
            finally { $k.Close() }
        }
        'Servico' {
            $modo = [string]$Destino.Valor
            if ($modo -notin 'auto', 'delayed-auto', 'demand', 'disabled') { throw "Modo de início inválido: $modo" }
            $saida = & sc.exe config $Acao.Nome start= $modo
            if ($LASTEXITCODE -ne 0) { throw "sc.exe recusou a mudança em $($Acao.Nome): $($saida -join ' ')" }
            if ($modo -eq 'disabled') { Stop-Service -Name $Acao.Nome -Force -NoWait -ErrorAction SilentlyContinue -WarningAction SilentlyContinue }
            elseif ($modo -ne 'demand') { Start-Service -Name $Acao.Nome -ErrorAction SilentlyContinue -WarningAction SilentlyContinue }
        }
        'Tarefa' {
            $t = Get-TarefaAgendada $Acao
            $t.Enabled = ([string]$Destino.Valor -eq 'ativada')
        }
        'Energia' {
            if ([string]$Destino.Valor -notmatch '^[0-9a-fA-F-]{36}$') { throw 'Plano de energia inválido.' }
            [void](& powercfg.exe /setactive ([string]$Destino.Valor))
            if ($LASTEXITCODE -ne 0) { throw 'O Windows recusou a troca do plano de energia.' }
        }
    }
}

function New-Operacao([string]$Chave, [string]$Nome, $Destino) { [pscustomobject]@{ Chave = $Chave; Nome = $Nome; Destino = $Destino } }

# Executa as mudanças e confere uma a uma se pegaram mesmo.
function Invoke-Operacoes([object[]]$Operacoes) {
    foreach ($op in $Operacoes) {
        $erro = ''
        try {
            $acao = Resolve-Acao $op.Chave
            if (-not $acao) { throw 'Ajuste desconhecido; ignorado por segurança.' }
            Set-EstadoAcao $acao $op.Destino
            if (-not (Test-MesmoEstado $acao (Get-EstadoAcao $acao) $op.Destino)) { throw 'O Windows não manteve a mudança.' }
        }
        catch {
            $erro = $_.Exception.Message
            if ($_.Exception.GetBaseException() -is [System.UnauthorizedAccessException]) {
                Write-Log "  Resposta do Windows: $erro"
                $erro = 'o Windows não deixou mudar. Pode ser uma proteção dele ou uma regra da empresa.'
            }
        }
        if ($erro) { Write-Log "  FALHOU: $($op.Nome) [$($op.Chave)]: $erro" 'ERRO' } else { Write-Log "  Feito: $($op.Nome) [$($op.Chave)]" 'OK' }
        [pscustomobject]@{ Chave = $op.Chave; Nome = $op.Nome; Sucesso = (-not $erro); Erro = $erro }
    }
}
