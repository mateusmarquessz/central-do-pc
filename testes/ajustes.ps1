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

$raiz = 'HKCU:\Software\OtimizadorTeste'
$tarefaNome = 'OtimizadorTeste'
try {
    [void](New-Item $raiz -Force)
    $k = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Software\OtimizadorTeste')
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

    '1) aplicar e desfazer sem administrador'
    Start-Operacoes (Ops $acoes) 'aplicar'
    Check 'todas aplicadas' (@($acoes | Where-Object { -not (Test-MesmoEstado $_ (Get-EstadoAcao $_) (Get-EstadoDesejado $_)) }).Count -eq 0)
    Check 'originais guardados' ($script:Backup.Count -eq 6)
    $op = New-Operacao (Get-ChaveAcao $acoes[0]) 'Teste' (New-Estado $true 55 'DWord')
    Start-Operacoes @($op) 'aplicar'
    Check 'segunda mudança não apaga o original' (@($script:Backup | Where-Object { $_.Chave -like '*|Num' })[0].Original.Valor -eq 7)
    Import-Backup
    Check 'originais sobrevivem a fechar o app' ($script:Backup.Count -eq 6)
    Invoke-Desfazer $true
    Check 'tudo voltou exatamente ao original' ((Foto) -eq $antes)
    Check 'lista de desfazer ficou vazia' ($script:Backup.Count -eq 0)

    '2) UAC negado'
    function Test-PrecisaAdmin($Acao) { $Acao.Nome -like 'Adm*' }
    function Start-Process { throw 'cancelado' }
    Start-Operacoes (Ops ($acoes[0], $adm)) 'aplicar'
    Check 'nada mudou' ((Foto) -eq $antes)
    Check 'nada sobrou na lista de desfazer' ($script:Backup.Count -eq 0)

    '3) janela de administrador (executada aqui, com UAC e ponto de restauração simulados)'
    function Start-Process {
        param($FilePath, $Verb, [switch]$PassThru, $ArgumentList)
        $script:ModoElevado = $true; $script:LinhasElevado.Clear()
        Invoke-ModoElevado ([regex]::Match($ArgumentList, '-ArquivoTarefa "([^"]+)"').Groups[1].Value) 6>$null
        $script:ModoElevado = $false; $script:SidUsuario = $null
        [pscustomobject]@{ HasExited = $true }
    }
    Start-Operacoes (Ops ($acoes[0], $adm, $admNovo)) 'aplicar'
    Check 'admin aplicou antes; comuns esperam' ((Get-EstadoAcao $adm).Valor -eq 0 -and (Get-EstadoAcao $admNovo).Valor -eq 1 -and (Get-EstadoAcao $acoes[0]).Valor -eq 7)
    Complete-Elevado $script:Elevado
    Check 'comuns aplicados no final' ((Get-EstadoAcao $acoes[0]).Valor -eq 0)
    Import-Backup; Invoke-Desfazer $true; Complete-Elevado $script:Elevado
    Check 'desfazer com administrador devolve tudo' ((Foto) -eq $antes -and $script:Backup.Count -eq 0)

    '4) ponto de restauração falhou'
    $script:pontoOk = $false
    Start-Operacoes (Ops ($acoes[0], $adm)) 'aplicar'; Complete-Elevado $script:Elevado
    Check 'nada mudou' ((Foto) -eq $antes -and $script:Backup.Count -eq 0)
    $script:pontoOk = $true

    '4b) o Windows recusa uma mudança'
    $setReal = ${function:Set-EstadoAcao}
    function Set-EstadoAcao($Acao, $Destino) { throw (New-Object System.UnauthorizedAccessException 'Tentativa de execução de uma operação não autorizada.') }
    $script:msgs = @(); Start-Operacoes (Ops $acoes[0]) 'aplicar'
    Check 'a mensagem explica, sem termo técnico' ($script:msgs[-1] -match 'o Windows não deixou mudar' -and $script:msgs[-1] -notmatch 'SetValue|Exce')
    Check 'não manda reiniciar se nada mudou' ($script:msgs[-1] -match 'Nada foi alterado' -and $script:msgs[-1] -notmatch 'Reinicie')
    ${function:Set-EstadoAcao} = $setReal
    Check 'nada mudou nem ficou para desfazer' ((Foto) -eq $antes -and $script:Backup.Count -eq 0)

    '4c) Widgets, que o Windows só deixa mudar na tela dele'
    $w = $script:Catalogo | Where-Object { $_.Id -eq 'widgets' }; $w.Acoes = @(New-AcaoReg $raiz 'WPol' 0); $w.Conferir = New-AcaoReg $raiz 'WTela' 0
    $k = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Software\OtimizadorTeste'); $k.SetValue('WTela', 1, 'DWord')
    function Test-SoPelaTela($Item) { [bool]$Item.Protecao }
    $l = Get-LinhaOtim $w
    Check 'protegido e ligado: não dá para marcar e diz o que fazer' ($l.Situacao -eq 'Pelo Windows' -and -not $l.Aplicavel -and -not $l.Recomendado -and $l.Efeito -match 'duplo clique')
    $k.SetValue('WTela', 0, 'DWord'); $l = Get-LinhaOtim $w
    Check 'desligado na tela do Windows: já aplicado' ($l.Situacao -eq 'Já aplicado' -and -not $l.Aplicavel)
    function Test-SoPelaTela($Item) { $false }
    $l = Get-LinhaOtim $w; $k.Close()
    Check 'sem a proteção: o app aplica como antes' ($l.Situacao -eq 'Recomendado' -and $l.Aplicavel)

    '5) segurança: arquivo de tarefa adulterado'
    Check 'chave fora do catálogo é recusada' ($null -eq (Resolve-Acao 'reg|HKLM:\Software\Microsoft\Windows\CurrentVersion\Run|virus'))
    Check 'serviço fora do catálogo é recusado' ($null -eq (Resolve-Acao 'servico||WinDefend'))

}
finally {
    Remove-Item $raiz -Recurse -Force -ErrorAction SilentlyContinue
    $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run', $true)
    if ($k) { $k.DeleteValue('OtimizadorTeste [x]*', $false); $k.Close() }
    [void](cmd.exe /c 'schtasks /delete /tn OtimizadorTeste /f >nul 2>&1')
}
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
