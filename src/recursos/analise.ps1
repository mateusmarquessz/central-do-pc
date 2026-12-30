# Análise do PC (só leitura) e o parecer em linguagem simples.

$script:BlocoAnalise = {
    param($AppsRemoviveis)
    $ErrorActionPreference = 'SilentlyContinue'
    function Get-Cim([string]$Classe, [string]$Espaco = 'root/cimv2') { try { @(Get-CimInstance -Namespace $Espaco -ClassName $Classe -ErrorAction Stop) } catch { @() } }

    # ---- Componentes ----
    $cs  = Get-Cim 'Win32_ComputerSystem' | Select-Object -First 1
    $os  = Get-Cim 'Win32_OperatingSystem' | Select-Object -First 1
    $cpu = Get-Cim 'Win32_Processor' | Select-Object -First 1
    $bb  = Get-Cim 'Win32_BaseBoard' | Select-Object -First 1
    $bio = Get-Cim 'Win32_BIOS' | Select-Object -First 1
    $gab = Get-Cim 'Win32_SystemEnclosure' | Select-Object -First 1
    $banco = @(Get-Cim 'Win32_PhysicalMemoryArray' | Where-Object { $_.Use -eq 3 })
    $cv  = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $mem = @(Get-Cim 'Win32_PhysicalMemory')
    $ramFisica = ($mem | Measure-Object Capacity -Sum).Sum
    if (-not $ramFisica) { $ramFisica = $cs.TotalPhysicalMemory }

    $tiposNotebook = 8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32
    $notebook = ($cs.PCSystemType -eq 2) -or (@($gab.ChassisTypes | Where-Object { $tiposNotebook -contains $_ }).Count -gt 0)
    $bateria = 0
    if ($notebook) { $cheia = Get-Cim 'BatteryFullChargedCapacity' 'root/wmi' | Select-Object -First 1; $nova = Get-Cim 'BatteryStaticData' 'root/wmi' | Select-Object -First 1; if ($nova.DesignedCapacity -gt 0) { $bateria = [int][math]::Min(100, 100 * $cheia.FullChargedCapacity / $nova.DesignedCapacity) } }

    $gpus = foreach ($g in (Get-Cim 'Win32_VideoController' | Where-Object { $_.PNPDeviceID -like 'PCI\*' })) {
        $vram = 0
        Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}' | ForEach-Object {
            if ($_.GetValue('DriverDesc') -eq $g.Name) { $q = $_.GetValue('HardwareInformation.qwMemorySize'); if ($q) { $vram = [math]::Round([double]$q / 1GB) } }
        }
        [pscustomobject]@{ Nome = $g.Name; VramGB = $vram; Versao = $g.DriverVersion; DataDriver = $g.DriverDate }
    }

    # Monitor principal: taxa atual e a maior que ele aceita na mesma resolução.
    $tela = $null
    try {
        Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class CentralTela {
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] public struct DEVMODE {
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string DeviceName; public ushort SpecVersion, DriverVersion, Size, DriverExtra; public uint Fields;
    public int PosX, PosY; public uint Orientation, FixedOutput; public short Color, Duplex, YRes, TTOption, Collate;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string FormName; public ushort LogPixels; public uint BitsPerPel, Width, Height, Flags, Frequency;
    public uint ICMMethod, ICMIntent, MediaType, DitherType, R1, R2, PanW, PanH; }
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool EnumDisplaySettings(string d, int n, ref DEVMODE m);
  public static uint[] Ler() {
    var m = new DEVMODE(); m.Size = (ushort)Marshal.SizeOf(typeof(DEVMODE));
    if (!EnumDisplaySettings(null, -1, ref m)) return null;
    uint w = m.Width, h = m.Height, f = m.Frequency, max = f;
    for (int i = 0; EnumDisplaySettings(null, i, ref m); i++) if (m.Width == w && m.Height == h && m.Frequency > max) max = m.Frequency;
    return new uint[] { w, h, f, max }; } }
'@ -ErrorAction Stop
        $t = [CentralTela]::Ler()
        if ($t) { $tela = [pscustomobject]@{ Largura = $t[0]; Altura = $t[1]; Hz = $t[2]; HzMax = $t[3] } }
    } catch { }

    $disco = $null
    try {
        $letra = $env:SystemDrive.Substring(0, 1)
        $vol = Get-Volume -DriveLetter $letra -ErrorAction Stop
        $num = (Get-Partition -DriveLetter $letra -ErrorAction Stop).DiskNumber
        $pd = Get-PhysicalDisk -ErrorAction Stop | Where-Object { $_.DeviceId -eq [string]$num } | Select-Object -First 1
        $disco = [pscustomobject]@{ Nome = [string]$pd.FriendlyName; Midia = [string]$pd.MediaType; Barramento = [string]$pd.BusType; Saude = [string]$pd.HealthStatus
                                    TotalGB = [math]::Round($vol.Size / 1GB); LivreGB = [math]::Round($vol.SizeRemaining / 1GB) }
    } catch { }

    $dg = Get-Cim 'Win32_DeviceGuard' 'root/Microsoft/Windows/DeviceGuard' | Select-Object -First 1
    $hags = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers').HwSchMode
    $plano = [regex]::Match(((& powercfg.exe /getactivescheme) -join ' '), '\(([^)]+)\)\s*\*?\s*$').Groups[1].Value

    # ---- O que está usando memória agora ----
    $procs = foreach ($p in Get-Process) { [pscustomobject]@{ Nome = $p.ProcessName; Caminho = [string]$p.Path; MB = $p.WorkingSet64 / 1MB } }
    $top = $procs | Where-Object { $_.Nome -notin 'Memory Compression', 'Idle' } | Group-Object Nome |
        ForEach-Object { [pscustomobject]@{ Nome = $_.Name; Qtd = $_.Count; MB = [int]($_.Group | Measure-Object MB -Sum).Sum } } |
        Sort-Object MB -Descending | Select-Object -First 15

    # ---- Programas que abrem junto com o Windows ----
    $aprovado = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'
    $notas = [ordered]@{
        'SecurityHealth'      = '!Segurança do Windows: não desative.'
        'Vanguard|vgtray'     = '!Anti-cheat do Valorant/LoL: sem ele esses jogos não abrem.'
        'OneDrive'            = 'Os arquivos param de sincronizar até você abrir o OneDrive.'
        'Discord'             = 'Você só recebe mensagens e chamadas depois de abrir.'
        'WhatsApp'            = 'Você só recebe notificações depois de abrir.'
        'Teams'               = 'Você só recebe avisos depois de abrir.'
        'Steam'               = 'Abre normalmente quando você for jogar.'
        'RiotClient|FACEIT|Epic|Battle|Xbox' = 'Abre normalmente quando você for jogar.'
        'LGHUB|NGenuity|iCUE|Synapse|Armoury' = 'Luzes, DPI e macros do periférico podem não carregar até abrir.'
        'Rtk'                 = 'O som continua funcionando; some a detecção de fone do painel Realtek.'
        'Translucent'         = 'A barra volta a ficar normal até você abrir o app.'
        'Updater|Update'      = 'Atualizador: o programa ainda se atualiza quando é aberto.'
        'Edge'                = 'O Edge continua funcionando; só não abre sozinho.'
    }
    function Get-Nota([string]$n) { foreach ($k in $notas.Keys) { if ($n -match $k) { return $notas[$k] } }; return 'Continua instalado; só deixa de abrir sozinho.' }
    function Get-MemoriaApp([string]$exe) {
        if (-not $exe) { return 0 }
        $alvo = $exe
        if ($exe -notlike "$env:windir\*") {
            $alvo = (Split-Path $exe -Parent) + '\'
            foreach ($b in $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA) {
                if ($exe.StartsWith("$b\", 'OrdinalIgnoreCase')) {
                    $partes = $exe.Substring($b.Length + 1).Split('\')
                    $n = if ($partes[0] -in 'Microsoft', 'Google', 'Programs') { 2 } else { 1 }
                    if ($partes.Count -gt $n) { $alvo = "$b\" + (($partes | Select-Object -First $n) -join '\') + '\' }
                    break
                }
            }
        }
        # Os jogos ficam dentro da pasta da Steam; não contam como "Steam".
        return [int]($procs | Where-Object { $_.Caminho.StartsWith($alvo, 'OrdinalIgnoreCase') -and $_.Caminho -notlike '*\steamapps\*' } | Measure-Object MB -Sum).Sum
    }
    $inicio = New-Object System.Collections.Generic.List[object]
    function Add-Inicio([string]$Nome, [string]$Origem, [string]$Chave, [bool]$Ativo, [int]$MB) {
        $nota = Get-Nota $Nome
        $inicio.Add([pscustomobject]@{ Nome = $Nome; Origem = $Origem; Chave = $Chave; Ativo = $Ativo; MB = $MB; Protegido = $nota.StartsWith('!'); Nota = $nota.TrimStart('!') })
    }
    function Test-Aprovado([string]$Raiz, [string]$Sub, [string]$Nome) {
        $k = Get-Item "${Raiz}:\$aprovado\$Sub" -ErrorAction SilentlyContinue
        if (-not $k) { return $true }
        $v = $k.GetValue($Nome)
        return (-not $v -or ($v[0] -band 1) -eq 0)
    }
    foreach ($r in @('HKCU', 'Software\Microsoft\Windows\CurrentVersion\Run', 'Run', 'Seu usuário'),
                   @('HKLM', 'Software\Microsoft\Windows\CurrentVersion\Run', 'Run', 'Todos os usuários'),
                   @('HKLM', 'Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run', 'Run32', 'Todos os usuários')) {
        $k = Get-Item "$($r[0]):\$($r[1])" -ErrorAction SilentlyContinue
        if (-not $k) { continue }
        foreach ($v in $k.GetValueNames()) {
            if (-not $v) { continue }
            $cmd = [Environment]::ExpandEnvironmentVariables([string]$k.GetValue($v))
            $m = [regex]::Match($cmd, '^\s*"([^"]+)"|^\s*(.+?\.exe)', 'IgnoreCase')
            $exe = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value }
            $nome = $v -replace '^MicrosoftEdgeAutoLaunch_.*', 'Microsoft Edge' -replace '^GoogleUpdaterTask.*', 'Google Updater' -replace '^RtkAudUService$', 'Realtek Audio (RtkAudUService)'
            Add-Inicio $nome $r[3] "reg|$($r[0]):\$aprovado\$($r[2])|$v" (Test-Aprovado $r[0] $r[2] $v) (Get-MemoriaApp $exe)
        }
    }
    $wsh = New-Object -ComObject WScript.Shell
    foreach ($f in @('HKCU', [Environment]::GetFolderPath('Startup'), 'Seu usuário'), @('HKLM', [Environment]::GetFolderPath('CommonStartup'), 'Todos os usuários')) {
        foreach ($a in @(Get-ChildItem -LiteralPath $f[1] -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'desktop.ini' })) {
            $exe = if ($a.Extension -eq '.lnk') { $wsh.CreateShortcut($a.FullName).TargetPath } else { $a.FullName }
            Add-Inicio $a.BaseName $f[2] "reg|$($f[0]):\$aprovado\StartupFolder|$($a.Name)" (Test-Aprovado $f[0] 'StartupFolder' $a.Name) (Get-MemoriaApp $exe)
        }
    }

    # ---- Aplicativos da Loja ----
    $pacotes = @()
    try { $pacotes = @(Get-AppxPackage -ErrorAction Stop) } catch { }
    $porFamilia = @{}
    foreach ($p in $pacotes) { $porFamilia[$p.PackageFamilyName] = $p }
    $raizUwp = 'Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData'
    foreach ($fam in @(Get-ChildItem "HKCU:\$raizUwp" -ErrorAction SilentlyContinue)) {
        $pac = $porFamilia[$fam.PSChildName]
        if (-not $pac) { continue }
        foreach ($t in @(Get-ChildItem -LiteralPath $fam.PSPath -ErrorAction SilentlyContinue)) {
            $estado = $t.GetValue('State')
            if ($null -eq $estado) { continue }
            $nome = ($pac.Name -split '\.')[-1] -replace 'WhatsAppDesktop', 'WhatsApp' -replace 'HyperXNGenuity', 'HyperX NGenuity' -replace '^MSTeams$', 'Microsoft Teams' -replace '^GamingApp$', 'Xbox' -replace 'MicrosoftOfficeHub', 'Microsoft 365 Copilot' -replace 'WindowsTerminal', 'Terminal do Windows'
            $mb = [int]($procs | Where-Object { $_.Caminho -like "*\WindowsApps\$($pac.Name)_*" } | Measure-Object MB -Sum).Sum
            Add-Inicio $nome 'App da Loja' "reg|HKCU:\$raizUwp\$($fam.PSChildName)\$($t.PSChildName)|State" ($estado -in 2, 4) $mb
        }
    }
    $apps = foreach ($n in $AppsRemoviveis.Keys) {
        $p = $pacotes | Where-Object { $_.Name -eq $n } | Select-Object -First 1
        if ($p) { $x = $AppsRemoviveis[$n] -split '\|', 2; [pscustomobject]@{ Nome = $x[0]; Descricao = $x[1]; Pacote = $n; Completo = $p.PackageFullName; Familia = $p.PackageFamilyName } }
    }

    [pscustomobject]@{
        Notebook = [bool]$notebook; RamGB = [int][math]::Round($ramFisica / 1GB); RamTotalMB = [int]($os.TotalVisibleMemorySize / 1KB); RamLivreMB = [int]($os.FreePhysicalMemory / 1KB)
        Pentes = @($mem | ForEach-Object { [pscustomobject]@{ GB = [math]::Round($_.Capacity / 1GB); Nominal = [int]$_.Speed; Atual = [int]$_.ConfiguredClockSpeed; Fabricante = ([string]$_.Manufacturer).Trim() } })
        Cpu = ([string]$cpu.Name).Trim(); Nucleos = $cpu.NumberOfCores; Threads = $cpu.NumberOfLogicalProcessors
        BateriaPct = $bateria
        MemTipo = [string]@{ 21 = 'DDR2'; 24 = 'DDR3'; 26 = 'DDR4'; 29 = 'LPDDR3'; 30 = 'LPDDR4'; 34 = 'DDR5'; 35 = 'LPDDR5' }[[int]@($mem.SMBIOSMemoryType)[0]]; MemTrocavel = @($mem | Where-Object { $_.FormFactor -in 8, 12 -and $_.SMBIOSMemoryType -notin 29, 30, 35 }).Count -gt 0
        MemEncaixes = [int]($banco | Measure-Object MemoryDevices -Sum).Sum; MemMaxGB = [int](($banco | ForEach-Object { if ($_.MaxCapacityEx) { $_.MaxCapacityEx } else { $_.MaxCapacity } } | Measure-Object -Sum).Sum / 1MB)
        Gpus = @($gpus); Tela = $tela; Disco = $disco
        Placa = "$(([string]$bb.Manufacturer).Trim()) $(([string]$bb.Product).Trim())"; Bios = [string]$bio.SMBIOSBIOSVersion; DataBios = $bio.ReleaseDate
        Windows = "$($os.Caption) $(if ($cv.DisplayVersion) { $cv.DisplayVersion } else { $cv.ReleaseId }) (build $($os.BuildNumber).$($cv.UBR))"; HorasLigado = ((Get-Date) - $os.LastBootUpTime).TotalHours
        IntegridadeMemoria = (@($dg.SecurityServicesRunning) -contains 2); Hags = $hags; Plano = $plano
        Processos = @($procs).Count; Top = @($top)
        Inicio = @($inicio | Sort-Object @{ e = { -not $_.Ativo } }, @{ e = { $_.MB }; Descending = $true }, Nome); Apps = @($apps)
    }
}

# Transforma os números da análise em um parecer que dá para entender.
function Get-Parecer($a) {
    $l = New-Object System.Collections.Generic.List[object]
    $add = { param($c, $tem, $nivel, $txt, $url) $l.Add([pscustomobject]@{ Componente = $c; Tem = $tem; Nivel = $nivel; Texto = $txt; Url = $url }) }
    $rotulo = if ($a.Notebook) { 'notebook' } else { 'desktop' }

    if ($a.Threads -ge 12) { & $add 'Processador' "$($a.Cpu) ($($a.Nucleos) núcleos / $($a.Threads) threads)" 'EmDia' 'Sobra processador para jogos e várias tarefas ao mesmo tempo.' }
    elseif ($a.Threads -ge 6) { & $add 'Processador' "$($a.Cpu) ($($a.Nucleos) núcleos / $($a.Threads) threads)" 'EmDia' 'Dá conta do uso diário e da maioria dos jogos.' }
    else { & $add 'Processador' "$($a.Cpu) ($($a.Nucleos) núcleos / $($a.Threads) threads)" 'Atencao' 'Poucos núcleos: reduzir o que roda em segundo plano ajuda bastante aqui.' }

    $uso = if ($a.RamTotalMB) { [int](100 * ($a.RamTotalMB - $a.RamLivreMB) / $a.RamTotalMB) } else { 0 }
    $livre = ($a.RamLivreMB / 1024).ToString('N1')
    $tem = "$($a.RamGB) GB, $uso% em uso agora ($livre GB livres)"
    if ($uso -ge 80) { & $add 'Memória RAM' $tem 'Desatualizado' 'Está quase cheia. É o que mais causa travadinhas: feche programas e reduza o que abre com o Windows (aba Inicialização).' 'aba:AbaInicio' }
    elseif ($uso -ge 65) { & $add 'Memória RAM' $tem 'Atencao' 'Ainda cabe, mas a folga é pequena para abrir um jogo pesado. Reduzir o que abre com o Windows ajuda (aba Inicialização).' 'aba:AbaInicio' }
    elseif ($a.RamGB -lt 16) { & $add 'Memória RAM' $tem 'Atencao' 'Pouca para os padrões atuais. Menos programas em segundo plano ajuda; aumentar a memória ajuda mais.' }
    else { & $add 'Memória RAM' $tem 'EmDia' 'Quantidade boa e com folga neste momento.' }

    $p = @($a.Pentes)
    if ($p.Count) {
        $tem = "$($p.Count) pente(s) de $(($p.GB | Select-Object -Unique) -join '/') GB a $($p[0].Atual) MT/s"
        if ($p[0].Nominal -gt $p[0].Atual -and $p[0].Atual -gt 0) { & $add 'Velocidade da RAM' $tem 'Atencao' "Os pentes aceitam $($p[0].Nominal) MT/s. Dá para ligar o perfil XMP/DOCP/EXPO na BIOS." }
        elseif ($p.Count -eq 1 -and -not $a.Notebook) { & $add 'Velocidade da RAM' $tem 'Atencao' 'Um pente só trabalha em canal único. Dois pentes iguais costumam render mais FPS.' }
        else { & $add 'Velocidade da RAM' $tem 'NaoVerificado' 'Se a caixa da memória anuncia velocidade maior que esta, ligue o perfil XMP/DOCP/EXPO na BIOS.' }
    }

    foreach ($g in $a.Gpus) {
        $vram = if ($g.VramGB) { " ($($g.VramGB) GB)" } else { '' }
        $dias = if ($g.DataDriver) { ((Get-Date) - $g.DataDriver).TotalDays } else { 0 }
        if ($dias -gt 180) { & $add 'Placa de vídeo' "$($g.Nome)$vram" 'Atencao' "Driver de $(Format-Data $g.DataDriver), com mais de 6 meses. Confira na aba Drivers." }
        else { & $add 'Placa de vídeo' "$($g.Nome)$vram" 'EmDia' "Driver recente, de $(Format-Data $g.DataDriver)." }
    }
    if ($a.Tela) {
        $tem = "$($a.Tela.Largura)x$($a.Tela.Altura) a $($a.Tela.Hz) Hz"
        if ($a.Tela.HzMax -gt $a.Tela.Hz + 1) { & $add 'Monitor principal' $tem 'Atencao' "Aceita $($a.Tela.HzMax) Hz nesta resolução. Aumentar deixa tudo mais fluido, de graça." 'ms-settings:display-advanced' }
        else { & $add 'Monitor principal' $tem 'EmDia' 'Já está na maior taxa disponível nesta resolução.' 'ms-settings:display-advanced' }
    }
    if ($a.Disco) {
        $d = $a.Disco; $pct = if ($d.TotalGB) { [int](100 * $d.LivreGB / $d.TotalGB) } else { 100 }
        $tem = "$($d.Nome) ($($d.Midia) $($d.Barramento)), $($d.LivreGB) GB livres de $($d.TotalGB) GB"
        if ($d.Saude -and $d.Saude -notin 'Healthy', '0') { & $add 'Disco do Windows' $tem 'Desatualizado' "O Windows relata problema de saúde ($($d.Saude)). Faça backup dos seus arquivos já." }
        elseif ($pct -lt 10) { & $add 'Disco do Windows' $tem 'Desatualizado' 'Quase cheio: isso deixa o Windows lento. Libere espaço.' 'ms-settings:storagesense' }
        elseif ($d.Midia -eq 'HDD') { & $add 'Disco do Windows' $tem 'Atencao' 'O Windows está em um HD comum. Trocar por SSD é a melhoria que mais se sente.' }
        else { & $add 'Disco do Windows' $tem 'EmDia' 'Rápido, saudável e com espaço de sobra.' 'ms-settings:storagesense' }
    }
    & $add 'Placa-mãe' "$($a.Placa) ($rotulo)" 'NaoVerificado' "BIOS $($a.Bios), de $(Format-Data $a.DataBios)."

    $dias = [math]::Round($a.HorasLigado / 24, 1)
    if ($script:Win10 -and $a.Windows -notmatch 'LTSC|LTSB') { & $add 'Windows' $a.Windows 'Atencao' 'O suporte normal do Windows 10 acabou em outubro de 2025. Para receber correções de segurança até outubro de 2027, inscreva o PC no programa ESU, no Windows Update. Se o PC aceitar, passe para o Windows 11.' 'ms-settings:windowsupdate' }
    elseif ($dias -ge 5) { & $add 'Windows' "$($a.Windows), ligado há $dias dias" 'Atencao' "Reinicie o PC (use Reiniciar, não Desligar) para limpar a memória." }
    else { & $add 'Windows' $a.Windows 'EmDia' 'Foi reiniciado há pouco tempo.' }
    & $add 'Plano de energia' $a.Plano 'NaoVerificado' $(if ($a.Notebook) { 'Em notebook, Equilibrado é o mais indicado.' } else { 'Equilibrado já rende bem. "Alto desempenho" é opcional, na aba Otimizações.' }) 'ms-settings:powersleep'

    $hags = switch ($a.Hags) { 2 { 'Ligado' } 1 { 'Desligado' } default { 'Padrão do driver' } }
    & $add 'Agendamento de GPU' $hags 'NaoVerificado' 'Precisa estar ligado para a geração de quadros (DLSS 3, em placas RTX 40 e 50). Confira em Gráficos avançados.' 'ms-settings:display-advancedgraphics'
    & $add 'Integridade de memória' $(if ($a.IntegridadeMemoria) { 'Ligada' } else { 'Desligada' }) 'NaoVerificado' 'Proteção do Windows. Desligar pode render alguns FPS, mas deixa o PC mais exposto e alguns anti-cheats a exigem. O app não mexe nela.' 'windowsdefender://coreisolation'

    $ativos = @($a.Inicio | Where-Object { $_.Ativo }).Count
    $mb = (@($a.Inicio | Where-Object { $_.Ativo -and -not $_.Protegido }) | Measure-Object MB -Sum).Sum
    & $add 'Abrem com o Windows' "$ativos programas" $(if ($ativos -gt 6) { 'Atencao' } else { 'EmDia' }) "Os que você pode desligar usam cerca de $(($mb / 1024).ToString('N1')) GB agora. Veja a aba Inicialização." 'aba:AbaInicio'

    $d = Get-LinhaDrivers
    if ($d) { & $add 'Drivers' $d[0] $d[1] $d[2] 'aba:AbaDrivers' }

    $peso = @{ Desatualizado = 0; Atencao = 1; NaoVerificado = 2; EmDia = 2 }
    $i = 0
    return @($l | ForEach-Object { $_ | Add-Member Ordem ($i++) -PassThru } | Sort-Object @{ e = { $peso[$_.Nivel] } }, Ordem)
}

function Start-Analise {
    if ($script:Ocupado) { return }
    Write-Log 'Analisando o PC...'
    Start-Fundo $script:BlocoAnalise 'Complete-Analise' 'Analisando os componentes e os drivers do PC...' @($script:AppsRemoviveis)
    Start-Fundo $script:BlocoListarJogo 'Complete-ListaJogo' 'Analisando os componentes e os drivers do PC...' @($script:CodigoJogo.ToString())
    Start-ListaLimpeza
    Start-Fundo $script:BlocoEscaneamento 'Complete-Escaneamento' 'Analisando os componentes e os drivers do PC...' @()
}

function Complete-Analise($Saida, $Erro) {
    if ($Erro -or -not $Saida) {
        foreach ($c in $script:UI.Cartoes.Values) { if ($c.Valor -eq '...') { $c.Valor = [string][char]0x2013; $c.Invalidate() } }
        Show-Erro "Falha ao analisar o PC: $Erro"; return
    }
    $script:Analise = $Saida[-1]
    Update-Tudo
    Write-Log @(foreach ($p in $script:Parecer) { "  [{0}] {1}: {2} | {3}" -f $script:NomeNivel[$p.Nivel], $p.Componente, $p.Tem, $p.Texto })
    Write-Log 'Análise dos componentes concluída.' 'OK'
}
