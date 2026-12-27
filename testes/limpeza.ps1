param([string]$App, [string]$Pasta, [string]$Tema = 'Escuro')
# Limpeza com pastas de usuário de mentira: o app acha que o AppData é a pasta do teste. A Lixeira verdadeira nunca é esvaziada.
$src = [IO.File]::ReadAllText($App, [Text.Encoding]::UTF8).Replace('$PSScriptRoot', "'$(Split-Path $App)'")
$corpo = $src.Substring($src.IndexOf('$ErrorActionPreference'))
$corpo = $corpo.Substring(0, $corpo.IndexOf('#  Ponto de entrada'))
$Autoteste = $Pasta; $ArquivoTarefa = ''
. ([scriptblock]::Create($corpo))
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$script:ok = 0; $script:ruim = 0
function Check($nome, $cond) { if ($cond) { $script:ok++; "  ok    $nome" } else { $script:ruim++; "  FALHA $nome" } }
$script:msgs = @(); $script:resposta = 'Yes'
function Show-Mensagem([string]$Texto, [string]$Icone, [string]$Botoes) { $script:msgs += $Texto; $script:resposta }
function Start-Analise { }

# Trava do teste: troca o comando que esvazia a Lixeira por um contador.
$real = 'return SHEmptyRecycleBin(IntPtr.Zero, null, 7) == 0;'
if (-not $script:CodigoLimpador.Contains($real)) { throw 'A trava da Lixeira não encaixou; teste cancelado.' }
$script:CodigoLimpador = $script:CodigoLimpador.Replace($real, 'Esvaziou++; return true;').Replace('public static bool EsvaziarLixeira', 'public static int Esvaziou; public static bool EsvaziarLixeira')
Initialize-Limpador
$raiz = Join-Path $Pasta 'usuario'; $l = "$raiz\AppData\Local"; $r = "$raiz\AppData\Roaming"
$real1 = $env:LOCALAPPDATA; $real2 = $env:APPDATA; $real3 = $env:USERPROFILE
$env:LOCALAPPDATA = $l; $env:APPDATA = $r; $env:USERPROFILE = $raiz
function Arq($caminho, [double]$mb, [int]$dias, [int]$criado = -1) {
    [void][IO.Directory]::CreateDirectory((Split-Path $caminho)); [IO.File]::WriteAllBytes($caminho, (New-Object byte[] ([int]($mb * 1MB))))
    [IO.File]::SetLastWriteTime($caminho, (Get-Date).AddDays(-$dias)); [IO.File]::SetCreationTime($caminho, (Get-Date).AddDays(-$(if ($criado -ge 0) { $criado } else { $dias })))
}
Arq "$l\Temp\velho.tmp" 3 400; Arq "$l\Temp\hoje.tmp" 1 0; Arq "$l\Temp\baixado_hoje.tmp" 1 400 0; Arq "$l\Temp\sub\dentro.tmp" 2 400; Arq "$l\Temp\preso.tmp" 1 400
[IO.Directory]::SetLastWriteTime("$l\Temp\sub", (Get-Date).AddDays(-400)); [IO.Directory]::SetCreationTime("$l\Temp\sub", (Get-Date).AddDays(-400))
Arq "$raiz\Fotos\foto.jpg" 5 400; [void](cmd.exe /c mklink /J "$l\Temp\atalho" "$raiz\Fotos")
Arq "$l\CrashDumps\jogo.dmp" 4 2
Arq "$l\NVIDIA\DXCache\a.bin" 9 1
Arq "$l\BraveSoftware\Brave-Browser\User Data\Default\Cache\Cache_Data\f_1" 6 1; Arq "$l\BraveSoftware\Brave-Browser\User Data\Profile 2\Code Cache\js\b" 2 1
foreach ($x in 'Login Data', 'History', 'Network\Cookies', 'Bookmarks') { Arq "$l\BraveSoftware\Brave-Browser\User Data\Default\$x" 0.1 400 }
Arq "$l\BraveSoftware\Brave-Browser\User Data\Outra\Cache\x" 1 400   # não é perfil: fica
Arq "$raiz\Downloads\instalador.exe" 7 400; Arq "$raiz\Documents\trabalho.docx" 1 400
$trava = [IO.File]::Open("$l\Temp\preso.tmp", 'Open', 'Read', 'Read')
# Navegador de mentira, para o caso "aberto agora".
$exe = "$Pasta\brave.exe"
Add-Type -TypeDefinition 'class P{static void Main(){System.Threading.Thread.Sleep(60000);}}' -OutputAssembly $exe -OutputType WindowsApplication
$falso = $null
Initialize-App
New-JanelaPrincipal; $f = $script:UI.Form; $f.Show()
$script:UI.Abas.SelectedTab = $script:UI.AbaLimpeza
function Esperar { $lim = (Get-Date).AddSeconds(60); while ($script:Tarefas.Count -and (Get-Date) -lt $lim) { [System.Windows.Forms.Application]::DoEvents(); foreach ($t in @($script:Tarefas)) { if ($t.Handle.IsCompleted) { $script:Tarefas.Remove($t); $s = @($t.PS.EndInvoke($t.Handle)); $t.PS.Dispose(); $script:Ocupado = $false; Set-Ocupado $false 'Pronto.'; & $t.AoTerminar $s $null } }; Start-Sleep -Milliseconds 30 } }
$script:UI.Relogio.Interval = 2147483647   # quem conclui os trabalhos é o Esperar
function Foto($n) { [System.Windows.Forms.Application]::DoEvents(); $f.Refresh(); [System.Windows.Forms.Application]::DoEvents(); $b = [CentralDoPC.Tema]::Foto($f); $b.Save("$Pasta\$n.png"); $b.Dispose() }
function Linha($id) { $script:UI.GradeLimpeza.Rows | Where-Object { $_.Tag.Id -eq $id } }
function MB($id) { [math]::Round((Linha $id).Tag.Bytes / 1MB, 1) }
try {
    '1) medir'
    Start-ListaLimpeza; Esperar
    Check 'temporários: só os velhos, sem seguir o atalho' ((MB 'temp') -eq 6 -and (Linha 'temp').Tag.Arquivos -eq 3)
    Check 'navegador: só o cache dos perfis' ((MB 'brave') -eq 8)
    Check 'travamentos e vídeo' ((MB 'erros') -eq 4 -and (MB 'video') -eq 9)
    Check 'programa que não existe não aparece' (-not (Linha 'firefox'))
    Check 'só vem marcado o que não tem efeito' ((@(Get-Marcadas $script:UI.GradeLimpeza | ForEach-Object Id | Sort-Object) -join ',') -eq 'erros,temp')
    Check 'medir não apagou nada' ((Test-Path "$l\Temp\velho.tmp") -and (Test-Path "$l\CrashDumps\jogo.dmp"))
    Foto 'lista'

    '2) confirmar'
    $script:resposta = 'No'; Invoke-Limpeza
    Check 'Não cancela, e a pergunta diz quanto e que é de vez' ($script:Tarefas.Count -eq 0 -and $script:msgs[-1] -like 'Apagar 10 MB de vez*Arquivos temporários*tela Desfazer não traz*')
    foreach ($x in $script:UI.GradeLimpeza.Rows) { if ($x.Cells[0].Value -is [bool]) { $x.Cells[0].Value = $false } }
    Check 'o total acompanha as marcas' ($script:UI.ResumoLimpeza.Text -like 'Marcado: 0 MB,*')
    Invoke-Limpeza; Check 'nada marcado só avisa' ($script:msgs[-1] -like 'Marque pelo menos*')

    '3) navegador aberto'
    $falso = Start-Process $exe -PassThru; Start-Sleep -Milliseconds 500
    foreach ($id in 'temp', 'erros', 'brave') { (Linha $id).Cells[0].Value = $true }
    $script:resposta = 'Yes'; Invoke-Limpeza; Esperar
    Check 'abriu depois de medir: não mexe e avisa' ((Test-Path "$l\BraveSoftware\Brave-Browser\User Data\Default\Cache\Cache_Data\f_1") -and ($script:msgs[-1] -like '*Cache do Brave: o programa foi aberto*'))
    Check 'aparece como aberto e não dá para marcar' ((Linha 'brave').Cells['Sit'].Value -eq 'Aberto agora' -and (Linha 'brave').Cells[0].ReadOnly)

    '4) o que saiu e o que ficou'
    Check 'temporários velhos saíram' (-not (Test-Path "$l\Temp\velho.tmp") -and -not (Test-Path "$l\Temp\sub"))
    Check 'de hoje, baixado hoje e em uso ficaram' ((Test-Path "$l\Temp\hoje.tmp") -and (Test-Path "$l\Temp\baixado_hoje.tmp") -and (Test-Path "$l\Temp\preso.tmp"))
    Check 'a foto do outro lado do atalho ficou' ((Test-Path "$raiz\Fotos\foto.jpg") -and (Test-Path "$l\Temp\atalho"))
    Check 'relatórios de erro saíram, a pasta ficou' (-not (Test-Path "$l\CrashDumps\jogo.dmp") -and (Test-Path "$l\CrashDumps"))
    Check 'não marcado ficou' (Test-Path "$l\NVIDIA\DXCache\a.bin")
    Check 'conta certa: 9 MB e 1 em uso' ($script:msgs[-1] -like 'Pronto: 9 MB*1 arquivo estava em uso*')

    '5) navegador fechado e Lixeira'
    $falso.Kill(); $falso.WaitForExit(); $falso = $null
    Start-ListaLimpeza; Esperar
    (Linha 'brave').Cells[0].Value = $true; Invoke-Limpeza; Esperar
    $ud = "$l\BraveSoftware\Brave-Browser\User Data"
    Check 'cache dos dois perfis saiu' (-not (Get-ChildItem "$ud\Default\Cache", "$ud\Profile 2\Code Cache" -Recurse -File))
    Check 'senhas, histórico, cookies e favoritos ficaram' (@('Login Data', 'History', 'Network\Cookies', 'Bookmarks' | Where-Object { Test-Path "$ud\Default\$_" }).Count -eq 4 -and (Test-Path "$ud\Outra\Cache\x"))
    Check 'documentos e downloads intactos' ((Test-Path "$raiz\Downloads\instalador.exe") -and (Test-Path "$raiz\Documents\trabalho.docx"))
    Check 'Lixeira não foi esvaziada sem marcar' ([CentralDoPC.Limpador]::Esvaziou -eq 0)
    $x = & $script:BlocoLimpar $script:CodigoLimpeza.ToString() @('lixeira')
    Check 'Lixeira: usa o comando do Windows (simulado)' ([CentralDoPC.Limpador]::Esvaziou -eq 1 -and $x.Nome -eq 'Lixeira')
    Check 'item fora da lista não faz nada' (-not (& $script:BlocoLimpar $script:CodigoLimpeza.ToString() @('C:\', '..\..')))

    '6) o que mais ocupa: um disco de mentira'
    $d = "$Pasta\disco"; Arq "$d\Filmes\ferias\video.mp4" 3 10; Arq "$d\Filmes\solto.txt" 1 10; Arq "$d\Filmes\a\b\c\d\fundo.bin" 2 10; Arq "$d\Mods\pacote.zip" 4 10
    [void](cmd.exe /c mklink /H "$d\Mods\copia.zip" "$d\Mods\pacote.zip"); [void](cmd.exe /c mklink /J "$d\Mods\atalho" "$raiz\Fotos")
    $v = New-Object CentralDoPC.Varredura; $v.MinimoPasta = 1MB; $v.MinimoArquivo = 2MB; $v.Rodar(@($d), @("$d\Fora"))
    Check 'soma as pastas de dentro, até as fundas' ($v.Pastas["$d\Filmes"] -eq 6MB -and $v.Pastas["$d\Filmes\a\b\c\d"] -eq 2MB -and $v.Pastas["$d\Filmes\a"] -eq 2MB)
    Check 'não segue atalho de pasta' (-not $v.Pastas.ContainsKey("$d\Mods\atalho"))
    Check 'arquivo que está em duas pastas aparece uma vez' (@($v.Arquivos | Where-Object { $_.Caminho -like '*\Mods\*' }).Count -eq 1 -and $v.Arquivos[0].Lugares -eq 2)
    $c = @(Get-ConteudoEspaco $v "$d\Filmes"); Check 'dentro da pasta: do maior para o menor' (($c.Nome -join ',') -like 'ferias,a*')
    Check 'quem decide sobre cada arquivo' (((@("$raiz\Videos\x.mp4", "$raiz\Downloads\y.exe", "$raiz\Jogo\z.dll", "$l\App\k.zip", 'C:\pagefile.sys', 'D:\Filmes\w.mkv') | ForEach-Object { (Get-TipoArquivo $_)[1] }) -join ',') -eq 'Você decide,Você decide,De um programa,De um programa,Do Windows,Você decide')

    '7) no PC de verdade (só leitura)'
    $script:UI.AbasLimpeza.SelectedIndex = 1
    $env:LOCALAPPDATA = $real1; $env:APPDATA = $real2; $env:USERPROFILE = $real3
    $t0 = Get-Date; $esp = @(& $script:BlocoEspaco 1); $seg = ((Get-Date) - $t0).TotalSeconds
    "     $($esp.Count - 1) itens e $($esp[-1].Varredura.Arquivos.Count) arquivos grandes em $($seg.ToString('0')) s"
    $grande = $esp | Where-Object { $_.Tipo -eq 'Pasta' -and $_.GB -le 6 -and $_.Pasta -like "$env:ProgramFiles*" -and $_.Pasta -notlike '*Steam*' } | Select-Object -First 1
    if ($grande) { $conf = (Get-ChildItem -LiteralPath $grande.Pasta -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum / 1GB; Check 'tamanho de pasta confere com o Windows' ([math]::Abs($conf - $grande.GB) -le 0.15) }
    Complete-Espaco $esp $null
    $g = $script:UI.GradeEspaco; Check 'em ordem de tamanho' ($g.Rows.Count -lt 2 -or $g.Rows[0].Cells['GB'].Value -ge $g.Rows[1].Cells['GB'].Value)
    Foto 'espaco'
    $p = $g.Rows | Where-Object { $_.Tag.Tipo -eq 'Pasta' -and $esp[-1].Varredura.Filhas($_.Tag.Pasta).Count } | Select-Object -First 1
    if ($p) {
        $antes = $g.Rows.Count; $dentro = $p.Tag.Pasta; $gb = $p.Tag.GB; $g.CurrentCell = $p.Cells[0]; Enter-Espaco
        Check 'duplo clique entra na pasta, e a soma fecha' ($script:Espaco.Pasta -eq $dentro -and [math]::Abs(($g.Rows | ForEach-Object { $_.Tag.GB } | Measure-Object -Sum).Sum - $gb) -le 0.12 -and $script:UI.VoltarEspaco.Enabled)
        Foto 'espaco_dentro'; Exit-Espaco; Check 'Voltar traz a lista principal' ($g.Rows.Count -eq $antes -and -not $script:UI.VoltarEspaco.Enabled)
    }
    $script:UI.AbasLimpeza.SelectedIndex = 2; Foto 'arquivos'; $script:UI.AbasLimpeza.SelectedIndex = 1
    $f.Size = $f.MinimumSize; Foto 'espaco_mini'; $script:UI.AbasLimpeza.SelectedIndex = 0; Foto 'lista_mini'
    $menu = $script:UI.StatusTexto.Parent
    Check 'menu inteiro visível no tamanho mínimo' (@($menu.Controls | Where-Object { $_.Visible -and $_.Text -and ($_.Bottom -gt $menu.ClientSize.Height -or $_.Height -lt 20) }).Count -eq 0)
}
finally { $trava.Close(); if ($falso) { $falso.Kill() }; $f.Close(); $f.Dispose(); [void](cmd.exe /c rmdir "$l\Temp\atalho"); [void](cmd.exe /c rmdir "$Pasta\disco\Mods\atalho") }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
