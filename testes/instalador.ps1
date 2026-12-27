param([string]$App, [string]$Pasta)
# Instala, atualiza e desinstala com o .exe de verdade, em pastas e chave de registro de mentira. Não toca na instalação verdadeira.
$ErrorActionPreference = 'Stop'
$script:ok = 0; $script:ruim = 0
function Check($nome, $cond) { if ($cond) { $script:ok++; "  ok    $nome" } else { $script:ruim++; "  FALHA $nome" } }
$raiz = Split-Path $App
$origem = "$Pasta\projeto (1) [ç]"; $dest = "$Pasta\Programas é\CentralDoPC"; $mesa = "$Pasta\mesa"; $menu = "$Pasta\menu"; $chave = 'Software\CentralDoPC_Teste'
foreach ($d in $origem, $mesa, $menu, "$Pasta\temp", "$Pasta\telas", "$Pasta\telas_claro") { [void][IO.Directory]::CreateDirectory($d) }
$env:TEMP = $env:TMP = "$Pasta\temp"   # o que os programas deixarem nos temporários fica aqui dentro
$partes = 'CentralDoPC.ps1', 'Iniciar Central do PC.cmd', 'LEIA-ME.md', 'src'
foreach ($p in $partes) { Copy-Item -LiteralPath (Join-Path $raiz $p) -Destination $origem -Recurse }
function Rodar([string]$exe, [string]$extra) {
    $p = Start-Process -FilePath $exe -PassThru -ArgumentList "/silencioso /log `"$Pasta\log.txt`" /destino `"$dest`" /mesa `"$mesa`" /menu `"$menu`" /chave $chave $extra"
    [void]$p.Handle; [void]$p.WaitForExit(40000); $script:texto = [IO.File]::ReadAllText("$Pasta\log.txt"); $p.ExitCode
}
function Args-Atalho($a) { (New-Object -ComObject WScript.Shell).CreateShortcut($a).Arguments }
$entregue = "$raiz\Instalar Central do PC.exe"; $exe = "$Pasta\Instalar 1.exe"; $novo = "$Pasta\Instalar 2.exe"
# O app pode estar instalado de verdade neste PC: compara antes e depois.
$programas = { @(Get-ChildItem $env:ProgramFiles | Where-Object { $_.Name -in 'CentralDoPC', 'Central do PC' -or $_.Name -like 'teste_*.tmp' } | ForEach-Object { $_.Name; Get-ChildItem $_.FullName -Recurse -File | ForEach-Object { "$($_.FullName) $($_.Length) $($_.LastWriteTimeUtc.Ticks)" } }) -join '|' }
$antesProgramas = & $programas
try {
    '1) o .exe'
    Copy-Item -LiteralPath $entregue $exe
    Set-Content -LiteralPath $exe -Stream Zone.Identifier -Value "[ZoneTransfer]`r`nZoneId=3"
    $ver = [regex]::Match([IO.File]::ReadAllText($App), "VersaoApp\s*=\s*'([\d.]+)'").Groups[1].Value
    Check 'tem a versão do app' ((Get-Item $exe).VersionInfo.FileVersion -eq "$ver.0.0")
    Remove-Item -LiteralPath $exe -Stream Zone.Identifier

    '2) instalar'
    Check 'terminou bem' ((Rodar $exe) -eq 0 -and $script:texto -eq 'instalada')
    $dif = @(foreach ($p in $partes) { Get-ChildItem -LiteralPath "$raiz\$p" -Recurse -File | Where-Object { $c = $_.FullName.Replace($raiz, $dest); -not (Test-Path -LiteralPath $c) -or (Get-FileHash -LiteralPath $c).Hash -ne (Get-FileHash -LiteralPath $_.FullName).Hash } })
    Check 'o que ele instala é igual ao projeto (se falhar: rode instalador\criar.ps1)' ($dif.Count -eq 0)
    Check 'atalhos na mesa e no menu Iniciar' ((Args-Atalho "$mesa\Central do PC.lnk") -like "*`"$dest\CentralDoPC.ps1`"" -and (Args-Atalho "$menu\Central do PC.lnk") -like "*`"$dest\CentralDoPC.ps1`"")
    $k = Get-ItemProperty "HKCU:\$chave"
    Check 'aparece em Aplicativos instalados' ($k.DisplayName -eq 'Central do PC' -and $k.DisplayVersion -eq $ver -and $k.UninstallString -eq "`"$dest\Desinstalar.exe`" /desinstalar" -and (Test-Path $k.DisplayIcon) -and $k.EstimatedSize -gt 50)

    '3) abrir pelo atalho (autoteste, sem mudar nada)'
    $saida = "$Pasta\pelo_atalho"; [void][IO.Directory]::CreateDirectory($saida)
    $s = (New-Object -ComObject WScript.Shell).CreateShortcut("$mesa\Central do PC.lnk")
    $p = Start-Process $s.TargetPath -ArgumentList "$($s.Arguments) -Autoteste `"$saida`"" -WorkingDirectory $s.WorkingDirectory -PassThru -WindowStyle Hidden
    Start-Sleep -Milliseconds 1500
    Check 'com o app aberto, pede para fechar' ((Rodar $exe) -eq 1 -and $script:texto -like '*aberta. Feche*')
    [void]$p.WaitForExit(100000)
    Check 'abriu e analisou o PC' ([bool](Get-ChildItem "$saida\Logs" | Get-Content -Encoding UTF8 | Select-String 'Autoteste conclu'))

    '4) atualizar'
    [IO.File]::WriteAllText("$dest\minhas notas.txt", 'do usuário')
    [IO.File]::Move("$origem\src\telas\log.ps1", "$origem\src\telas\registro.ps1")
    [IO.File]::WriteAllText("$origem\CentralDoPC.ps1", [IO.File]::ReadAllText("$origem\CentralDoPC.ps1").Replace("'$ver'", "'9.1'"), (New-Object Text.UTF8Encoding($true)))
    [void](& "$raiz\instalador\criar.ps1" -Raiz $origem -Saida $novo)
    Check 'terminou bem' ((Rodar $novo '/semmesa') -eq 0 -and $script:texto -eq 'atualizada' -and (Get-ItemProperty "HKCU:\$chave").DisplayVersion -eq '9.1')
    Check 'arquivo novo entrou, o que saiu do app foi tirado' ((Test-Path "$dest\src\telas\registro.ps1") -and -not (Test-Path "$dest\src\telas\log.ps1"))
    Check 'arquivo do usuário ficou' (Test-Path "$dest\minhas notas.txt")
    Check 'opção desmarcada: o atalho da mesa sai' (-not (Test-Path "$mesa\Central do PC.lnk") -and (Test-Path "$menu\Central do PC.lnk"))

    '5) desinstalar pelo Desinstalar.exe da pasta do app'
    [IO.File]::WriteAllText("$Pasta\fora.txt", 'x'); [IO.File]::AppendAllText("$dest\instalado.txt", "..\..\fora.txt`r`n$Pasta\fora.txt`r`n")
    $o = (New-Object -ComObject WScript.Shell).CreateShortcut("$mesa\Central do PC.lnk"); $o.TargetPath = 'C:\Windows\notepad.exe'; $o.Arguments = 'C:\outra\CentralDoPC.ps1'; $o.Save()
    Check 'terminou bem' ((Rodar "$dest\Desinstalar.exe" '/desinstalar') -eq 0)
    Check 'só sobrou o arquivo do usuário' ((@(Get-ChildItem -LiteralPath $dest -Recurse -Force).Name -join ',') -eq 'minhas notas.txt')
    Check 'atalho e registro saíram' (-not (Test-Path "$menu\Central do PC.lnk") -and -not (Test-Path "HKCU:\$chave"))
    Check 'atalho de outro programa ficou' (Test-Path "$mesa\Central do PC.lnk")
    Check 'nada fora da pasta foi apagado' (Test-Path "$Pasta\fora.txt")

    '6) recusas e pasta limpa'
    Check 'pasta com arquivos de outros: não mexe' ((Rodar $exe) -eq 1 -and $script:texto -like '*outros arquivos*' -and @(Get-ChildItem -LiteralPath $dest).Count -eq 1)
    Check 'desinstalar sem estar instalado' ((Rodar $exe '/desinstalar') -eq 1 -and $script:texto -like '*encontrei*')
    Remove-Item -LiteralPath "$dest\minhas notas.txt"
    [void](Rodar $exe); Check 'instalar e desinstalar não deixa nem a pasta' ((Rodar "$dest\Desinstalar.exe" '/desinstalar') -eq 0 -and -not (Test-Path -LiteralPath $dest))

    '7) escolher a pasta'
    $semdest = { param($extra) $p = Start-Process $exe -PassThru -ArgumentList "/silencioso /log `"$Pasta\log.txt`" /mesa `"$mesa`" /menu `"$menu`" /chave $chave $extra"; [void]$p.Handle; [void]$p.WaitForExit(40000); $script:texto = [IO.File]::ReadAllText("$Pasta\log.txt"); $p.ExitCode }
    foreach ($x in @("$env:ProgramFiles\CentralDoPC", '*permissão de administrador*'), @("$env:SystemRoot\Temp\x", '*pasta do Windows*'), @('C:\', '*disco inteiro*'), @("$Pasta\$('a' * 150)", '*comprido demais*'), @("$([Environment]::GetFolderPath('MyDocuments'))\CentralDoPC", '*logs e o backup*')) {
        Check "recusa $(if ($x[0].Length -gt 60) { 'caminho enorme' } else { $x[0] })" ((& $semdest "/destino `"$($x[0].TrimEnd('\') + $(if ($x[0].Length -eq 3) { '\.' }))`"") -eq 1 -and $script:texto -like $x[1])
    }
    Check 'sem escolher pasta, sugere Arquivos de Programas' ((& $semdest '') -eq 1 -and $script:texto -like "*$env:ProgramFiles\Central do PC*permissão de administrador*")
    Check 'nada mudou em Arquivos de Programas' ((& $programas) -eq $antesProgramas)

    '8) telas'
    foreach ($t in @('escuro', 'telas'), @('claro', 'telas_claro')) { $p = Start-Process $exe -PassThru -ArgumentList "/destino `"$dest`" /chave $chave /mesa `"$mesa`" /menu `"$menu`" /tema $($t[0]) /fotos `"$Pasta\$($t[1])`""; [void]$p.Handle; [void]$p.WaitForExit(30000) }
    Check 'todas abrem nos dois temas' (@(Get-ChildItem "$Pasta\telas", "$Pasta\telas_claro" -Filter *.png).Count -eq 22)
}
finally { if ($p -and -not $p.HasExited) { $p.Kill() }; Remove-Item "HKCU:\$chave" -Recurse -Force -ErrorAction SilentlyContinue }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
