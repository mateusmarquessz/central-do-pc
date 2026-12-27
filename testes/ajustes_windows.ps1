param([string]$App, [string]$Pasta)
# Testa o motor de aplicar/desfazer em chaves descartáveis (HKCU:\Software\OtimizadorTeste) e com UAC/ponto de restauração simulados.
$src = [IO.File]::ReadAllText($App, [Text.Encoding]::UTF8).Replace('$PSScriptRoot', "'$(Split-Path $App)'")
$corpo = $src.Substring($src.IndexOf('$ErrorActionPreference'))
$corpo = $corpo.Substring(0, $corpo.IndexOf('#  Ponto de entrada'))
$Autoteste = $Pasta; $ArquivoTarefa = ''
. ([scriptblock]::Create($corpo))
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$ErrorActionPreference = 'Stop'
$script:CaminhoScript = $App
$script:ok = 0; $script:ruim = 0
function Check($nome, $cond) { if ($cond) { $script:ok++; "  ok    $nome" } else { $script:ruim++; "  FALHA $nome" } }

# --- simulações ---
$script:msgs = @()
function Show-Mensagem([string]$Texto, [string]$Icone, [string]$Botoes) { $script:msgs += $Texto; 'Yes' }
function Update-Tudo { }
function Set-Ocupado([bool]$Ocupado, [string]$Texto) { }
function Test-Administrador { $true }
function Start-Sleep { }
$script:pontoOk = $true
function New-PontoRestauracao { [pscustomobject]@{ Ok = $script:pontoOk; Mensagem = 'ponto simulado' } }
function Show-PerguntaTopo { 'No' }
Initialize-App

$raiz = 'HKCU:\Software\OtimizadorTeste67'
$tarefaNome = 'OtimizadorTeste'
try {
    [void](New-Item $raiz -Force)
    $k = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Software\OtimizadorTeste67')
    $k.SetValue('Num', 7, 'DWord'); $k.SetValue('Txt', '400', 'String'); $k.SetValue('Exp', '%TEMP%\x', 'ExpandString')
    $k.SetValue('Bin', [byte[]](2, 0, 0, 0), 'Binary'); $k.SetValue('Adm', 5, 'DWord'); $k.Close()
    $catReal = $script:Catalogo
    $acoes = @((New-AcaoReg $raiz 'Num' 0), (New-AcaoReg $raiz 'Txt' '100' 'String'), (New-AcaoReg $raiz 'Exp' 'y' 'ExpandString'), (New-AcaoReg $raiz 'Novo' 1), (New-AcaoReg "$raiz\Sub" 'Novo' 1), (New-AcaoReg $raiz 'Bin' '03000000' 'Binary'))
    $adm = New-AcaoReg $raiz 'Adm' 0
    $admNovo = New-AcaoReg $raiz 'AdmNovo' 1
    $script:Catalogo = @($catReal) + [pscustomobject]@{ Id = 't'; Nome = 'Teste'; Acoes = @($acoes) + $adm + $admNovo }
    function Foto { (($acoes + $adm + $admNovo) | ForEach-Object { $e = Get-EstadoAcao $_; "$($_.Nome)=$($e.Existe)/$($e.Valor)/$(if ($e.Existe) { $e.Tipo })" }) -join ';' }
    function Ops($as) { @($as | ForEach-Object { New-Operacao (Get-ChaveAcao $_) 'Teste' (Get-EstadoDesejado $_) }) }
    $antes = Foto

    '6) inicialização, tarefa agendada e energia'
    $ini = 'reg|HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run|OtimizadorTeste [x]*'
    Start-Operacoes @(New-Operacao $ini 'Inicialização: teste' (Get-EstadoDesejado (Resolve-Acao $ini))) 'aplicar'
    Check 'programa desativado' (-not (Test-InicioAtivo (Get-EstadoAcao (Resolve-Acao $ini))))
    Invoke-Desfazer $true
    Check 'programa reativado' (Test-InicioAtivo (Get-EstadoAcao (Resolve-Acao $ini)))
    [void](cmd.exe /c 'schtasks /create /tn OtimizadorTeste /tr notepad.exe /sc ONCE /st 23:59 /f >nul 2>&1')
    if ($LASTEXITCODE -eq 0) {
        $t = New-AcaoTarefa '\' $tarefaNome
        Set-EstadoAcao $t (Get-EstadoDesejado $t); Check 'tarefa desativada' ((Get-EstadoAcao $t).Valor -eq 'desativada')
        Set-EstadoAcao $t (New-Estado $true 'ativada' 'Tarefa'); Check 'tarefa reativada' ((Get-EstadoAcao $t).Valor -eq 'ativada')
    } else { '  (o Windows não deixou criar tarefa de teste sem administrador)' }
    $en = New-AcaoEnergia '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
    $e = Get-EstadoAcao $en; Set-EstadoAcao $en $e
    Check "energia: regravar o plano atual mantém ($($e.Valor))" ((Get-EstadoAcao $en).Valor -eq $e.Valor)

    '7) serviço: comando enviado ao Windows (simulado)'
    function sc.exe { $script:sc = $args -join '|'; $global:LASTEXITCODE = 0 }
    function Stop-Service { $script:parou = $true }
    Set-EstadoAcao (New-AcaoServico 'DiagTrack') (New-Estado $true 'disabled' 'Servico')
    Check "comando certo ($($script:sc))" ($script:sc -eq 'config|DiagTrack|start=|disabled' -and $script:parou)
    Check 'leitura do serviço real' ((Get-EstadoAcao (New-AcaoServico 'DiagTrack')).Valor -in 'auto', 'delayed-auto', 'demand', 'disabled')
}
finally {
    Remove-Item $raiz -Recurse -Force -ErrorAction SilentlyContinue
    $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run', $true)
    if ($k) { $k.DeleteValue('OtimizadorTeste [x]*', $false); $k.Close() }
    [void](cmd.exe /c 'schtasks /delete /tn OtimizadorTeste /f >nul 2>&1')
}
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
