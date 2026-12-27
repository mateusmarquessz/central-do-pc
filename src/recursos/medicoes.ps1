# Antes e depois: mede o PC, guarda cada medição e compara duas delas (só leitura).

# Folga = diferença que acontece sozinha de uma medição para outra; até ela, conta como igual.
$script:Medidas = [ordered]@{
    Memoria   = @{ T = 'Memória em uso';         G = $script:GlifoRam; Un = ' GB'; F = '0.0'; Folga = 0.3; Maior = $false }
    Programas = @{ T = 'Programas abertos';      G = 0xECAA; Un = '';    F = '0';   Folga = 0;   Maior = $false }
    Inicio    = @{ T = 'Abrem com o Windows';    G = 0xE7E8; Un = '';    F = '0';   Folga = 0;   Maior = $false }
    Entrada   = @{ T = 'Até a tela de entrada';  G = 0xE916; Un = ' s';  F = '0';   Folga = 3;   Maior = $false }
    Cpu       = @{ T = 'Processador em repouso'; G = 0xE950; Un = '%';   F = '0';   Folga = 2;   Maior = $false }
    Disco     = @{ T = 'Espaço livre no disco';  G = 0xEDA2; Un = ' GB'; F = '0';   Folga = 1;   Maior = $true }
}

# Roda em segundo plano. Observa por alguns segundos e usa a média, para um pico não enganar.
$script:BlocoMedir = {
    param($CodigoJogo, [int]$Segundos)
    . ([scriptblock]::Create($CodigoJogo))
    $m = New-Object CentralDoPC.Medidor
    try { $m.Iniciar(); Start-Sleep -Milliseconds ($Segundos * 1000 + 400) } finally { $m.Parar() }
    $l = @(while ($x = $m.Proxima()) { $x })
    if (-not $l) { throw "A medição não funcionou. $($m.Erro)" }
    $nomes = @(Get-Abertos | ForEach-Object { $_.Nome } | Sort-Object -Unique)
    $entrada = (Get-CimInstance Win32_Process -Filter "Name='winlogon.exe'" -Property Name, CreationDate | Sort-Object CreationDate | Select-Object -First 1).CreationDate
    [pscustomobject]@{
        MemoriaGB = ($l | ForEach-Object { $_.RamTotal - $_.RamLivre } | Measure-Object -Average).Average
        Cpu = ($l | Measure-Object Cpu -Average).Average
        Nomes = $nomes; Processos = @(Get-Process).Count; TelaEntrada = $entrada
        DiscoGB = (New-Object System.IO.DriveInfo $env:SystemDrive).AvailableFreeSpace / 1GB
    }
}

# Quando o PC foi ligado pela última vez e como. Tipo 0 = Reiniciar; 1 = Desligar e ligar com a Inicialização rápida; 2 = hibernação.
function Get-Ligada {
    try {
        $e = Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Boot'; Id = 27 } -MaxEvents 1 -ErrorAction Stop
        return [pscustomobject]@{ Quando = $e.TimeCreated; Tipo = [int]$e.Properties[0].Value }
    }
    catch { return [pscustomobject]@{ Quando = (Get-CimInstance Win32_OperatingSystem -Property LastBootUpTime).LastBootUpTime; Tipo = -1 } }
}

function New-Medicao($Bruto, $Ligada, [datetime]$Agora, [int]$Inicio) {
    # Só dá para saber o tempo de ligar depois de Reiniciar: na Inicialização rápida a tela de entrada já existia antes.
    $seg = if ($Ligada.Tipo -eq 0 -and $Bruto.TelaEntrada) { ($Bruto.TelaEntrada - $Ligada.Quando).TotalSeconds } else { -1 }
    [pscustomobject]@{
        Id = [guid]::NewGuid().ToString('N'); Data = $Agora.ToString('s'); LigadoMin = [int][math]::Max(0, [math]::Floor(($Agora - $Ligada.Quando).TotalMinutes))
        Memoria = [math]::Round($Bruto.MemoriaGB, 1); Programas = @($Bruto.Nomes).Count; Nomes = @($Bruto.Nomes); Processos = $Bruto.Processos; Inicio = $Inicio
        Entrada = $(if ($seg -gt 0 -and $seg -lt 600) { [int]$seg } else { $null }); Cpu = [math]::Round($Bruto.Cpu, 1); Disco = [math]::Round($Bruto.DiscoGB, 1)
    }
}

# Entre 2 e 15 minutos depois de ligar o PC já assentou e você ainda não abriu quase nada: é o momento comparável.
function Test-BoaMedicao([int]$LigadoMin) { $LigadoMin -ge 2 -and $LigadoMin -le 15 }

function Format-Ligado([int]$Min) { if ($Min -lt 60) { "$Min min" } elseif ($Min -lt 2880) { "$([math]::Floor($Min / 60)) h" } else { "$([math]::Floor($Min / 1440)) dias" } }

function Format-Medida([string]$Medida, $Valor) {
    $m = $script:Medidas[$Medida]
    if ($null -eq $Valor) { 'Sem medida' } else { ([double]$Valor).ToString($m.F) + $m.Un }
}

function Get-Diferenca([string]$Medida, $Antes, $Depois) {
    if ($null -eq $Antes -or $null -eq $Depois) { return [pscustomobject]@{ Texto = ''; Nivel = 'NaoVerificado'; Valor = $null } }
    $m = $script:Medidas[$Medida]
    $v = [math]::Round([double]$Depois - [double]$Antes, 1)
    if ([math]::Abs($v) -le $m.Folga) { return [pscustomobject]@{ Texto = 'Igual'; Nivel = 'NaoVerificado'; Valor = 0 } }
    [pscustomobject]@{ Texto = $(if ($v -gt 0) { '+' } else { [string][char]0x2212 }) + [math]::Abs($v).ToString($m.F) + $m.Un; Nivel = $(if (($v -gt 0) -eq $m.Maior) { 'EmDia' } else { 'Atencao' }); Valor = $v }
}

# A conclusão em uma ou duas frases, e se dá para confiar nela.
function Get-Conclusao($Antes, $Depois) {
    if (-not $Antes) { return @('Passo 1: reinicie o PC, espere 3 minutos sem abrir nada e clique em Medir agora. Esse será o seu Antes.', '') }
    if (-not $Depois) { return @('Antes guardado. Passo 2: aplique os ajustes, reinicie, espere 3 minutos sem abrir nada e clique em Medir agora de novo.', '') }
    $d = Get-Diferenca 'Memoria' $Antes.Memoria $Depois.Memoria
    $frase = if ($d.Valor -lt 0) { "A memória em uso caiu $([math]::Abs($d.Valor).ToString('0.0')) GB." } elseif ($d.Valor -gt 0) { "A memória em uso subiu $($d.Valor.ToString('0.0')) GB." } else { 'A memória em uso ficou praticamente igual.' }
    if (-not (Test-BoaMedicao $Antes.LigadoMin) -or -not (Test-BoaMedicao $Depois.LigadoMin)) {
        return @("$frase Mas esta comparação pode enganar: o Antes foi medido $(Format-Ligado $Antes.LigadoMin) depois de ligar o PC, e o Depois, $(Format-Ligado $Depois.LigadoMin) depois. O ideal é medir os dois uns 3 minutos depois de reiniciar.", 'Atencao')
    }
    $mais = @($Depois.Nomes | Where-Object { @($Antes.Nomes) -notcontains $_ })
    if ($mais) { return @("$frase No Depois havia programas abertos que não estavam no Antes: $($mais -join ', '). Eles também pesam na conta.", 'Atencao') }
    return @("$frase A comparação é justa: as duas medições foram feitas pouco depois de ligar o PC.", '')
}

function Import-Medicoes {
    $script:Medicoes = @{ Itens = @(); Antes = ''; Depois = '' }
    if (-not (Test-Path -LiteralPath $script:ArquivoMedicoes)) { return }
    try {
        $d = [System.IO.File]::ReadAllText($script:ArquivoMedicoes, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
        $script:Medicoes.Itens = @($d.Itens | Where-Object { $_ -and $_.Id })
        $script:Medicoes.Antes = [string]$d.Antes; $script:Medicoes.Depois = [string]$d.Depois
    }
    catch { Write-Log "Não consegui ler as medições guardadas. ($($_.Exception.Message))" 'AVISO' }
}

function Export-Medicoes {
    $novo = "$($script:ArquivoMedicoes).novo"
    [System.IO.File]::WriteAllText($novo, ($script:Medicoes | ConvertTo-Json -Depth 5), (New-Object System.Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $novo -Destination $script:ArquivoMedicoes -Force
}

# A primeira medição vira o Antes; cada nova vira o Depois.
function Add-Medicao($Medicao) {
    $script:Medicoes.Itens = @($script:Medicoes.Itens) + $Medicao
    if (-not $script:Medicoes.Antes) { $script:Medicoes.Antes = $Medicao.Id } else { $script:Medicoes.Depois = $Medicao.Id }
    Export-Medicoes
}

function Set-PapelMedicao([string]$Papel, [string]$Id) {
    $outro = if ($Papel -eq 'Antes') { 'Depois' } else { 'Antes' }
    if ($script:Medicoes[$outro] -eq $Id) { $script:Medicoes[$outro] = $script:Medicoes[$Papel] }   # a mesma medição nos dois lados: troca
    $script:Medicoes[$Papel] = $Id
    if (-not $script:Medicoes.Antes) { $script:Medicoes.Antes = $script:Medicoes.Depois; $script:Medicoes.Depois = '' }
    Export-Medicoes
}

function Remove-Medicao([string]$Id) {
    $script:Medicoes.Itens = @($script:Medicoes.Itens | Where-Object { $_.Id -ne $Id })
    foreach ($p in 'Antes', 'Depois') { if ($script:Medicoes[$p] -eq $Id) { $script:Medicoes[$p] = '' } }
    $livres = @($script:Medicoes.Itens | Where-Object { $_.Id -notin $script:Medicoes.Antes, $script:Medicoes.Depois })
    if (-not $script:Medicoes.Antes) {
        if ($livres) { $script:Medicoes.Antes = $livres[0].Id; $livres = @($livres | Select-Object -Skip 1) } else { $script:Medicoes.Antes = $script:Medicoes.Depois; $script:Medicoes.Depois = '' }
    }
    if (-not $script:Medicoes.Depois -and $livres) { $script:Medicoes.Depois = $livres[-1].Id }
    Export-Medicoes
}

function Get-Medicao([string]$Papel) { $script:Medicoes.Itens | Where-Object { $_.Id -eq $script:Medicoes[$Papel] } | Select-Object -First 1 }
