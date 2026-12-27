# Modo Jogo: lista, fecha e reabre os programas escolhidos.

# Regras por programa, reconhecido pelo nome do executável (o nome da pasta não basta: enganaria). Forcar = pode ser encerrado se não fechar sozinho (vive na bandeja e não guarda trabalho seu).
# Quem não está aqui só recebe um pedido normal de fechar, como se você clicasse no X.
$script:CodigoJogo = {
    $regras = [ordered]@{
        '\\Discord\.exe$'                              = @('Discord', $true, 'Você sai das chamadas e não recebe mensagens. Não marque se usa voz no jogo.')
        '\\steam(webhelper)?\.exe$'                                = @('Steam', $false, 'Só feche se o jogo não for da Steam.')
        '\\Riot Client\\'                          = @('Riot Client', $true, 'Só feche se o jogo não for da Riot.')
        '\\Epic Games\\Launcher\\'                 = @('Epic Games', $true, 'Só feche se o jogo não for da Epic.')
        '\\Battle\.net[^\\]*\.exe$'                          = @('Battle.net', $true, 'Só feche se o jogo não for da Blizzard.')
        '\\WhatsApp[^\\]*\.exe$'                                 = @('WhatsApp', $true, 'Você não recebe notificações até reabrir.')
        '\\Telegram\.exe$'                                 = @('Telegram', $true, 'Você não recebe notificações até reabrir.')
        '\\Spotify\.exe$'                                  = @('Spotify', $true, 'A música para.')
        '\\lghub[^\\]*\.exe$'                                    = @('Logitech G HUB', $true, 'DPI, macros e luzes do mouse ou teclado podem parar de funcionar.')
        '\\[^\\]*NGenuity[^\\]*\.exe$'                                 = @('HyperX NGenuity', $true, 'Ajustes e luzes do headset ou teclado podem parar de funcionar.')
        '\\TranslucentTB\.exe$'                            = @('TranslucentTB', $true, 'A barra de tarefas volta ao normal até reabrir.')
        '\\OneDrive\.exe$'                             = @('OneDrive', $false, 'Os arquivos param de sincronizar até reabrir.')
        '\\(ms-)?teams\.exe$'                                  = @('Microsoft Teams', $false, 'Você sai das reuniões e não recebe avisos.')
        '\\Google\\Chrome\\'                       = @('Google Chrome', $false, 'Ao reabrir, tenta voltar com as abas. Abas anônimas e textos não enviados se perdem.')
        '\\Microsoft\\Edge\\'                      = @('Microsoft Edge', $false, 'Ao reabrir, tenta voltar com as abas. Abas anônimas e textos não enviados se perdem.')
        '\\BraveSoftware\\'                        = @('Brave', $false, 'Ao reabrir, tenta voltar com as abas. Abas anônimas e textos não enviados se perdem.')
        '\\Mozilla Firefox\\'                      = @('Firefox', $false, 'Use Ctrl+Shift+T para voltar com as abas. Textos não enviados se perdem.')
        '\\Claude\.exe$'                                   = @('Claude', $false, 'Interrompe conversas e tarefas em andamento.')
    }
    # Nunca aparecem na lista: jogos, anti-cheat, drivers, segurança, terminais e peças do Windows.
    $proteger = '\\steamapps\\|\\Riot Games\\(?!Riot Client\\)|\\Epic Games\\(?!Launcher\\)|\\XboxGames\\|Riot Vanguard|EasyAntiCheat|BattlEye|FACEIT|' +
                'NVIDIA|\\AMD\\|Realtek|\\Intel\\|Windows Defender|WindowsTerminal|\\(GoogleUpdater|EdgeUpdate|EdgeWebView|Claude-Data|claude-code)\\|' +
                '\\WindowsApps\\(Microsoft\.(Windows|SecHealth|Gaming|Xbox|UI|LockApp|WidgetsPlatform|StartExperiences|LanguageExperience|DesktopAppInstaller|WindowsStore|StorePurchase)|MicrosoftWindows)'

    # Pasta que identifica o programa: Discord, por exemplo, tem vários processos na mesma pasta.
    function Get-RaizApp([string]$Exe) {
        if ($Exe -match '^(.+\\WindowsApps\\)([^\\]+)\\') { return $Matches[1] + $Matches[2] + '\' }
        foreach ($b in $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA, $env:APPDATA) {
            if (-not $b -or -not $Exe.StartsWith("$b\", 'OrdinalIgnoreCase')) { continue }
            $p = $Exe.Substring($b.Length + 1).Split('\')
            if ($p[0] -eq 'Temp') { break }
            $n = if ($p[0] -in 'Microsoft', 'Google', 'Programs', 'Epic Games', 'BraveSoftware', 'Packages') { 2 } else { 1 }
            if ($p.Count -gt $n) { return "$b\" + (($p | Select-Object -First $n) -join '\') + '\' }
            return $Exe
        }
        if ($Exe -match '^(.+\\Riot Client\\)') { return $Matches[1] }
        $pasta = Split-Path $Exe -Parent
        # Em pastas de uso geral, cada programa vale por si.
        if ($pasta -match '\\(Downloads|Desktop|Documents|Documentos|Área de Trabalho)$' -or $pasta.Length -le 3) { return $Exe }
        return "$pasta\"
    }

    # Lista os programas abertos do usuário, já agrupados. Não altera nada.
    function Get-Abertos([int]$MinMB = 30) {
        $todos = @(Get-CimInstance Win32_Process -Property ProcessId, ParentProcessId, ExecutablePath, SessionId, WorkingSetSize, CreationDate, Name)
        $porId = @{}; foreach ($p in $todos) { $porId[[int]$p.ProcessId] = $p }
        $sessao = $porId[$PID].SessionId
        $janelas = @{}; foreach ($g in Get-Process) { if ($g.MainWindowHandle -ne [IntPtr]::Zero) { $janelas[$g.Id] = $true } }
        $jogos = @($todos | Where-Object { $_.ExecutablePath -match '\\steamapps\\common\\|\\Riot Games\\(?!Riot Client\\)|\\Epic Games\\(?!Launcher\\)' -and $_.ExecutablePath -notmatch 'Vanguard|wallpaper_engine' } | ForEach-Object { $_.ExecutablePath })

        $grupos = @{}
        $web = New-Object System.Collections.Generic.List[object]
        foreach ($p in $todos) {
            $exe = [string]$p.ExecutablePath
            if (-not $exe -or $p.SessionId -ne $sessao -or $p.ProcessId -eq $PID -or $exe -like "$env:windir\*") { continue }
            if ($p.Name -eq 'msedgewebview2.exe') { $web.Add($p); continue }
            if ($exe -match $proteger) { continue }
            $raiz = Get-RaizApp $exe
            if (-not $grupos.ContainsKey($raiz)) { $grupos[$raiz] = New-Object System.Collections.Generic.List[object] }
            $grupos[$raiz].Add($p)
        }
        # O navegador embutido (WebView2) conta na memória do programa que o abriu.
        $extra = @{}
        foreach ($p in $web) {
            $a = $p
            for ($i = 0; $i -lt 8 -and $a -and $a.Name -eq 'msedgewebview2.exe'; $i++) {
                $pai = $porId[[int]$a.ParentProcessId]
                $a = if ($pai -and $pai.CreationDate -le $a.CreationDate) { $pai } else { $null }
            }
            if ($a -and $a.ExecutablePath) { $r = Get-RaizApp $a.ExecutablePath; $extra[$r] = [double]$extra[$r] + $p.WorkingSetSize }
        }
        # Como cada programa abre junto com o Windows: é o melhor jeito de reabrir (já volta minimizado).
        $inicio = foreach ($c in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run') {
            $k = Get-Item $c -ErrorAction SilentlyContinue
            if (-not $k) { continue }
            foreach ($v in $k.GetValueNames()) {
                $m = [regex]::Match([Environment]::ExpandEnvironmentVariables([string]$k.GetValue($v)), '^\s*(?:"([^"]+)"|(.+?\.exe))\s*(.*)$', 'IgnoreCase')
                if ($m.Success) { [pscustomobject]@{ Exe = $m.Groups[1].Value + $m.Groups[2].Value; Args = $m.Groups[3].Value.Trim() } }
            }
        }
        $loja = $null

        foreach ($raiz in @($grupos.Keys)) {
            $ps = $grupos[$raiz].ToArray(); $ids = @($ps | ForEach-Object { [int]$_.ProcessId })
            $mb = [int]((($ps | Measure-Object WorkingSetSize -Sum).Sum + [double]$extra[$raiz]) / 1MB)
            if ($mb -lt $MinMB) { continue }
            $principal = $ps | Sort-Object @{ e = { [int]($ids -contains [int]$_.ParentProcessId) } }, @{ e = { [int](-not $janelas.ContainsKey([int]$_.ProcessId)) } }, CreationDate | Select-Object -First 1
            $exe = $principal.ExecutablePath
            $nome = ''; $forcar = $false; $nota = 'Fecha como se você clicasse no X. Se tiver algo não salvo, ele pergunta antes.'
            foreach ($r in $regras.Keys) { if ($exe -match $r) { $nome, $forcar, $nota = $regras[$r]; break } }
            $id = $raiz; $aumid = ''; $args2 = ''
            if ($raiz -match '\\WindowsApps\\([^_\\]+)_[^\\]*_([a-z0-9]+)\\$') {
                $id = "loja:$($Matches[1])"; $familia = "$($Matches[1])_$($Matches[2])"
                if ($null -eq $loja) { $loja = @(Get-StartApps -ErrorAction SilentlyContinue) }
                $aumid = [string]($loja | Where-Object { $_.AppID -like "$familia!*" } | Select-Object -First 1).AppID
            }
            if (-not $nome) {
                $vi = (Get-Item -LiteralPath $exe -ErrorAction SilentlyContinue).VersionInfo
                $nome = @($vi.FileDescription, $vi.ProductName, [IO.Path]::GetFileNameWithoutExtension($exe) | Where-Object { $_ -and $_.Trim() })[0].Trim()
            }
            if ($exe -match '\\(chrome|msedge|brave)\.exe$') { $args2 = '--restore-last-session' }
            elseif (-not $aumid) {
                $i = $inicio | Where-Object { $_.Exe.StartsWith($raiz, 'OrdinalIgnoreCase') } | Select-Object -First 1
                if ($i) { $exeAbrir = $i.Exe; $args2 = $i.Args } else { $exeAbrir = $exe }
            }
            if ($exe -match '\\(chrome|msedge|brave)\.exe$' -or $aumid) { $exeAbrir = $exe }
            # Loja do jogo aberto agora: fechar derrubaria o jogo.
            $trava = switch ($nome) { 'Steam' { '\\steamapps\\' } 'Riot Client' { '\\Riot Games\\' } 'Epic Games' { '\\Epic Games\\' } default { '' } }
            $preso = [bool]($trava -and @($jogos -match $trava).Count)
            if ($nome -eq 'Steam' -and (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).RunningAppID) { $preso = $true }   # a própria Steam diz que há jogo aberto
            if ($preso) { $nota = 'Tem um jogo desta loja aberto agora, então fica de fora.' }
            [pscustomobject]@{ Id = $id; Nome = $nome; MB = $mb; Forcar = [bool]$forcar; Nota = $nota; Preso = $preso; Principal = $exe; Exe = $exeAbrir; Args = $args2; Aumid = $aumid
                               Processos = @($ps | ForEach-Object { [pscustomobject]@{ Id = [int]$_.ProcessId; Exe = [string]$_.ExecutablePath } }) }
        }
    }

    # O número de um processo pode ser reaproveitado: só vale se ainda for o mesmo programa.
    function Get-Vivos($Grupo) {
        foreach ($x in $Grupo.Processos) {
            $p = Get-Process -Id $x.Id -ErrorAction SilentlyContinue
            if ($p -and -not $p.HasExited -and $p.Path -eq $x.Exe) { $p }
        }
    }

    function Get-RamLivreMB { [int]((Get-CimInstance Win32_OperatingSystem -Property FreePhysicalMemory).FreePhysicalMemory / 1KB) }

    # Manda o mesmo sinal do botão X. O CloseMainWindow do .NET manda outro, e com ele alguns programas fecham sem perguntar se quer salvar.
    function Send-CliqueNoX([IntPtr]$Janela) {
        if (-not ('CentralDoPC.Janela' -as [type])) {
            Add-Type -Namespace CentralDoPC -Name Janela -MemberDefinition '[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l); [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);'
        }
        # Janela travada por uma pergunta aberta: não insiste.
        if ([CentralDoPC.Janela]::IsWindowEnabled($Janela)) { [void][CentralDoPC.Janela]::PostMessage($Janela, 0x112, [IntPtr]0xF060, [IntPtr]::Zero) }
    }

    # Fecha os escolhidos: primeiro pede; só depois encerra os que têm Forcar.
    function Close-Programas([string[]]$Ids, [int]$Espera = 7) {
        $antes = Get-RamLivreMB
        $alvos = @(Get-Abertos 0 | Where-Object { $Ids -contains $_.Id -and -not $_.Preso })
        foreach ($g in $alvos) {
            if ($g.Nome -eq 'Steam') { Start-Process -FilePath $g.Principal -ArgumentList '-shutdown' }
            elseif ($g.Nome -eq 'OneDrive') { Start-Process -FilePath $g.Principal -ArgumentList '/shutdown' }
        }
        $pedidos = @{}
        $fim = (Get-Date).AddSeconds($Espera)
        do {
            $restam = $false
            foreach ($g in $alvos) {
                foreach ($p in @(Get-Vivos $g)) {
                    $restam = $true
                    if ($g.Nome -in 'Steam', 'OneDrive') { continue }
                    $h = $p.MainWindowHandle
                    # Um pedido por janela: repetir fecharia a pergunta de "salvar alterações?".
                    if ($h -ne [IntPtr]::Zero -and -not $pedidos["$h"]) { $pedidos["$h"] = $true; Send-CliqueNoX $h }
                }
            }
            if ($restam) { Start-Sleep -Milliseconds 400 }
        } while ($restam -and (Get-Date) -lt $fim)

        foreach ($g in $alvos) { if ($g.Forcar) { foreach ($p in @(Get-Vivos $g)) { try { $p.Kill(); [void]$p.WaitForExit(3000) } catch { } } } }
        Start-Sleep -Milliseconds 800
        foreach ($g in $alvos) {
            $vivos = @(Get-Vivos $g)
            [pscustomobject]@{ Id = $g.Id; Nome = $g.Nome; Fechou = ($vivos.Count -eq 0); Exe = $g.Exe; Args = $g.Args; Aumid = $g.Aumid }
        }
        [pscustomobject]@{ LiberadoMB = [math]::Max(0, (Get-RamLivreMB) - $antes) }
    }

    function Open-Programas([object[]]$Itens) {
        $abertos = @(Get-Abertos 0 | ForEach-Object { $_.Id })
        foreach ($i in $Itens) {
            $erro = ''
            try {
                if ($abertos -notcontains $i.Id) {
                    if ($i.Aumid) {
                        if ($i.Aumid -notmatch '^[\w.\-]+![\w.\-]+$') { throw 'Endereço do aplicativo inválido.' }
                        Start-Process explorer.exe "shell:AppsFolder\$($i.Aumid)"
                    }
                    else {
                        if (-not (Test-Path -LiteralPath $i.Exe -PathType Leaf)) { throw 'O programa não está mais nesse lugar. Abra pelo menu Iniciar.' }
                        $x = @{ FilePath = $i.Exe; WorkingDirectory = (Split-Path $i.Exe -Parent) }
                        if ($i.Args) { $x.ArgumentList = $i.Args }
                        Start-Process @x
                    }
                    Start-Sleep -Milliseconds 700
                }
            }
            catch { $erro = $_.Exception.Message }
            [pscustomobject]@{ Id = $i.Id; Nome = $i.Nome; Sucesso = (-not $erro); Erro = $erro }
        }
    }
}

$script:BlocoListarJogo  = { param($Codigo) . ([scriptblock]::Create($Codigo)); Get-Abertos }
$script:BlocoFecharJogo  = { param($Codigo, $Ids) . ([scriptblock]::Create($Codigo)); Close-Programas $Ids }
$script:BlocoReabrirJogo = { param($Codigo, $Itens) . ([scriptblock]::Create($Codigo)); Open-Programas $Itens }

# As escolhas e a lista do que foi fechado ficam em arquivo: dá para reabrir mesmo se o app for fechado no meio.
function Import-ModoJogo {
    $script:Jogo = @{ Escolhas = @(); Fechados = @(); Desde = $null; LiberadoMB = 0 }
    if (-not (Test-Path -LiteralPath $script:ArquivoJogo)) { return }
    try {
        $d = [System.IO.File]::ReadAllText($script:ArquivoJogo, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
        $script:Jogo.Escolhas = @($d.Escolhas | Where-Object { $_ })
        $script:Jogo.Fechados = @($d.Fechados | Where-Object { $_ -and $_.Id })
        $script:Jogo.Desde = $d.Desde; $script:Jogo.LiberadoMB = [int]$d.LiberadoMB
    }
    catch { Write-Log "Não consegui ler as escolhas do Modo Jogo; começando do zero. ($($_.Exception.Message))" 'AVISO' }
}

function Export-ModoJogo {
    $novo = "$($script:ArquivoJogo).novo"
    [System.IO.File]::WriteAllText($novo, ($script:Jogo | ConvertTo-Json -Depth 5), (New-Object System.Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $novo -Destination $script:ArquivoJogo -Force
}
