# Roda os testes juntos e mostra o resultado. Os do instalador vão depois, porque clicam em janelas com tempo marcado, e os do Monitor e da RAM vão sozinhos no fim, porque um compara o uso do processador e o outro ocupa memória. Não muda nada no PC: usa pastas, programas e chaves de mentira.
#   powershell -ExecutionPolicy Bypass -File testes\rodar.ps1
param([string]$App = (Join-Path (Split-Path $PSScriptRoot) 'CentralDoPC.ps1'), [string]$Pasta = (Join-Path $env:TEMP "CentralDoPC_testes_$(Get-Date -Format 'yyyyMMdd_HHmmss')"))
$App = [System.IO.Path]::GetFullPath($App)
$ps = Join-Path $PSHOME 'powershell.exe'
function Start-Teste($Nome, $Argumentos) {
    $d = Join-Path $Pasta $Nome; [void](New-Item -ItemType Directory -Force -Path $d)
    $p = Start-Process $ps -PassThru -WindowStyle Hidden -RedirectStandardOutput "$d\saida.txt" -RedirectStandardError "$d\erro.txt" -ArgumentList "-NoProfile -STA -ExecutionPolicy Bypass $Argumentos"
    [void]$p.Handle   # sem isto o código de saída se perde
    [pscustomobject]@{ Nome = $Nome; Pasta = $d; P = $p }
}
$lista = @(foreach ($f in Get-ChildItem $PSScriptRoot -Filter *.ps1 | Where-Object { $_.Name -notin 'rodar.ps1', 'monitor.ps1', 'ram.ps1', 'instalador.ps1', 'instalador_janela.ps1' }) { Start-Teste $f.BaseName "-File `"$($f.FullName)`" `"$App`" `"$(Join-Path $Pasta $f.BaseName)`"" })
$lista += Start-Teste 'autoteste' "-File `"$App`" -Autoteste `"$(Join-Path $Pasta 'autoteste')`""
$lista += 'instalador', 'monitor', 'ram'; $ruim = 0; $fim = (Get-Date).AddSeconds(150)
$novo = { param($n) Start-Teste $n "-File `"$PSScriptRoot\$n.ps1`" `"$App`" `"$(Join-Path $Pasta $n)`"" }
foreach ($t in $lista | ForEach-Object { if ($_ -eq 'instalador') { $_; 'instalador_janela' } else { $_ } }) {
    if ($t -eq 'instalador') { $janela = & $novo 'instalador_janela'; $t = & $novo $t; $fim = (Get-Date).AddSeconds(120) }
    elseif ($t -eq 'instalador_janela') { $t = $janela }
    elseif ($t -in 'monitor', 'ram') { $t = & $novo $t; $fim = (Get-Date).AddSeconds(90) }
    if (-not $t.P.WaitForExit([int][math]::Max(1, ($fim - (Get-Date)).TotalMilliseconds))) { $t.P.Kill(); "FALHOU  $($t.Nome): demorou demais"; $ruim++; continue }
    $linhas = @(Get-Content "$($t.Pasta)\saida.txt" -Encoding Default) + @(Get-Content "$($t.Pasta)\erro.txt" -Encoding Default)
    if ($t.Nome -eq 'autoteste') { $linhas = @(Get-ChildItem "$($t.Pasta)\Logs" | Get-Content -Encoding UTF8) }
    $bom = if ($t.Nome -eq 'autoteste') { ($linhas -match 'Autoteste conclu') -and -not ($linhas -match '\[ERRO\]') } else { $t.P.ExitCode -eq 0 -and ($linhas -match '^RESULTADO') }
    "$(if ($bom) { 'ok      ' } else { 'FALHOU  '; $ruim++ })$($t.Nome) $($linhas -match '^RESULTADO')"
    if (-not $bom) { $linhas | Where-Object { $_ -match 'FALHA |\[ERRO\]|Exce|CategoryInfo|char:' } }
}
"Capturas de tela e detalhes: $Pasta"
exit $ruim
