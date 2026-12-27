# Lista os drivers instalados e compara com o Windows Update.

function ConvertTo-Versao([string]$Texto) {
    if (-not $Texto) { return $null }
    $m = [regex]::Match($Texto, '\d+(?:\.\d+){1,3}')
    if ($m.Success) { try { return [version]$m.Value } catch { } }
    return $null
}

function ConvertTo-Hex($Numero) {
    try { return '0x' + ([int32]$Numero).ToString('X8') } catch { return [string]$Numero }
}

function Get-TextoResultadoWU([int]$Codigo) {
    switch ($Codigo) {
        0 { 'Não iniciado' }
        1 { 'Em andamento' }
        2 { 'Instalado com sucesso' }
        3 { 'Instalado com avisos' }
        4 { 'Falhou' }
        5 { 'Cancelado' }
        default { "Código $Codigo" }
    }
}

$script:BlocoEscaneamento = {
    $ErrorActionPreference = 'SilentlyContinue'
    function Get-ClasseWmi([string]$Classe) { try { @(Get-CimInstance -ClassName $Classe -ErrorAction Stop) } catch { @() } }
    function ConvertTo-TextoLimpo($v) { if ($null -eq $v) { '' } else { ([string]$v).Trim() } }

    $cs   = Get-ClasseWmi 'Win32_ComputerSystem'        | Select-Object -First 1
    $csp  = Get-ClasseWmi 'Win32_ComputerSystemProduct' | Select-Object -First 1
    $bios = Get-ClasseWmi 'Win32_BIOS'                  | Select-Object -First 1
    $bb   = Get-ClasseWmi 'Win32_BaseBoard'             | Select-Object -First 1
    $os   = Get-ClasseWmi 'Win32_OperatingSystem'       | Select-Object -First 1
    $cpu  = Get-ClasseWmi 'Win32_Processor'             | Select-Object -First 1
    $gab  = Get-ClasseWmi 'Win32_SystemEnclosure'       | Select-Object -First 1
    $cv   = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue

    $tiposNotebook = 8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32
    $ehNotebook = ($cs.PCSystemType -eq 2) -or (@($gab.ChassisTypes | Where-Object { $tiposNotebook -contains $_ }).Count -gt 0)

    $sistema = [pscustomobject]@{
        NomeComputador  = $env:COMPUTERNAME
        FabricantePC    = ConvertTo-TextoLimpo $cs.Manufacturer
        ModeloPC        = ConvertTo-TextoLimpo $cs.Model
        FamiliaPC       = ConvertTo-TextoLimpo $csp.Version
        Notebook        = [bool]$ehNotebook
        FabricantePlaca = ConvertTo-TextoLimpo $bb.Manufacturer
        ModeloPlaca     = ConvertTo-TextoLimpo $bb.Product
        VersaoBIOS      = ConvertTo-TextoLimpo $bios.SMBIOSBIOSVersion
        DataBIOS        = $bios.ReleaseDate
        Processador     = ConvertTo-TextoLimpo $cpu.Name
        Windows         = ('{0} {1} (build {2}.{3})' -f (ConvertTo-TextoLimpo $os.Caption), (ConvertTo-TextoLimpo $(if ($cv.DisplayVersion) { $cv.DisplayVersion } else { $cv.ReleaseId })), $os.BuildNumber, $cv.UBR)
    }

    # ---- Drivers instalados ----
    $drivers = New-Object System.Collections.Generic.List[object]
    $porId = @{}
    foreach ($d in (Get-ClasseWmi 'Win32_PnPSignedDriver')) {
        if (-not $d.DeviceID -or -not $d.DeviceName -or $porId.ContainsKey($d.DeviceID)) { continue }
        $o = [pscustomobject]@{
            Dispositivo = ConvertTo-TextoLimpo $d.DeviceName
            Classe      = ConvertTo-TextoLimpo $d.DeviceClass
            Fabricante  = ConvertTo-TextoLimpo $d.Manufacturer
            Provedor    = ConvertTo-TextoLimpo $d.DriverProviderName
            Versao      = ConvertTo-TextoLimpo $d.DriverVersion
            Data        = $d.DriverDate
            Inf         = ConvertTo-TextoLimpo $d.InfName
            DeviceID    = [string]$d.DeviceID
            SemDriver   = $false
        }
        $drivers.Add($o); $porId[$o.DeviceID] = $o
    }

    # ---- Dispositivos sem driver (erro 28) + mapa de IDs de hardware ----
    $entidades = Get-ClasseWmi 'Win32_PnPEntity'
    foreach ($e in $entidades) {
        if ($e.ConfigManagerErrorCode -eq 28 -and $e.DeviceID -and -not $porId.ContainsKey($e.DeviceID)) {
            $nome = if ($e.Name) { ConvertTo-TextoLimpo $e.Name } else { [string]$e.DeviceID }
            $o = [pscustomobject]@{
                Dispositivo = $nome; Classe = ConvertTo-TextoLimpo $e.PNPClass; Fabricante = ConvertTo-TextoLimpo $e.Manufacturer
                Provedor = '(nenhum driver instalado)'; Versao = ''; Data = $null; Inf = ''; DeviceID = [string]$e.DeviceID; SemDriver = $true
            }
            $drivers.Add($o); $porId[$o.DeviceID] = $o
        }
    }
    $mapa = @{}
    foreach ($campo in 'HardwareID', 'CompatibleID') {
        foreach ($e in $entidades) {
            foreach ($h in @($e.$campo)) {
                if ($h) { $k = ([string]$h).ToLowerInvariant(); if (-not $mapa.ContainsKey($k)) { $mapa[$k] = [string]$e.DeviceID } }
            }
        }
    }

    # ---- Hardware principal ----
    $hardware = New-Object System.Collections.Generic.List[object]
    $vistos = @{}
    function Add-Hardware([string]$Categoria, [string]$Id, [string]$NomeAlternativo) {
        if (-not $Id -or $vistos.ContainsKey($Id)) { return }
        $vistos[$Id] = $true
        $d = $porId[$Id]
        $hardware.Add([pscustomobject]@{
            Categoria  = $Categoria
            Nome       = if ($d) { $d.Dispositivo } else { $NomeAlternativo }
            Fabricante = if ($d) { $d.Fabricante } else { '' }
            Provedor   = if ($d) { $d.Provedor } else { '' }
            Versao     = if ($d) { $d.Versao } else { '' }
            Data       = if ($d) { $d.Data } else { $null }
            DeviceID   = $Id
        })
    }

    $gpus = @(Get-ClasseWmi 'Win32_VideoController' | Where-Object { $_.PNPDeviceID -like 'PCI\*' })
    if (-not $gpus) { $gpus = @(Get-ClasseWmi 'Win32_VideoController') }
    foreach ($g in $gpus) { Add-Hardware 'Placa de vídeo' $g.PNPDeviceID $g.Name }

    $rxChipset = 'Chipset|LPC|eSPI|SMBus|Management Engine|Serial IO|\bPSP\b|GPIO|Platform Framework|Dynamic Tuning'
    $drivers | Where-Object { $_.Classe -eq 'System' -and $_.Dispositivo -match $rxChipset -and $_.DeviceID -match '^(PCI|ACPI)\\' -and $_.Provedor -ne 'Microsoft' } |
        Sort-Object -Property Dispositivo -Unique |
        ForEach-Object { Add-Hardware 'Chipset / placa-mãe' $_.DeviceID $_.Dispositivo }

    $redes = @()
    try { $redes = @(Get-NetAdapter -Physical -ErrorAction Stop) } catch { }
    foreach ($n in $redes) {
        $tipo = [string]$n.PhysicalMediaType; $desc = [string]$n.InterfaceDescription
        if ($tipo -match 'Bluetooth' -or $desc -match 'Bluetooth') { continue }
        $cat = if ($tipo -match '802\.11|Wireless' -or $desc -match 'Wi-?Fi|Wireless|WLAN|802\.11') { 'Wi-Fi' } else { 'Rede (Ethernet)' }
        Add-Hardware $cat ([string]$n.PnPDeviceID) $desc
    }
    if (-not $redes) {
        foreach ($n in (Get-ClasseWmi 'Win32_NetworkAdapter' | Where-Object { $_.PhysicalAdapter -and $_.PNPDeviceID -match '^(PCI|USB)\\' })) {
            if ($n.Name -match 'Bluetooth') { continue }
            $cat = if ($n.Name -match 'Wi-?Fi|Wireless|WLAN|802\.11') { 'Wi-Fi' } else { 'Rede (Ethernet)' }
            Add-Hardware $cat $n.PNPDeviceID $n.Name
        }
    }

    foreach ($s in (Get-ClasseWmi 'Win32_SoundDevice' | Where-Object { $_.PNPDeviceID -notmatch '^(SWD|ROOT)\\' })) {
        Add-Hardware 'Áudio' $s.PNPDeviceID $s.Name
    }

    foreach ($b in ($drivers | Where-Object { $_.Classe -eq 'Bluetooth' -and $_.DeviceID -match '^(USB|PCI|ACPI|UART)\\' })) {
        Add-Hardware 'Bluetooth' $b.DeviceID $b.Dispositivo
    }

    # ---- Programas instalados (para saber se a ferramenta oficial do fabricante já existe) ----
    $programas = New-Object System.Collections.Generic.List[string]
    foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
                   'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
                   'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*') {
        foreach ($p in @(Get-ItemProperty -Path $k -ErrorAction SilentlyContinue)) { if ($p.DisplayName) { $programas.Add([string]$p.DisplayName) } }
    }
    try { foreach ($a in @(Get-AppxPackage -ErrorAction Stop)) { $programas.Add([string]$a.Name) } } catch { }

    [pscustomobject]@{
        Sistema          = $sistema
        Drivers          = $drivers.ToArray()
        Hardware         = $hardware.ToArray()
        MapaHwid         = $mapa
        Programas        = $programas.ToArray()
        DataEscaneamento = Get-Date
    }
}

$script:BlocoWindowsUpdate = {
    $ErrorActionPreference = 'Stop'
    $sessao = New-Object -ComObject Microsoft.Update.Session
    $sessao.ClientApplicationID = 'Central do PC'
    $busca = $sessao.CreateUpdateSearcher()
    $busca.ServerSelection = 2     # 2 = servidores oficiais do Windows Update
    $busca.Online = $true
    $resultado = $busca.Search("IsInstalled=0 and Type='Driver' and IsHidden=0")
    foreach ($u in $resultado.Updates) {
        $versao = ''
        $m = [regex]::Matches([string]$u.Title, '\d+(?:\.\d+){1,3}')
        if ($m.Count -gt 0) { $versao = $m[$m.Count - 1].Value }
        [pscustomobject]@{
            UpdateID   = [string]$u.Identity.UpdateID
            Titulo     = [string]$u.Title
            HardwareID = [string]$u.DriverHardwareID
            Modelo     = [string]$u.DriverModel
            Fabricante = [string]$u.DriverManufacturer
            Provedor   = [string]$u.DriverProvider
            Classe     = [string]$u.DriverClass
            Data       = $u.DriverVerDate
            Versao     = $versao
            TamanhoMB  = [math]::Round(([double]$u.MaxDownloadSize) / 1MB, 1)
        }
    }
}

function Find-Dispositivo([string]$HardwareID) {
    if (-not $HardwareID -or -not $script:Escaneamento) { return $null }
    return $script:Escaneamento.MapaHwid[$HardwareID.ToLowerInvariant()]
}

function Get-CategoriaPorClasse([string]$Classe) {
    switch -Regex ($Classe) {
        '^Display'           { return 'Placa de vídeo' }
        '^Net'               { return 'Rede' }
        '^Media'             { return 'Áudio' }
        '^Bluetooth'         { return 'Bluetooth' }
        '^System'            { return 'Chipset / sistema' }
        '^Firmware'          { return 'Firmware / BIOS' }
        '^Extension'         { return 'Extensão de driver' }
        '^SoftwareComponent' { return 'Componente de software' }
        default              { if ($Classe) { return $Classe } else { return 'Outros' } }
    }
}

function New-Status([string]$Nivel, [string]$Texto) { [pscustomobject]@{ Nivel = $Nivel; Texto = $Texto } }

function Get-StatusComparacao($Inst, $Atu) {
    if (-not $Inst) { $st = New-Status 'Desatualizado' 'Atualização disponível (dispositivo não localizado pelo ID)' }
    elseif ($Inst.SemDriver) { $st = New-Status 'Desatualizado' 'Dispositivo SEM driver — há driver disponível' }
    elseif ($Atu.Classe -match '^Extension') { $st = New-Status 'Desatualizado' 'Atualização disponível (extensão do driver)' }
    else {
        $dI = if ($Inst.Data) { ([datetime]$Inst.Data).Date } else { $null }
        $dN = if ($Atu.Data) { ([datetime]$Atu.Data).Date } else { $null }
        $vI = ConvertTo-Versao $Inst.Versao
        $vN = ConvertTo-Versao $Atu.Versao
        # Driver genérico da Microsoft (data = build do Windows) x driver próprio do fabricante: não dá para comparar versão.
        $generico = ($Inst.Provedor -eq 'Microsoft' -and $Atu.Provedor -notmatch 'Microsoft')
        if ($dI -and $dN -and $dN -gt $dI)       { $st = New-Status 'Desatualizado' 'DESATUALIZADO — há versão mais nova' }
        elseif ($generico)                       { $st = New-Status 'Atencao' "Opcional: driver próprio do fabricante ($($Atu.Fabricante)); hoje usa o genérico da Microsoft. Compare com o site oficial antes" }
        elseif ($dI -and $dN -and $dN -lt $dI)   { $st = New-Status 'Atencao' 'Atenção: a oferta é MAIS ANTIGA que o driver instalado (não recomendado)' }
        elseif ($vI -and $vN -and $vN -gt $vI)   { $st = New-Status 'Desatualizado' 'DESATUALIZADO — há versão mais nova' }
        elseif ($vI -and $vN -and $vN -lt $vI)   { $st = New-Status 'Atencao' 'Atenção: versão oferecida é menor que a instalada (não recomendado)' }
        elseif ($vI -and $vN -and $vN -eq $vI)   { $st = New-Status 'EmDia' 'Mesma versão já instalada' }
        else                                     { $st = New-Status 'Desatualizado' 'Atualização disponível' }
    }
    if ($Atu.Classe -match '^Firmware' -and $st.Nivel -eq 'Desatualizado') {
        $st = New-Status 'Atencao' 'Firmware/BIOS mais novo disponível — instale só com o PC/notebook ligado na tomada'
    }
    return $st
}

# Versão em cima e data embaixo, na mesma célula.
function Join-Linhas($Versao, $Data) {
    $d = ConvertTo-DataOuNulo $Data
    if ($d) { return "$Versao`n$($d.ToString('dd/MM/yyyy'))" }
    return [string]$Versao
}

function Update-Comparacao {
    if (-not $script:Escaneamento) { return }
    $linhas = New-Object System.Collections.Generic.List[object]
    $comOferta = @{}
    if ($script:WUVerificado) {
        foreach ($u in $script:AtualizacoesWU) {
            $devId = Find-Dispositivo $u.HardwareID
            $inst = if ($devId) { $script:DriversPorId[$devId] } else { $null }
            $hw = if ($devId) { $script:Hardware | Where-Object { $_.DeviceID -eq $devId } | Select-Object -First 1 } else { $null }
            $categoria = if ($hw) { $hw.Categoria } else { Get-CategoriaPorClasse $u.Classe }
            $nome = if ($inst) { $inst.Dispositivo } elseif ($u.Modelo) { $u.Modelo } else { $u.Titulo }
            $st = Get-StatusComparacao $inst $u
            if ($devId) { $comOferta[$devId] = $true }
            $fonte = Get-FonteOficial ([pscustomobject]@{ Nome = $nome; Fabricante = $u.Fabricante; Provedor = $u.Provedor; Categoria = $categoria })
            $linhas.Add([pscustomobject]@{
                Selecionar      = ($st.Nivel -eq 'Desatualizado')
                Categoria       = $categoria
                Dispositivo     = $nome
                VersaoInstalada = if ($inst) { $inst.Versao } else { '' }
                DataInstalada   = if ($inst) { $inst.Data } else { $null }
                VersaoNova      = $u.Versao
                DataNova        = $u.Data
                Fonte           = 'Windows Update'
                Status          = $st.Texto
                Nivel           = $st.Nivel
                Instalavel      = $true
                UpdateID        = $u.UpdateID
                Titulo          = $u.Titulo
                TamanhoMB       = $u.TamanhoMB
                Url             = $fonte.Url
                FabricanteFonte = $fonte.Fabricante
                DeviceID        = $devId
            })
        }
    }
    foreach ($h in $script:Hardware) {
        if (-not $h.DeviceID -or $comOferta.ContainsKey($h.DeviceID)) { continue }
        $fonte = Get-FonteOficial $h
        if ($script:IdsAtualizados.ContainsKey($h.DeviceID)) {
            $nivel = 'Instalado'; $txt = 'Atualizado nesta sessão pelo app'; $nova = '(instalada)'
        }
        elseif ($script:WUVerificado) {
            $nivel = 'EmDia'; $txt = "Em dia no Windows Update — confira também no site oficial: $($fonte.Fabricante)"; $nova = 'Nenhuma mais nova'
        }
        else {
            $nivel = 'NaoVerificado'; $txt = 'Ainda não verificado — clique em "Verificar drivers"'; $nova = ''
        }
        $linhas.Add([pscustomobject]@{
            Selecionar = $false; Categoria = $h.Categoria; Dispositivo = $h.Nome
            VersaoInstalada = $h.Versao; DataInstalada = $h.Data; VersaoNova = $nova; DataNova = $null
            Fonte = 'Windows Update + site oficial'; Status = $txt; Nivel = $nivel; Instalavel = $false
            UpdateID = $null; Titulo = ''; TamanhoMB = $null; Url = $fonte.Url; FabricanteFonte = $fonte.Fabricante; DeviceID = $h.DeviceID
        })
    }
    $ordem = @{ Desatualizado = 0; Atencao = 1; Instalado = 2; EmDia = 3; NaoVerificado = 4 }
    $script:LinhasComparacao = @($linhas | Sort-Object -Property @{ Expression = { $ordem[$_.Nivel] } }, Categoria, Dispositivo)

    $g = $script:UI.GradeComparacao
    $g.Comecar()
    foreach ($l in $script:LinhasComparacao) {
        $i = $g.Rows.Add([object[]]@($l.Selecionar, "$($l.Dispositivo)`n$($l.Categoria)", (Join-Linhas $l.VersaoInstalada $l.DataInstalada), (Join-Linhas $l.VersaoNova $l.DataNova), $l.Status))
        $linha = $g.Rows[$i]
        $linha.Tag = $l
        $linha.DefaultCellStyle.Tag = $script:Cores[$l.Nivel]
        if (-not $l.Instalavel) {
            Hide-Caixa $linha
        }
    }
    $g.Terminar()

    $nD = @($script:LinhasComparacao | Where-Object { $_.Nivel -eq 'Desatualizado' }).Count
    $nA = @($script:LinhasComparacao | Where-Object { $_.Nivel -eq 'Atencao' }).Count
    $nE = @($script:LinhasComparacao | Where-Object { $_.Nivel -eq 'EmDia' }).Count
    if ($script:WUVerificado) {
        $script:UI.ResumoComparacao.Text = ("Windows Update consultado em {0}:  {1} desatualizado(s)  •  {2} com atenção  •  {3} em dia." -f $script:DataVerificacaoWU.ToString('dd/MM/yyyy HH:mm'), $nD, $nA, $nE)
    }
    else {
        $script:UI.ResumoComparacao.Text = 'O Windows Update ainda não foi consultado. Clique em "Verificar drivers".'
    }
}

function Complete-Escaneamento($Saida, $Erro) {
    if ($Erro -or -not $Saida) { Show-Erro "Falha ao listar os drivers: $Erro"; return }
    $script:Escaneamento = $Saida[-1]
    $script:DriversPorId = @{}
    foreach ($d in $script:Escaneamento.Drivers) { $script:DriversPorId[$d.DeviceID] = $d }
    $script:Hardware = @($script:Escaneamento.Hardware)
    $script:FonteOem = Get-FonteOem
    $sem = @($script:Escaneamento.Drivers | Where-Object { $_.SemDriver }).Count
    Write-Log ('Drivers: {0} instalados, {1} dispositivo(s) sem driver.' -f (@($script:Escaneamento.Drivers).Count - $sem), $sem) 'OK'
    Write-Log @(foreach ($h in $script:Hardware) { '  {0}: {1} | driver {2} de {3}' -f $h.Categoria, $h.Nome, $h.Versao, (Format-Data $h.Data) })
    Update-Comparacao
    Update-Depois 'Update-GradeDrivers', 'Update-GradeFontes'
    Update-GradeAnalise
}

function Start-VerificacaoWU {
    if ($script:Ocupado) { return }
    if (-not $script:Escaneamento) { [void](Show-Mensagem 'Analise o PC primeiro.'); return }
    $script:UI.Abas.SelectedTab = $script:UI.AbaDrivers
    $script:UI.AbasDrivers.SelectedIndex = 0
    Write-Log 'Consultando o Windows Update (servidor oficial da Microsoft) por drivers mais novos...'
    Start-Fundo $script:BlocoWindowsUpdate 'Complete-VerificacaoWU' 'Consultando o Windows Update... isso pode levar alguns minutos.' @()
}

function Complete-VerificacaoWU($Saida, $Erro) {
    if ($Erro) {
        Show-Erro ("Não foi possível consultar o Windows Update.`n`nDetalhe: $Erro`n`n" +
                   "Verifique a internet e se o serviço 'Windows Update' não está desativado (Win+R > services.msc).")
        return
    }
    $script:AtualizacoesWU = @($Saida | Where-Object { $_ -and $_.UpdateID })
    $script:WUVerificado = $true
    $script:DataVerificacaoWU = Get-Date
    Write-Log ('Windows Update: {0} driver(s) oferecido(s).' -f $script:AtualizacoesWU.Count) 'OK'
    Update-Comparacao
    foreach ($l in ($script:LinhasComparacao | Where-Object { $_.Instalavel })) {
        Write-Log ('  {0}: instalado {1} ({2}) -> disponível {3} ({4}) | {5} | {6}' -f $l.Dispositivo, $l.VersaoInstalada, (Format-Data $l.DataInstalada), $l.VersaoNova, (Format-Data $l.DataNova), $l.Status, $l.Titulo)
    }
    Update-GradeAnalise
}

# Resumo dos drivers em uma linha, para a tela de análise.
function Get-LinhaDrivers {
    if (-not $script:Escaneamento) { return $null }
    $total = @($script:Escaneamento.Drivers).Count
    $sem = @($script:Escaneamento.Drivers | Where-Object { $_.SemDriver }).Count
    $n = @($script:LinhasComparacao | Where-Object { $_.Nivel -eq 'Desatualizado' }).Count
    $op = @($script:LinhasComparacao | Where-Object { $_.Nivel -eq 'Atencao' }).Count
    if ($sem) { return @("$total dispositivos, $sem sem driver", 'Desatualizado', 'Há aparelho sem driver, que pode não funcionar. Clique em "Verificar drivers".') }
    if (-not $script:WUVerificado) { return @("$total instalados", 'NaoVerificado', 'Clique em "Verificar drivers" para saber se há versões mais novas.') }
    if ($n) { return @("$total instalados, $n desatualizado(s)", 'Atencao', 'Há versões mais novas no Windows Update. Veja a aba Drivers.') }
    if ($op) { return @("$total instalados, nenhum desatualizado", 'EmDia', "Há $op oferta(s) opcional(is) na aba Drivers; não são necessárias.") }
    return @("$total instalados, nenhum desatualizado", 'EmDia', 'Tudo em dia no Windows Update.')
}
