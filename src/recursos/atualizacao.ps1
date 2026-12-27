# Versão nova do app: vê no GitHub se saiu, baixa o instalador e confere antes de abrir.

# A consulta só lê um arquivo público; o GitHub vê o endereço da conexão, como em qualquer site.
$script:UrlAtualizacao = 'https://raw.githubusercontent.com/mateusmarquessz/central-do-pc/main'

$script:BlocoVersao = {
    param($Url)
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $w = New-Object System.Net.WebClient; $w.Encoding = [System.Text.Encoding]::UTF8; $w.Headers.Add('User-Agent', 'CentralDoPC')
    try { $w.DownloadString("$Url/versao.json") } finally { $w.Dispose() }
}

# Só entrega o arquivo se ele for exatamente o que foi publicado.
$script:BlocoBaixarVersao = {
    param($Url, $Destino, $Sha256)
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $w = New-Object System.Net.WebClient; $w.Headers.Add('User-Agent', 'CentralDoPC')
    try { $w.DownloadFile("$Url/Instalar%20Central%20do%20PC.exe", $Destino) } finally { $w.Dispose() }
    if ((Get-FileHash -LiteralPath $Destino -Algorithm SHA256).Hash -ne $Sha256) { Remove-Item -LiteralPath $Destino; throw 'o arquivo baixado não é igual ao publicado. Tente de novo daqui a alguns minutos.' }
    $Destino
}

# Lê a resposta do GitHub. Devolve $null se não houver versão mais nova ou se a resposta não fizer sentido.
function Read-VersaoNova([string]$Texto) {
    try { $v = $Texto.TrimStart([char]0xFEFF) | ConvertFrom-Json } catch { return $null }
    if ([string]$v.Versao -notmatch '^\d{1,4}\.\d{1,4}$' -or [string]$v.Sha256 -notmatch '^[0-9A-Fa-f]{64}$') { return $null }
    if ([version]$v.Versao -le [version]$script:VersaoApp) { return $null }
    [pscustomobject]@{ Versao = [string]$v.Versao; Sha256 = [string]$v.Sha256; Novidades = @($v.Novidades | Where-Object { $_ } | Select-Object -First 8 | ForEach-Object { $s = [string]$_; $s.Substring(0, [math]::Min(200, $s.Length)) }) }
}
