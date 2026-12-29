# Cria o "Instalar Central do PC.exe" com a versão atual do app dentro. Usa o compilador que já vem no Windows; não baixa nada.
#   powershell -ExecutionPolicy Bypass -File instalador\criar.ps1
param([string]$Raiz = (Split-Path $PSScriptRoot), [string]$Saida = (Join-Path $Raiz 'Instalar Central do PC.exe'))
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($true)
$temp = Join-Path $env:TEMP "CentralDoPC_criar_$([guid]::NewGuid().ToString('N'))"
[void](New-Item -ItemType Directory $temp)
try {
    # 1. O app inteiro num pacote só
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $pacote = [System.IO.Compression.ZipFile]::Open("$temp\app.zip", 'Create')
    try {
        $arquivos = foreach ($p in 'CentralDoPC.ps1', 'Iniciar Central do PC.cmd', 'LEIA-ME.md', 'src') { Get-ChildItem -LiteralPath (Join-Path $Raiz $p) -Recurse -File }
        foreach ($f in $arquivos) { [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($pacote, $f.FullName, $f.FullName.Substring($Raiz.TrimEnd('\').Length + 1).Replace('\', '/')) }
    }
    finally { $pacote.Dispose() }

    # 2. A versão e o visual vêm do próprio app
    $versao = [regex]::Match([System.IO.File]::ReadAllText((Join-Path $Raiz 'CentralDoPC.ps1')), "VersaoApp\s*=\s*'(\d+\.\d+)'").Groups[1].Value
    if (-not $versao) { throw 'Não achei a versão em CentralDoPC.ps1.' }
    foreach ($v in 'tema', 'cenas', 'grafico') { . (Join-Path $Raiz "src\visual\$v.ps1") }
    [System.IO.File]::WriteAllText("$temp\visual.cs", $script:CodigoVisual, $utf8)
    [System.IO.File]::WriteAllText("$temp\versao.cs", "using System.Reflection; [assembly: AssemblyTitle(`"Instalador da Central do PC`")] [assembly: AssemblyProduct(`"Central do PC`")] [assembly: AssemblyVersion(`"$versao.0.0`")] [assembly: AssemblyFileVersion(`"$versao.0.0`")]", $utf8)

    # 3. Compila
    $icone = Join-Path $Raiz 'src\visual\central.ico'
    $csc = Join-Path $env:SystemRoot 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
    $erros = & $csc /nologo /target:winexe /optimize+ /warnaserror+ /codepage:65001 "/out:$temp\pronto.exe" "/win32icon:$icone" "/win32manifest:$PSScriptRoot\instalador.manifest" "/resource:$temp\app.zip,app.zip" "/resource:$icone,central.ico" `
        /r:System.dll /r:System.Core.dll /r:System.Drawing.dll /r:System.Windows.Forms.dll /r:System.Management.dll /r:System.IO.Compression.dll "$PSScriptRoot\instalador.cs" "$temp\visual.cs" "$temp\versao.cs"
    if ($LASTEXITCODE) { throw "O instalador não compilou:`n$($erros -join "`n")" }
    Copy-Item -LiteralPath "$temp\pronto.exe" -Destination $Saida -Force
    # 4. O que o app lê no GitHub para saber que saiu versão nova. As novidades vêm do NOVIDADES.md.
    if (Test-Path -LiteralPath (Join-Path $Raiz 'NOVIDADES.md')) {
        $parte = [regex]::Match([System.IO.File]::ReadAllText((Join-Path $Raiz 'NOVIDADES.md')).Replace("`r", ''), "(?ms)^## $([regex]::Escape($versao))\n(.*?)(?=^## |\z)").Groups[1].Value
        $novas = @([regex]::Matches($parte, '(?m)^- (.+)$') | ForEach-Object { $_.Groups[1].Value })
        if (-not $novas) { throw "Escreva em NOVIDADES.md o que mudou na versão $versao." }
        $json = [ordered]@{ Versao = $versao; Sha256 = (Get-FileHash -LiteralPath $Saida -Algorithm SHA256).Hash; Novidades = $novas } | ConvertTo-Json
        [System.IO.File]::WriteAllText((Join-Path (Split-Path $Saida) 'versao.json'), $json, (New-Object System.Text.UTF8Encoding($false)))
    }
    "Criado: $Saida (versão $versao, $([int]((Get-Item -LiteralPath $Saida).Length / 1KB)) KB, $(@($arquivos).Count) arquivos)"
}
finally { Remove-Item -LiteralPath $temp -Recurse -Force }
