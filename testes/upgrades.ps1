param([string]$App, [string]$Pasta, [string]$Tema = 'Escuro')
# Possíveis upgrades: PCs de mentira, dos antigos aos novos, e depois este PC de verdade (só leitura).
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
function Esperar { $lim = (Get-Date).AddSeconds(40); while ($script:Tarefas.Count -and (Get-Date) -lt $lim) { [System.Windows.Forms.Application]::DoEvents(); foreach ($t in @($script:Tarefas)) { if ($t.Handle.IsCompleted) { $script:Tarefas.Remove($t); $s = @($t.PS.EndInvoke($t.Handle)); $t.PS.Dispose(); Set-Ocupado $false 'Pronto.'; & $t.AoTerminar $s $null } }; Start-Sleep -Milliseconds 30 } }
function Foto($n) { [System.Windows.Forms.Application]::DoEvents(); $f.Refresh(); $b = [CentralDoPC.Tema]::Foto($f); $b.Save("$Pasta\$n.png"); $b.Dispose() }
Initialize-App
New-JanelaPrincipal; $f = $script:UI.Form; $f.Show()
$script:UI.Relogio.Interval = 2147483647   # quem conclui os trabalhos é o Esperar
$ui = $script:UI; $Autoteste = ''
$pc = { param($placa, $cpu, $threads, $mais = @{}) $d = @{ Notebook = $false; RamGB = 16; RamTotalMB = 16384; RamLivreMB = 9000; Pentes = @(1, 2 | ForEach-Object { [pscustomobject]@{ GB = 8; Nominal = 3200; Atual = 3200 } }); MemTipo = 'DDR4'; MemTrocavel = $true; MemEncaixes = 4; MemMaxGB = 128
    Cpu = $cpu; Threads = $threads; Nucleos = $threads / 2; Placa = $placa; Gpus = @([pscustomobject]@{ Nome = 'NVIDIA GeForce RTX 4060'; VramGB = 8 }); Tela = [pscustomobject]@{ Largura = 1920; Altura = 1080; Hz = 144; HzMax = 144 }
    Disco = [pscustomobject]@{ Midia = 'SSD'; Barramento = 'NVMe'; TotalGB = 931; LivreGB = 400 } }; foreach ($k in $mais.Keys) { $d[$k] = $mais[$k] }; [pscustomobject]$d }
function Girar([int]$Ms) { $r = [Diagnostics.Stopwatch]::StartNew(); while ($r.ElapsedMilliseconds -lt $Ms) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 5 } }
$linha = { param($a, $peca) Get-Upgrades $a | Where-Object Peca -eq $peca }
try {
    '1) o melhor processador para cada placa-mãe'
    foreach ($x in @('ASUSTeK COMPUTER INC. PRIME B450M-GAMING/BR', 'AMD Ryzen 5 2600 Six-Core Processor', 12, 'Ryzen 7 5800X3D', 'Vale a pena'), @('ASRock AB350M Pro4', 'AMD Ryzen 7 1700 Eight-Core Processor', 16, 'Ryzen 7 5800X3D', 'Vale a pena'),
        @('Micro-Star International Co., Ltd. MAG X870E TOMAHAWK WIFI (MS-7E59)', 'AMD Ryzen 5 9600X 6-Core Processor', 12, 'Ryzen 7 9850X3D', 'Opcional'), @('Gigabyte Technology Co., Ltd. B760M DS3H DDR4', '12th Gen Intel(R) Core(TM) i3-12100F', 8, 'Core i9-14900K', 'Vale a pena'),
        @('ASUSTeK COMPUTER INC. PRIME H410M-E', 'Intel(R) Core(TM) i5-10400F CPU @ 2.90GHz', 12, 'Core i9-10900', 'Opcional'), @('ASUSTeK COMPUTER INC. TUF GAMING B560M-PLUS', 'Intel(R) Core(TM) i3-10100 CPU @ 3.60GHz', 8, 'Core i9-11900K', 'Vale a pena'),
        @('Gigabyte Technology Co., Ltd. H310M S2H', 'Intel(R) Core(TM) i5-9400F CPU @ 2.90GHz', 6, 'Core i9-9900K', 'Só usado'), @('Gigabyte Technology Co., Ltd. H110M-S2V', 'Intel(R) Core(TM) i5-7400 CPU @ 3.00GHz', 4, 'Core i7-7700K', 'Só usado'),
        @('ASUSTeK COMPUTER INC. H61M-K', 'Intel(R) Core(TM) i5-3470 CPU @ 3.20GHz', 4, 'Core i7-3770', 'Só usado'), @('Dell Inc. 0KV3RP', 'Intel(R) Core(TM) i5-8500 CPU @ 3.00GHz', 6, 'Core i9-9900K', 'Só usado'),
        @('ASUSTeK COMPUTER INC. PRIME Z890-P', 'Intel(R) Core(TM) Ultra 5 225', 10, 'Core Ultra 7 270K Plus', 'Vale a pena'), @('Micro-Star International Co., Ltd. B550-A PRO (MS-7C56)', 'AMD Ryzen 7 5800X3D 8-Core Processor', 16, 'AMD Ryzen 7 5800X3D', 'Não precisa')) {
        $r = & $linha (& $pc $x[0] $x[1] $x[2]) 'Processador'; Check "$($x[0] -replace '.*(Inc\.|INC\.|Ltd\.) ') com $($x[1] -replace '\(.*?\)| CPU.*|\s\S+-Core.*'): $($r.Ideal), $($r.Selo)" ($r.Ideal -eq $x[3] -and $r.Selo -eq $x[4]) }
    Check 'o link procura só no site da fabricante' ((& $linha (& $pc 'ASUSTeK COMPUTER INC. PRIME B450M-A' 'AMD Ryzen 5 2600' 12) 'Processador').Url -like '*ASUSTeK%20PRIME%20B450M-A*site%3Aasus.com')
    Check 'nome curto do processador' ((& $linha (& $pc 'ASUS PRIME B450M-A' 'AMD Ryzen 5 2600 Six-Core Processor' 12) 'Processador').Tem -eq 'AMD Ryzen 5 2600')
    $r = & $linha (& $pc 'Marca X Placa Y' 'Processador Z' 8) 'Processador'; Check 'placa desconhecida: diz que não sabe' ($r.Selo -eq 'Sem leitura')
    Check 'plataforma antiga: indica trocar o conjunto' ((& $linha (& $pc 'Gigabyte H61M' 'Intel(R) Core(TM) i5-3470' 4) 'Placa-mãe e conjunto').Selo -eq 'Vale a pena'); Check 'AM5: manda manter' ((& $linha (& $pc 'ASUS B650M' 'AMD Ryzen 5 7600' 12) 'Placa-mãe e conjunto').Selo -eq 'Não precisa')

    '2) as outras peças'
    $b = 'ASUS PRIME B450M'; $c5 = 'AMD Ryzen 7 5700 8-Core Processor'; $um = @([pscustomobject]@{ GB = 8; Nominal = 3200; Atual = 2666 })
    $r = & $linha (& $pc $b $c5 16 @{ RamGB = 8; Pentes = $um }) 'Memória RAM'; Check "8 GB: $($r.Ideal), $($r.Selo)" ($r.Selo -eq 'Troque primeiro' -and $r.Ideal -eq '32 GB (2x16) DDR4-3200')
    Check 'perfil desligado: ganho de graça' ((& $linha (& $pc $b $c5 16 @{ RamGB = 8; Pentes = $um }) 'Velocidade da RAM').Selo -eq 'De graça')
    Check '16 GB com folga: opcional; cheia: vale a pena; 32 GB: não precisa' ((& $linha (& $pc $b $c5 16) 'Memória RAM').Selo -eq 'Opcional' -and (& $linha (& $pc $b $c5 16 @{ RamLivreMB = 2000 }) 'Memória RAM').Selo -eq 'Vale a pena' -and (& $linha (& $pc $b $c5 16 @{ RamGB = 32 }) 'Memória RAM').Selo -eq 'Não precisa')
    $gpu = { param($n, $w = 1920, $h = 1080) (& $linha (& $pc $b $c5 16 @{ Gpus = @([pscustomobject]@{ Nome = $n; VramGB = 8 }); Tela = [pscustomobject]@{ Largura = $w; Altura = $h; Hz = 144; HzMax = 144 } }) 'Placa de vídeo') }
    Check 'RTX 4060: boa em Full HD, opcional em Quad HD, troca em 4K' ((& $gpu 'NVIDIA GeForce RTX 4060').Selo -eq 'Não precisa' -and (& $gpu 'NVIDIA GeForce RTX 4060' 2560 1440).Selo -eq 'Opcional' -and (& $gpu 'NVIDIA GeForce RTX 4060' 3840 2160).Selo -eq 'Vale a pena')
    Check 'placas antigas valem a troca' (-not ('NVIDIA GeForce GTX 1060 6GB', 'Radeon RX 580 Series', 'NVIDIA GeForce GTX 1650', 'NVIDIA GeForce RTX 2060' | Where-Object { (& $gpu $_).Selo -ne 'Vale a pena' }))
    Check 'integrada e desconhecida' ((& $gpu 'Intel(R) UHD Graphics 630').Selo -eq 'Se você joga' -and (& $gpu 'AMD Radeon(TM) Graphics').Selo -eq 'Se você joga' -and (& $gpu 'Placa Futura 1').Selo -eq 'Sem leitura')
    Check 'novas: não precisa' (-not ('NVIDIA GeForce RTX 5070 Ti', 'AMD Radeon RX 9070 XT', 'AMD Radeon RX 7800 XT', 'NVIDIA GeForce RTX 3080' | Where-Object { (& $gpu $_).Selo -ne 'Não precisa' }))
    Check 'HD comum: troque primeiro' ((& $linha (& $pc $b $c5 16 @{ Disco = [pscustomobject]@{ Midia = 'HDD'; Barramento = 'SATA'; TotalGB = 931; LivreGB = 400 } }) 'Disco').Selo -eq 'Troque primeiro')
    $tela = { param($hz, $max) (& $linha (& $pc $b $c5 16 @{ Tela = [pscustomobject]@{ Largura = 1920; Altura = 1080; Hz = $hz; HzMax = $max } }) 'Monitor').Selo }; Check 'monitor: de graça, vale a pena, não precisa' ((& $tela 60 144) -eq 'De graça' -and (& $tela 60 60) -eq 'Vale a pena' -and (& $tela 144 144) -eq 'Não precisa')
    $n = Get-Upgrades (& $pc 'LENOVO LNVNB161216' '12th Gen Intel(R) Core(TM) i5-1235U' 12 @{ Notebook = $true; RamGB = 8 }); Check 'notebook: não manda trocar processador nem placa de vídeo' (($n | Where-Object Peca -eq 'Processador').Selo -eq 'Fixo' -and ($n | Where-Object Peca -eq 'Placa de vídeo').Selo -eq 'Fixa' -and -not ($n | Where-Object Peca -like 'Placa-mãe*') -and ($n | Where-Object Peca -eq 'Memória RAM').Selo -eq 'Troque primeiro')
    Check 'análise incompleta não quebra' (@(Get-Upgrades ([pscustomobject]@{ Cpu = ''; Placa = ''; Notebook = $false; RamGB = 0; Threads = 0; Gpus = @(); Pentes = @() })).Count -ge 2)

    '3) opções para escolher'
    $op = { param($a, $peca) @(Get-OpcoesUpgrade $a | Where-Object Peca -eq $peca) }; $mostra = { param($l) foreach ($o in $l) { "       $($o.Peca): $($o.Nome) [$($o.Detalhe)] $($o.Uso) | $($o.Texto)" } }
    $ddr3 = & $pc 'ASUSTeK COMPUTER INC. H110M-CS' 'Intel(R) Core(TM) i5-6400 CPU @ 2.70GHz' 4 @{ RamGB = 8; MemTipo = 'DDR3'; MemEncaixes = 2; MemMaxGB = 32; Pentes = @([pscustomobject]@{ GB = 8; Nominal = 1600; Atual = 1600 }); Gpus = @([pscustomobject]@{ Nome = 'NVIDIA GeForce GTX 1050 Ti'; VramGB = 4 }); Disco = [pscustomobject]@{ Midia = 'HDD'; Barramento = 'SATA'; TotalGB = 931; LivreGB = 400 } }
    '     i5 de 6ª geração com DDR3:'; & $mostra (Get-OpcoesUpgrade $ddr3); foreach ($u in Get-Upgrades $ddr3) { "       > [$($u.Selo)] $($u.Peca): $($u.Ideal) | $($u.Texto)" }
    $c = @(& $op $ddr3 'Processador'); $m = @(& $op $ddr3 'Memória RAM')
    Check 'três processadores, todos cabem no H110' ($c.Count -eq 3 -and -not ($c | Where-Object Nome -notmatch 'i7-[67]')); Check 'memória continua DDR3L: somar 1 pente ou par de 8' ($m.Count -eq 2 -and $m[0].Nome -eq 'Somar 1 pente de 8 GB' -and -not ($m | Where-Object { $_.Texto -like '*DDR4*' }) -and $m[1].Texto -like '*DDR3L-1600*')
    Check 'avisa que a DDR3 não serve em placa nova' ((& $op $ddr3 'Conjunto novo')[0].Texto -like '*DDR3 que você tem não serve*'); Check 'processador antigo: placas de vídeo que não passam do ponto' (-not (& $op $ddr3 'Placa de vídeo' | Where-Object Nome -match '5070|9070|5080'))
    foreach ($x in @('Gigabyte Technology Co., Ltd. GA-78LMT-USB3', 'AMD FX(tm)-6300 Six-Core Processor', 6, 'FX-8350'), @('ASUSTeK COMPUTER INC. M5A78L-M', 'AMD Phenom(tm) II X4 955 Processor', 4, 'Phenom II X6 1090T'), @('Gigabyte F2A68HM', 'AMD A6-7400K APU', 2, 'A10-7870K'), @('Gigabyte B65M-D3H', 'Intel(R) Core(TM) i5-2400', 4, 'Core i7-2600'), @('ASUS B85M-E', 'Intel(R) Core(TM) i5-4440', 4, 'Core i7-4790K'),
        @('Gigabyte H55M-S2', 'Intel(R) Core(TM) i5 CPU         650  @ 3.20GHz', 4, 'Core i7-870'), @('Foxconn G41MXE', 'Intel(R) Core(TM)2 Duo CPU     E7500  @ 2.93GHz', 2, 'Core 2 Quad Q9650'), @('INTEL X99', 'Intel(R) Xeon(R) CPU E5-2620 v3 @ 2.40GHz', 12, 'Xeon E5-2690 v4'), @('INTEL X79', 'Intel(R) Xeon(R) CPU E5-2620 0 @ 2.00GHz', 12, 'Xeon E5-2667 v2'), @('ASUS P6T', 'Intel(R) Core(TM) i7 CPU         920  @ 2.67GHz', 8, 'Xeon X5675'), @('Dell Inc. 0XYZ12', 'Intel(R) Xeon(R) CPU E3-1220 v3 @ 3.10GHz', 4, 'Core i7-4790K')) {
        $a = & $pc $x[0] $x[1] $x[2]; $n = @(& $op $a 'Processador'); Check "$($x[0]): $($n.Nome -join ', ')" ($n.Count -ge 2 -and $n[0].Nome -eq $x[3] -and (& $linha $a 'Processador').Ideal -eq $x[3]) }
    $sem = & $pc 'ASUS B85M-E' 'Intel(R) Core(TM) i5-4440' 4 @{ Gpus = @([pscustomobject]@{ Nome = 'Intel(R) HD Graphics 4600'; VramGB = 0 }) }; Check 'sem placa de vídeo: não oferece Xeon, que ficaria sem imagem' (-not (& $op $sem 'Processador' | Where-Object Nome -like 'Xeon*')); Check 'e oferece a que não usa cabo da fonte' ((& $op $sem 'Placa de vídeo')[0].Nome -like 'RTX 3050*')
    Check 'DDR3 com 4 encaixes vai até 32 GB' ((& $op (& $pc 'ASUS Z97-A' 'Intel(R) Core(TM) i5-4690K' 4 @{ RamGB = 8; MemTipo = 'DDR3'; MemMaxGB = 32; Pentes = @(1, 2 | ForEach-Object { [pscustomobject]@{ GB = 4; Nominal = 1600; Atual = 1600 } }) }) 'Memória RAM').Nome -contains '4 pentes de 8 GB')
    $nb = & $pc 'LENOVO LNVNB161216' '11th Gen Intel(R) Core(TM) i5-1135G7 @ 2.40GHz' 8 @{ Notebook = $true; RamGB = 8; MemEncaixes = 2; MemMaxGB = 64; Pentes = @([pscustomobject]@{ GB = 8; Nominal = 3200; Atual = 3200 }); BateriaPct = 52; Tela = [pscustomobject]@{ Largura = 1920; Altura = 1080; Hz = 60; HzMax = 60 }; Gpus = @([pscustomobject]@{ Nome = 'Intel(R) Iris(R) Xe Graphics'; VramGB = 0 }) }
    '     notebook:'; & $mostra (Get-OpcoesUpgrade $nb); $o = @(Get-OpcoesUpgrade $nb)
    Check 'notebook: memória, disco, monitor externo e bateria, sem processador nem placa interna' (-not ($o | Where-Object { $_.Peca -in 'Processador', 'Placa de vídeo', 'Conjunto novo' }) -and ($o | Where-Object Nome -eq 'Somar 1 pente de 8 GB') -and ($o | Where-Object Nome -like 'Monitor externo*') -and ($o | Where-Object Nome -eq 'Bateria nova') -and (& $linha $nb 'Bateria').Selo -eq 'Vale a pena')
    $nb.MemTrocavel = $false; Check 'notebook com memória soldada: não oferece pente' (-not (& $op $nb 'Memória RAM') -and (& $linha $nb 'Memória RAM').Selo -eq 'Talvez não troque')
    Check 'nada que não cabe: AM5 no topo e conjunto' (-not (& $op (& $pc 'ASUS X870-P' 'AMD Ryzen 9 9950X3D 16-Core Processor' 32) 'Processador') -and -not (& $op (& $pc 'ASUS X870-P' 'AMD Ryzen 9 9950X3D' 32) 'Conjunto novo'))

    '4) este PC de verdade'
    $script:Analise = (& $script:BlocoAnalise $script:AppsRemoviveis)[-1]; $a = $script:Analise; "     $($a.MemTipo), $($a.MemEncaixes) encaixes, até $($a.MemMaxGB) GB"
    Update-GradeUpgrades; $ui.Abas.Ir($ui.AbaUpgrades); Girar 900; Invoke-Relogio; $ui.Relogio.Stop(); $c = $ui.GradeUpgrades.Cena; Girar 300
    if ([CentralDoPC.Ritmo]::Ligado) {
        Check 'primeira visita: a troca de peças toca, mesmo com a tela já pronta' ($c.Visible -and $c.Ativa -and $c.Tipo -eq 'upgrade'); Foto 'abertura'; Girar 1900; Check 'continua até o PC acender' $c.Visible; Foto 'abertura_fim'
        Girar 1300; Check 'e dá lugar ao resultado' (-not $c.Visible -and -not $script:CenasAbertas.Count)
    }
    $ui.Abas.Ir($ui.Abas.TabPages[0]); $ui.Abas.Ir($ui.AbaUpgrades); Girar 400; Check 'na segunda visita, vai direto ao resultado' (-not $ui.RelogioUpgrades.Enabled -and -not $script:CenasAbertas.Count)
    Start-CenaTarefa 'Complete-Analise'; Girar 450; $c = $ui.GradeUpgrades.Cena; $co = $ui.GradeOpcoes.Cena; Check 'ao analisar de novo, toca nas duas abas' ($c.Visible -and $c.Tipo -eq 'upgrade' -and $co.Ativa -and $co.Tipo -eq 'upgrade'); Stop-CenaTarefa; Girar 900; Check 'e some no fim' (-not $c.Visible -and -not $co.Ativa)
    foreach ($u in $script:Upgrades) { "     [$($u.Selo)] $($u.Peca): $($u.Ideal) | $($u.Texto)" }
    & $mostra (Get-OpcoesUpgrade $a)
    Check 'a tela foi preenchida' ($ui.GradeUpgrades.RowCount -eq $script:Upgrades.Count -and $ui.CartoesUpgrades['Processador'].Valor -ne [string][char]0x2013); Foto 'upgrades'
    $ui.AbasUpgrades.Ir($ui.AbasUpgrades.TabPages[1]); $g = $ui.GradeOpcoes; $marca = { param($peca, $n) $r = @($g.Rows | Where-Object { $_.Tag.Peca -eq $peca })[$n]; $r.Cells[0].Value = $true; $r.Tag.Nome }
    [void](& $marca 'Processador' 0); $b = & $marca 'Processador' 1; $v = & $marca 'Placa de vídeo' 0; Check "uma escolha por peça: $($ui.EstadoOpcoes.Text)" (@(Get-Marcadas $g).Count -eq 2 -and $ui.EstadoOpcoes.Text -like "*$b + $v*W ou mais*"); Foto 'opcoes'
    [void](& $marca 'Conjunto novo' 0); Check 'avisa quando a escolha não combina' ($ui.EstadoOpcoes.Text -like '*Atenção*'); Update-GradeUpgrades; Check 'analisar de novo mantém a escolha' (@(Get-Marcadas $g).Count -eq 3); Foto 'opcoes_conflito'
    $f.Size = $f.MinimumSize; [System.Windows.Forms.Application]::DoEvents(); Foto 'opcoes_minima'; $ui.AbasUpgrades.Ir($ui.AbasUpgrades.TabPages[0]); Foto 'upgrades_minima'; $u = $ui.Nav[$ui.Nav.Count - 1]; Check 'o menu cabe na janela mínima' ($u.Bottom -le $ui.StatusTexto.Top -and $ui.Progresso.Bottom -le $ui.Lado.ClientSize.Height)
    $ui.Abas.Ir($ui.Abas.TabPages[0]); Foto 'botao_analise'; $bt = $ui.Abas.TabPages[0].Controls | ForEach-Object { $_.Controls } | Where-Object Text -eq 'Possíveis upgrades'; $bt.PerformClick(); Check 'o botão da Análise abre a tela' ($ui.Abas.SelectedTab -eq $ui.AbaUpgrades)
}
finally { $f.Close(); $f.Dispose() }
"RESULTADO: $($script:ok) ok, $($script:ruim) falha(s)"
if ($script:ruim) { exit 1 }
