param([string]$App, [string]$Pasta)
# Instalação de drivers com Windows Update, UAC, ponto de restauração e reinício simulados. Não instala nada.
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

$script:msgs = @(); $script:resposta = 'Yes'
function Show-Mensagem([string]$Texto, [string]$Icone, [string]$Botoes) { $script:msgs += $Texto; if ($Texto -like '*REINICIAR*') { 'No' } else { $script:resposta } }
function shutdown.exe { $script:desligou = $true }
function Set-Ocupado([bool]$Ocupado, [string]$Texto) { }
function Start-Analise { $script:reanalisou = $true }
function Test-Administrador { $true }
function Start-Sleep { }
$script:pontoOk = $true
function New-PontoRestauracao { [pscustomobject]@{ Ok = $script:pontoOk; Mensagem = 'ponto simulado' } }
function Show-PerguntaTopo { 'No' }
$idBom = '11111111-1111-1111-1111-111111111111'; $idRuim = '22222222-2222-2222-2222-222222222222'; $idSumiu = '33333333-3333-3333-3333-333333333333'
$script:instalados = @()
function New-Object {
    param([Parameter(Position = 0)]$TypeName, [Parameter(Position = 1)]$ArgumentList, $ComObject)
    if ($ComObject -eq 'Microsoft.Update.Session') {
        $s = [pscustomobject]@{ ClientApplicationID = '' }
        $s | Add-Member ScriptMethod CreateUpdateSearcher {
            $b = [pscustomobject]@{ ServerSelection = 0; Online = $false }
            $b | Add-Member ScriptMethod Search { [pscustomobject]@{ Updates = @(foreach ($i in $idBom, $idRuim) { [pscustomobject]@{ Identity = [pscustomobject]@{ UpdateID = $i }; Title = "Driver $($i[0])"; EulaAccepted = $true; IsDownloaded = $false } }) } } -PassThru
        }
        $s | Add-Member ScriptMethod CreateUpdateDownloader { [pscustomobject]@{ Updates = $null } | Add-Member ScriptMethod Download { [pscustomobject]@{ ResultCode = 2; HResult = 0 } } -PassThru }
        $s | Add-Member ScriptMethod CreateUpdateInstaller {
            [pscustomobject]@{ Updates = $null } | Add-Member ScriptMethod Install {
                $id = $this.Updates[0].Identity.UpdateID; $script:instalados += $id
                $cod = if ($id -eq $idRuim) { 4 } else { 2 }
                [pscustomobject]@{ ResultCode = $cod; RebootRequired = ($cod -eq 2) } | Add-Member ScriptMethod GetUpdateResult { param($n) [pscustomobject]@{ HResult = 0 } } -PassThru
            } -PassThru
        }
        return $s
    }
    if ($ComObject -eq 'Microsoft.Update.UpdateColl') { return , (Microsoft.PowerShell.Utility\New-Object System.Collections.ArrayList) }
    if ($ComObject) { return Microsoft.PowerShell.Utility\New-Object -ComObject $ComObject }
    if ($PSBoundParameters.ContainsKey('ArgumentList')) { return , (Microsoft.PowerShell.Utility\New-Object $TypeName -ArgumentList $ArgumentList) }
    return , (Microsoft.PowerShell.Utility\New-Object $TypeName)
}
Initialize-App
function Item($id, $disp) { [pscustomobject]@{ UpdateID = $id; Titulo = "T $disp"; Dispositivo = $disp; DeviceID = "DEV\$disp"; VersaoInstalada = '1.0'; VersaoNova = '2.0' } }
$itens = @((Item $idBom 'Bom'), (Item $idRuim 'Ruim'), (Item $idSumiu 'Sumiu'))
$script:AtualizacoesWU = $itens

'A) UAC negado'
function Start-Process { throw 'cancelado' }
Start-Instalacao $itens
Check 'nada instalado e aviso mostrado' ($script:instalados.Count -eq 0 -and $script:msgs[-1] -like '*Nada foi instalado*' -and -not $script:Elevado)

function Start-Process {
    param($FilePath, $Verb, [switch]$PassThru, $ArgumentList)
    $script:ModoElevado = $true; $script:LinhasElevado.Clear()
    Invoke-ModoElevado ([regex]::Match($ArgumentList, '-ArquivoTarefa "([^"]+)"').Groups[1].Value) 6>$null
    $script:ModoElevado = $false; $script:SidUsuario = $null
    [pscustomobject]@{ HasExited = $true }
}
'B) ponto de restauração falhou'
$script:pontoOk = $false
function Update-Tudo { }
Start-Instalacao $itens; Complete-Elevado $script:Elevado
Check 'nada instalado' ($script:instalados.Count -eq 0 -and $script:Instalacoes.Count -eq 0)
$script:pontoOk = $true

'C) um dá certo, um falha, um sumiu do Windows Update'
Start-Instalacao $itens; Complete-Elevado $script:Elevado
Check 'tentou só os dois que existem' (($script:instalados -join ',') -eq "$idBom,$idRuim")
Check 'resultado certo de cada um' ((@($script:Instalacoes | ForEach-Object { [int]$_.Sucesso }) -join '') -eq '100')
Check 'só o instalado sai da lista de ofertas' ((@($script:AtualizacoesWU.Dispositivo) -join ',') -eq 'Ruim,Sumiu')
Check 'dispositivo marcado como atualizado' ($script:IdsAtualizados['DEV\Bom'] -and -not $script:IdsAtualizados['DEV\Ruim'])
Check 'perguntou do reinício e respeitou o Não' (@($script:msgs | Where-Object { $_ -like '*REINICIAR*' }).Count -eq 1 -and -not $script:desligou)
Check 'analisou de novo no final' $script:reanalisou

'D) confirmação do usuário'
New-JanelaPrincipal
$script:instalados = @(); $script:resposta = 'No'
$linha = $itens[0].PSObject.Copy()
foreach ($p in @{ Categoria = 'x'; Status = 's'; Nivel = 'Desatualizado'; Fonte = 'Windows Update'; Instalavel = $true; DataInstalada = $null; DataNova = $null; Tamanho = ''; TamanhoMB = 0 }.GetEnumerator()) { if (-not $linha.PSObject.Properties[$p.Key]) { $linha | Add-Member $p.Key $p.Value } }
$script:LinhasComparacao = @($linha)
$script:WUVerificado = $true
Install-Todas
Check 'responder Não em "todos" não instala' ($script:instalados.Count -eq 0)
$g = $script:UI.GradeComparacao; $i = $g.Rows.Add(); $g.Rows[$i].Tag = $linha; $g.Rows[$i].Cells[0].Value = $true
$n = $script:msgs.Count
Install-Selecionadas
Check 'responder Não em "marcados" não instala' ($script:instalados.Count -eq 0 -and $script:msgs.Count -gt $n)
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
