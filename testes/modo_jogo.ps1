param([string]$App, [string]$Pasta)
# Testa o Modo Jogo só com programas de mentira criados aqui. Nenhum programa do usuário entra nos alvos.
$src = [IO.File]::ReadAllText($App, [Text.Encoding]::UTF8).Replace('$PSScriptRoot', "'$(Split-Path $App)'")
$corpo = $src.Substring($src.IndexOf('$ErrorActionPreference'))
$corpo = $corpo.Substring(0, $corpo.IndexOf('#  Ponto de entrada'))
$Autoteste = $Pasta; $ArquivoTarefa = ''
. ([scriptblock]::Create($corpo))
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$script:CaminhoScript = $App
$script:ok = 0; $script:ruim = 0
function Check($nome, $cond) { if ($cond) { $script:ok++; "  ok    $nome" } else { $script:ruim++; "  FALHA $nome" } }
$script:msgs = @(); $script:resposta = 'Yes'
function Show-Mensagem([string]$Texto, [string]$Icone, [string]$Botoes) { $script:msgs += $Texto; $script:resposta }

# Programa de mentira: "educado" fecha no X; "teimoso" ignora o X (como quem vai para a bandeja ou pergunta se quer salvar).
$cs = 'using System;using System.Windows.Forms;using System.Reflection;[assembly:AssemblyTitle("NOME")]
class P{[STAThread]static void Main(string[] a){var m=new byte[45000000];for(int i=0;i<m.Length;i+=4096)m[i]=1;var f=new Form{Text="NOME",StartPosition=FormStartPosition.Manual,Left=-20000,Top=-20000,Opacity=0};
f.FormClosing+=(s,e)=>{System.IO.File.AppendAllText(Application.ExecutablePath+".log","x");bool teimoso=TEIMOSO;if(teimoso&&e.CloseReason==CloseReason.UserClosing)e.Cancel=true;};var t=new Timer{Interval=70000};t.Tick+=(s,e)=>Environment.Exit(0);t.Start();Application.Run(f);GC.KeepAlive(m);}}'
$exes = @{}
foreach ($x in @('Educado', 'false'), @('Teimoso', 'true'), @('Discord', 'true'), @('Intocado', 'false')) {
    # O "Intocado" mora numa pasta chamada Spotify, para provar que o nome da pasta não engana a regra.
    $d = Join-Path $Pasta "apps\$(if ($x[0] -eq 'Intocado') { 'Spotify' } else { $x[0] })"; [void](New-Item -ItemType Directory -Force $d); $exes[$x[0]] = "$d\$($x[0]).exe"
    Add-Type -TypeDefinition $cs.Replace('NOME', "Falso $($x[0])").Replace('TEIMOSO', $x[1]) -ReferencedAssemblies System.Windows.Forms -OutputAssembly $exes[$x[0]] -OutputType WindowsApplication
}
function Vivo($n) { @(Get-Process -Name $n -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exes[$n] }).Count -gt 0 }
function Esperar { $f = (Get-Date).AddSeconds(25); while ($script:Tarefas.Count -and (Get-Date) -lt $f) { [System.Windows.Forms.Application]::DoEvents(); foreach ($t in @($script:Tarefas)) { if ($t.Handle.IsCompleted) { $script:Tarefas.Remove($t); $s = @($t.PS.EndInvoke($t.Handle)); $t.PS.Dispose(); $script:Ocupado = $false; & $t.AoTerminar $s $null } }; Start-Sleep -Milliseconds 50 } }
try {
    foreach ($e in $exes.Values) { Start-Process $e }
    Start-Sleep -Milliseconds 2500
    Initialize-App
    New-JanelaPrincipal; $script:UI.Form.CreateControl()
    Start-ListaJogo; Esperar
    # Trava de segurança do teste: só deixa na lista os programas de mentira.
    $todos = $script:AbertosJogo
    $script:AbertosJogo = @($todos | Where-Object { $_.Principal -like "$Pasta\apps\*" })
    Update-GradeJogo
    '1) lista'
    Check 'achou os 4 de mentira' ($script:AbertosJogo.Count -eq 4)
    Check 'Discord pode ser forçado, os outros não' ((@($script:AbertosJogo | Where-Object Forcar).Nome -join ',') -eq 'Discord')
    Check 'nada de Windows, jogo, anti-cheat ou driver' (@($todos | Where-Object { $_.Principal -match '\\Windows\\|steamapps|Vanguard|EasyAnti|NVIDIA|powershell' }).Count -eq 0)
    Check 'nada vem marcado na primeira vez' (@(Get-Marcadas $script:UI.GradeJogo).Count -eq 0)

    '2) confirmar'
    Invoke-ModoJogo
    Check 'sem marcar nada, só avisa' ($script:msgs[-1] -like 'Marque pelo menos*' -and $script:Tarefas.Count -eq 0)
    foreach ($r in $script:UI.GradeJogo.Rows) { if ($r.Tag.Nome -notlike '*Intocado*') { $r.Cells[0].Value = $true } }
    $script:resposta = 'No'; Invoke-ModoJogo
    Check 'responder Não não fecha nada' ($script:Tarefas.Count -eq 0 -and (Vivo 'Educado') -and (Vivo 'Discord'))
    Import-ModoJogo
    Check 'escolhas lembradas em arquivo' ($script:Jogo.Escolhas.Count -eq 3 -and $script:Jogo.Fechados.Count -eq 0)

    '3) ligar'
    $script:resposta = 'Yes'
    Invoke-ModoJogo
    Check 'anotou antes de fechar' (([IO.File]::ReadAllText($script:ArquivoJogo) | ConvertFrom-Json).Fechados.Count -eq 3)
    Esperar
    Check 'educado fechou pelo X' (-not (Vivo 'Educado') -and (Test-Path "$($exes.Educado).log"))
    Check 'Discord falso foi encerrado' (-not (Vivo 'Discord'))
    Check 'teimoso continua aberto (nada forçado)' (Vivo 'Teimoso')
    Check 'pediu só uma vez ao teimoso' ([IO.File]::ReadAllText("$($exes.Teimoso).log") -eq 'x')
    Check 'o não marcado continua aberto' (Vivo 'Intocado')
    Check 'avisou quem ficou aberto' ($script:msgs[-1] -like '*Continuam abertos*Teimoso*')
    Import-ModoJogo
    Check 'guardou só os 2 que fecharam' ((@($script:Jogo.Fechados.Nome | Sort-Object) -join ',') -eq 'Discord,Falso Educado')
    Check 'menu mostra ligado' ($script:UI.NavJogo.Text -eq 'Modo Jogo (ligado)')

    '4) reabrir'
    Invoke-ReabrirJogo; Esperar; Start-Sleep -Milliseconds 800
    Check 'os 2 voltaram' ((Vivo 'Educado') -and (Vivo 'Discord'))
    Check 'não abriu em dobro o que já estava aberto' (@(Get-Process Intocado).Count -eq 1 -and @(Get-Process Teimoso).Count -eq 1)
    Import-ModoJogo
    Check 'modo desligado e escolhas mantidas' ($script:Jogo.Fechados.Count -eq 0 -and $script:Jogo.Escolhas.Count -eq 3 -and $script:UI.NavJogo.Text -eq 'Modo Jogo')
    Invoke-ReabrirJogo
    Check 'reabrir sem nada fechado só avisa' ($script:msgs[-1] -like '*não fechou nenhum*')

    '5) programa que sumiu'
    $script:Jogo.Fechados = @([pscustomobject]@{ Id = 'x'; Nome = 'Sumido'; Exe = "$Pasta\naoexiste.exe"; Args = ''; Aumid = '' }); $script:Jogo.Desde = (Get-Date).ToString('s')
    Invoke-ReabrirJogo; Esperar
    Check 'avisa em vez de travar' ($script:msgs[-1] -like '*Sumido*menu Iniciar*')

    '6) número de processo reaproveitado'
    . ([scriptblock]::Create($script:CodigoJogo.ToString()))
    $falso = [pscustomobject]@{ Processos = @([pscustomobject]@{ Id = $PID; Exe = $exes.Discord }) }
    Check 'não mexe em outro programa com o mesmo número' (@(Get-Vivos $falso).Count -eq 0)
}
finally { foreach ($n in $exes.Keys) { Get-Process -Name $n -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exes[$n] } | Stop-Process -Force } }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
