# Sites e ferramentas oficiais de cada fabricante.

$script:FontesFabricante = @{
    NVIDIA  = [pscustomobject]@{ Fabricante = 'NVIDIA';  Ferramenta = 'NVIDIA App (ou busca manual de driver em nvidia.com)'; Url = 'https://www.nvidia.com/pt-br/drivers/'; Detectar = 'NVIDIA App|GeForce Experience'; Obs = '' }
    AMD     = [pscustomobject]@{ Fabricante = 'AMD';     Ferramenta = 'AMD Software: Adrenalin Edition / detecção automática (vídeo Radeon e chipset Ryzen)'; Url = 'https://www.amd.com/pt/support/download/drivers.html'; Detectar = 'AMD Software|AMD Chipset Software'; Obs = '' }
    Intel   = [pscustomobject]@{ Fabricante = 'Intel';   Ferramenta = 'Intel Driver & Support Assistant (vídeo, Wi-Fi, Bluetooth, rede e chipset Intel)'; Url = 'https://www.intel.com.br/content/www/br/pt/support/detect.html'; Detectar = 'Driver & Support Assistant|Driver and Support Assistant'; Obs = '' }
    Realtek = [pscustomobject]@{ Fabricante = 'Realtek'; Ferramenta = 'Área de downloads oficial da Realtek (placas de rede)'; Url = 'https://www.realtek.com/Download/'; Detectar = ''; Obs = 'Para ÁUDIO Realtek, a própria Realtek orienta usar o driver do fabricante do PC/placa-mãe.' }
}

$script:Oems = @(
    [pscustomobject]@{ Padrao = '^Dell';                      Fabricante = 'Dell';     Ferramenta = 'Dell SupportAssist / Dell Command | Update'; Url = 'https://www.dell.com/support/home/pt-br'; Detectar = 'SupportAssist|Dell Command \| Update|Dell Update' }
    [pscustomobject]@{ Padrao = 'Lenovo';                     Fabricante = 'Lenovo';   Ferramenta = 'Lenovo Vantage / Lenovo System Update';      Url = 'https://pcsupport.lenovo.com/br/pt'; Detectar = 'Lenovo Vantage|Lenovo System Update|LenovoCompanion|LenovoSettings|Commercial Vantage' }
    [pscustomobject]@{ Padrao = '^HP\b|^HP$|Hewlett';         Fabricante = 'HP';       Ferramenta = 'HP Support Assistant';                       Url = 'https://support.hp.com/br-pt/drivers'; Detectar = 'HP Support Assistant|HPSupportAssistant' }
    [pscustomobject]@{ Padrao = 'ASUS';                       Fabricante = 'ASUS';     Ferramenta = 'MyASUS / Armoury Crate';                     Url = 'https://www.asus.com/br/support/download-center/'; Detectar = 'MyASUS|ASUSPCAssistant|Armoury Crate|ArmouryCrate' }
    [pscustomobject]@{ Padrao = '^Acer';                      Fabricante = 'Acer';     Ferramenta = 'Acer Care Center';                           Url = 'https://www.acer.com/br-pt/support/drivers-and-manuals'; Detectar = 'Acer Care Center|AcerCareCenter|AcerSense|Acer Jumpstart' }
    [pscustomobject]@{ Padrao = 'Micro-Star|^MSI';            Fabricante = 'MSI';      Ferramenta = 'MSI Center';                                 Url = 'https://www.msi.com/support/download'; Detectar = 'MSI Center|Dragon Center|MSICenter' }
    [pscustomobject]@{ Padrao = 'Gigabyte';                   Fabricante = 'GIGABYTE'; Ferramenta = 'GIGABYTE Control Center';                    Url = 'https://www.gigabyte.com/br/Support'; Detectar = 'GIGABYTE Control Center|GigabyteControlCenter' }
    [pscustomobject]@{ Padrao = 'ASRock';                     Fabricante = 'ASRock';   Ferramenta = 'ASRock Auto Driver Installer';               Url = 'https://www.asrock.com/support/index.asp'; Detectar = 'ASRock' }
    [pscustomobject]@{ Padrao = 'Samsung';                    Fabricante = 'Samsung';  Ferramenta = 'Samsung Update';                             Url = 'https://www.samsung.com/br/support/'; Detectar = 'Samsung Update|SamsungUpdate' }
    [pscustomobject]@{ Padrao = '^Microsoft';                 Fabricante = 'Microsoft (Surface)'; Ferramenta = 'Windows Update (drivers e firmware do Surface)'; Url = 'ms-settings:windowsupdate'; Detectar = '' }
)

function Get-FonteOem {
    $s = $script:Escaneamento.Sistema
    $generico = '^(System manufacturer|System Product Name|To Be Filled.*|Default string|O\.?E\.?M\.?.*|Not Applicable|Not Specified|None|Unknown|)$'
    $candidatos = @()
    if ($s.FabricantePC -notmatch $generico) {
        $modelo = $s.ModeloPC
        if ($s.FabricantePC -match 'Lenovo' -and $s.FamiliaPC -and $s.FamiliaPC -notmatch $generico) { $modelo = "$($s.FamiliaPC) ($($s.ModeloPC))" }
        $candidatos += [pscustomobject]@{ Nome = $s.FabricantePC; Modelo = $modelo }
    }
    if ($s.FabricantePlaca -notmatch $generico) {
        $candidatos += [pscustomobject]@{ Nome = $s.FabricantePlaca; Modelo = "placa-mãe $($s.ModeloPlaca)" }
    }
    foreach ($c in $candidatos) {
        foreach ($o in $script:Oems) {
            if ($c.Nome -match $o.Padrao) {
                return [pscustomobject]@{
                    Fabricante = $o.Fabricante; Ferramenta = $o.Ferramenta; Url = $o.Url; Detectar = $o.Detectar; Modelo = $c.Modelo
                    Obs = "Procure pelo modelo: $($c.Modelo). É a fonte principal para BIOS, chipset, áudio e drivers específicos do seu modelo."
                }
            }
        }
    }
    $nome = if ($candidatos) { $candidatos[0].Nome } else { 'fabricante do PC/placa-mãe' }
    $modeloTxt = if ($candidatos) { $candidatos[0].Modelo } else { '' }
    return [pscustomobject]@{
        Fabricante = $nome; Ferramenta = 'Site oficial de suporte do fabricante'; Url = $null; Detectar = ''; Modelo = $modeloTxt
        Obs = "Fabricante não reconhecido automaticamente. Procure o site de suporte OFICIAL de '$nome' (modelo: $modeloTxt) e confira se o endereço é do próprio fabricante."
    }
}

function Get-FonteOficial($Item) {
    $texto = '{0} {1} {2}' -f $Item.Nome, $Item.Fabricante, $Item.Provedor
    if ($texto -match 'NVIDIA') { return $script:FontesFabricante.NVIDIA }
    if ($texto -match '\bAMD\b|Advanced Micro Devices|Radeon|\bATI\b') { return $script:FontesFabricante.AMD }
    if ($texto -match 'Intel|Killer') { return $script:FontesFabricante.Intel }
    if ($texto -match 'Realtek' -and $Item.Categoria -eq 'Rede (Ethernet)') { return $script:FontesFabricante.Realtek }
    return $script:FonteOem
}

function Test-FerramentaInstalada([string]$Padrao) {
    if (-not $Padrao) { return '—' }
    if (@($script:Escaneamento.Programas -match $Padrao).Count -gt 0) { return 'Sim' }
    return 'Não'
}
