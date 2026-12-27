param([string]$App, [string]$Pasta, [string]$Tema = 'Escuro')
# Aviso de versão nova contra uma pasta de mentira neste PC. Não vai à internet nem abre instalador.
$src = [IO.File]::ReadAllText($App, [Text.Encoding]::UTF8).Replace('$PSScriptRoot', "'$(Split-Path $App)'")
$corpo = $src.Substring($src.IndexOf('$ErrorActionPreference'))
$corpo = $corpo.Substring(0, $corpo.IndexOf('#  Ponto de entrada'))
$Autoteste = $Pasta; $ArquivoTarefa = ''
. ([scriptblock]::Create($corpo))
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$script:ok = 0; $script:ruim = 0
function Check($nome, $cond) { if ($cond) { $script:ok++; "  ok    $nome" } else { $script:ruim++; "  FALHA $nome" } }
function Show-Mensagem([string]$Texto) { $script:msg = $Texto; 'OK' }
function Start-Analise { }
function Esperar { $lim = (Get-Date).AddSeconds(40); while ($script:Tarefas.Count -and (Get-Date) -lt $lim) { [System.Windows.Forms.Application]::DoEvents(); foreach ($t in @($script:Tarefas)) { if ($t.Handle.IsCompleted) { $script:Tarefas.Remove($t); $s = $null; $erro = $null; try { $s = @($t.PS.EndInvoke($t.Handle)) } catch { $erro = $_.Exception.InnerException.Message }; $t.PS.Dispose(); Set-Ocupado $false 'Pronto.'; & $t.AoTerminar $s $erro } }; Start-Sleep -Milliseconds 30 } }
function Foto($n) { [System.Windows.Forms.Application]::DoEvents(); $f.Refresh(); $b = [CentralDoPC.Tema]::Foto($f); $b.Save("$Pasta\$n.png"); $b.Dispose() }
Initialize-App
New-JanelaPrincipal; $f = $script:UI.Form; $f.Show()
$script:UI.Relogio.Interval = 2147483647   # quem conclui os trabalhos é o Esperar
$ui = $script:UI
$loja = Join-Path $Pasta 'loja'; [void](New-Item -ItemType Directory -Force $loja); $script:UrlAtualizacao = ([uri]$loja).AbsoluteUri
$exe = Join-Path $loja 'Instalar Central do PC.exe'; [IO.File]::WriteAllText($exe, 'instalador de mentira'); $sha = (Get-FileHash $exe -Algorithm SHA256).Hash
$publicar = { param($v, $h = $sha) [IO.File]::WriteAllText("$loja\versao.json", ([ordered]@{ Versao = $v; Sha256 = $h; Novidades = @('Coisa nova', 'Outra ação') } | ConvertTo-Json), (New-Object Text.UTF8Encoding($false))) }
function Buscar([switch]$Avisar) { Start-BuscaVersao -Avisar:$Avisar; $lim = (Get-Date).AddSeconds(15); while ($script:BuscaVersao -and (Get-Date) -lt $lim) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 20 } }
$script:abriu = @(); function Start-Process { $script:abriu += $args[0] }
$lim = (Get-Date).AddSeconds(15); while ($script:BuscaVersao -and (Get-Date) -lt $lim) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 20 }
$script:VersaoNova = $null; $ui.FaixaVersao.Visible = $false
try {
    '1) entender a resposta'
    $j = { param($v, $h = $sha) "{`"Versao`":`"$v`",`"Sha256`":`"$h`",`"Novidades`":[`"x`"]}" }; $real = $script:VersaoApp; $script:VersaoApp = '3.9'
    Check '3.10 é mais nova que 3.9' ((Read-VersaoNova (& $j '3.10')).Versao -eq '3.10')
    Check 'igual ou antiga: nada' (-not (Read-VersaoNova (& $j '3.9')) -and -not (Read-VersaoNova (& $j '3.2')))
    Check 'resposta sem sentido: nada' (-not (Read-VersaoNova '<html>') -and -not (Read-VersaoNova '') -and -not (Read-VersaoNova (& $j '9.9; calc')) -and -not (Read-VersaoNova (& $j '9.9' 'abc')))
    $script:VersaoApp = $real

    '2) avisar'
    & $publicar $real; Buscar; Check 'sem versão nova, a faixa não aparece' (-not $ui.FaixaVersao.Visible)
    Buscar -Avisar; Check 'procurando pelo botão, diz que já tem a mais nova' ($script:msg -like '*mais nova*')
    & $publicar '99.1'; Buscar; Foto 'faixa'
    Check 'com versão nova, a faixa aparece' ($ui.FaixaVersao.Visible -and $ui.TextoVersao.Text -like '*99.1*' -and $script:VersaoNova.Novidades[1] -eq 'Outra ação')
    $f.Size = $f.MinimumSize; Foto 'faixa_mini'

    '3) atualizar'
    $script:pergunta = ''; function Show-Mensagem([string]$Texto) { $script:pergunta = $Texto; 'No' }
    Invoke-Atualizar; Check 'mostra as novidades; sem confirmar, não baixa' ($script:pergunta -like '*Outra ação*' -and -not $script:Tarefas.Count -and -not $script:abriu)
    function Show-Mensagem([string]$Texto) { $script:pergunta = $Texto; 'Yes' }
    [IO.File]::WriteAllText($exe, 'arquivo trocado'); Invoke-Atualizar; Esperar
    Check 'arquivo diferente do publicado: não abre e apaga' ($script:pergunta -like '*não é igual*' -and -not $script:abriu -and -not (Get-ChildItem "$Pasta\Temp" -Filter *.exe))
    [IO.File]::WriteAllText($exe, 'instalador de mentira'); $script:fechou = $false; $f.Add_FormClosed({ $script:fechou = $true }); Invoke-Atualizar; Esperar
    Check 'arquivo certo: abre o instalador e fecha o app' ($script:abriu.Count -eq 1 -and $script:abriu[0] -like '*Instalar Central do PC 99.1.exe' -and $script:fechou)

    '4) sem internet'
    $r = $null; try { & $script:BlocoVersao "$($script:UrlAtualizacao)/nada" } catch { $r = 'falhou' }; Check 'falha vira aviso, não trava' ($r -eq 'falhou')
    $p = Split-Path $PSScriptRoot; $v = [IO.File]::ReadAllText("$p\versao.json") | ConvertFrom-Json
    Check 'o que será publicado bate com o instalador e a versão' ($v.Versao -eq $real -and $v.Sha256 -eq (Get-FileHash "$p\Instalar Central do PC.exe" -Algorithm SHA256).Hash -and $v.Novidades.Count)
}
finally { $f.Close(); $f.Dispose() }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
