# Possíveis upgrades: o que vale trocar neste PC e as opções que cabem nele, a partir da placa-mãe.

# Um item por família de placa-mãe, reconhecida pelo chipset. Lista conferida em dezembro de 2026 com AMD, Intel e fabricantes.
#   Opcoes: do melhor para o mais em conta, com nome, threads, para que serve e o que tem. Topo: quem já tem um destes não ganha trocando.
#   Fraco: gerações que ganham mesmo sem mais threads. Antiga: peças que só se acham usadas.
$script:Plataformas = @(
    @{ Nome = 'AM5'; Chipset = '^(A620|B650|X670|B840|B850|X870)$'; Topo = '9[89]\d0X3D|7800X3D|9950X'; Fraco = '^$'; Mem = 'DDR5-6000'; Nota = 'Atualize a BIOS antes de trocar.'
       Opcoes = @(@('Ryzen 7 9850X3D', 16, 'Jogos', '8 núcleos e cache extra'), @('Ryzen 7 9800X3D', 16, 'Jogos, mais em conta', '8 núcleos e cache extra, quase igual ao 9850X3D'), @('Ryzen 9 9950X3D', 32, 'Jogos e trabalho pesado', '16 núcleos e cache extra'), @('Ryzen 7 9700X', 16, 'Uso geral', '8 núcleos, gasta pouca energia')) }
    @{ Nome = 'AM4'; Chipset = '^(A520|B550|X570|B450|X470)$'; Topo = '5\d00X3D|59\d0X'; Fraco = 'Ryzen \d (PRO )?[1234]\d{3}|Athlon|A\d+-'; Mem = 'DDR4-3200'; Nota = 'Atualize a BIOS antes de trocar.'
       Opcoes = @(@('Ryzen 7 5800X3D', 16, 'Jogos', '8 núcleos e cache extra'), @('Ryzen 7 5700X3D', 16, 'Jogos, mais em conta', '8 núcleos e cache extra, um pouco mais lento que o 5800X3D'), @('Ryzen 9 5950X', 32, 'Edição e trabalho pesado', '16 núcleos'), @('Ryzen 7 5700X', 16, 'Uso geral, gastando menos', '8 núcleos'), @('Ryzen 5 5600', 12, 'O mais barato que vale a pena', '6 núcleos')) }
    @{ Nome = 'LGA1851'; Chipset = '^(H810|B860|Z890|W880|Q870)$'; Topo = 'Ultra (9|7) 2'; Fraco = '^$'; Mem = 'DDR5-6400'; Nota = 'Atualize a BIOS antes de trocar.'
       Opcoes = @(@('Core Ultra 7 270K Plus', 24, 'Jogos e trabalho pesado', '24 núcleos'), @('Core Ultra 5 250K Plus', 18, 'Mais em conta', '18 núcleos')) }
    @{ Nome = 'LGA1700'; Chipset = '^(H610|B660|H670|Z690|W680|Q670|B760|H770|Z790)$'; Topo = 'i[79]-1[34]\d{3}'; Fraco = 'i3-|Pentium|Celeron'; Mem = 'DDR4-3200'
       Nota = 'Atualize a BIOS antes: as antigas podem danificar os Core de 13ª e 14ª geração. Placas simples não seguram os modelos K no máximo.'
       Opcoes = @(@('Core i9-14900K', 32, 'Jogos e trabalho pesado', '24 núcleos'), @('Core i7-14700K', 28, 'Quase igual, mais em conta', '20 núcleos'), @('Core i5-14600K', 20, 'Jogos', '14 núcleos'), @('Core i5-14400', 16, 'Uso geral, gastando menos', '10 núcleos, bom para placa simples')) }
    @{ Nome = 'LGA1200'; Chipset = '^(H470|Q470|Z490|W480|H510|B560|H570|Q570|Z590|W580)$'; Topo = 'i[79]-1[01][79]\d0'; Fraco = 'i3-|Pentium|Celeron'; Mem = 'DDR4-3200'; Nota = 'Placas simples não seguram os modelos K no máximo.'
       Opcoes = @(@('Core i9-11900K', 16, 'Jogos', '8 núcleos'), @('Core i9-10900K', 20, 'Trabalho pesado', '10 núcleos'), @('Core i7-11700', 16, 'Jogos, mais em conta', '8 núcleos'), @('Core i5-11400', 12, 'O mais barato que vale a pena', '6 núcleos')) }
    @{ Nome = 'LGA1200 (só 10ª geração)'; Chipset = '^(H410|B460)$'; Topo = 'i[79]-10[79]\d0'; Fraco = 'i3-|Pentium|Celeron'; Mem = 'DDR4-2933'; Nota = 'H410 e B460 não aceitam a 11ª geração, mesmo com o encaixe igual.'
       Opcoes = @(@('Core i9-10900', 20, 'Jogos e trabalho pesado', '10 núcleos'), @('Core i7-10700', 16, 'Mais em conta', '8 núcleos'), @('Core i5-10400', 12, 'O mais barato que vale a pena', '6 núcleos')) }
    @{ Nome = 'LGA1151 (8ª e 9ª geração)'; Chipset = '^(H310|B360|B365|H370|Q370|Z370|Z390)$'; Topo = 'i9-9|i7-[89]'; Fraco = 'i3-|Pentium|Celeron'; Mem = 'DDR4-2666'; Antiga = $true; Nota = 'Atualize a BIOS antes. Placas simples não seguram os modelos K no máximo.'
       Opcoes = @(@('Core i9-9900K', 16, 'Jogos e trabalho pesado', '8 núcleos'), @('Core i7-8700', 12, 'Mais em conta', '6 núcleos'), @('Core i7-9700', 8, 'Jogos', '8 núcleos')) }
    @{ Nome = 'LGA1151 (6ª e 7ª geração)'; Chipset = '^(H110|B150|H170|Q150|Q170|Z170|B250|H270|Q250|Q270|Z270)$'; Topo = 'i7-[67]'; Fraco = 'i3-|Pentium|Celeron'; Mem = 'DDR4-2400'; Antiga = $true
       Nota = 'Para a 7ª geração, atualize a BIOS antes. A 8ª e a 9ª não funcionam nela, mesmo com o encaixe igual.'
       Opcoes = @(@('Core i7-7700K', 8, 'Jogos', '4 núcleos, o mais rápido'), @('Core i7-7700', 8, 'Quase igual, esquenta menos', '4 núcleos'), @('Core i7-6700', 8, 'O mais em conta', '4 núcleos, funciona até com BIOS antiga'), @('Core i5-7500', 4, 'Uso geral', '4 núcleos')) }
    @{ Nome = 'LGA1150'; Chipset = '^(H81|B85|H87|Q85|Q87|Z87|H97|Z97)$'; Topo = 'i7-4|E3-12[3-9]\d v3'; Fraco = 'i3-|Pentium|Celeron'; Mem = 'DDR3-1600'; Antiga = $true; Nota = 'Atualize a BIOS antes de trocar.'
       Opcoes = @(@('Core i7-4790K', 8, 'Jogos', '4 núcleos, o mais rápido'), @('Core i7-4790', 8, 'Quase igual, esquenta menos', '4 núcleos'), @('Xeon E3-1231 v3', 8, 'O mais em conta', '4 núcleos, rende como um i7'), @('Core i5-4590', 4, 'Uso geral', '4 núcleos')) }
    @{ Nome = 'LGA1155 (só 2ª geração)'; Chipset = '^(B65|Q65|Q67)$'; Topo = 'i7-2|E3-12[3-9]\d( |$)'; Fraco = 'i3-|Pentium|Celeron'; Mem = 'DDR3-1333'; Antiga = $true; Nota = 'Este modelo de placa não aceita a 3ª geração.'
       Opcoes = @(@('Core i7-2600', 8, 'Jogos', '4 núcleos'), @('Xeon E3-1230', 8, 'O mais em conta', '4 núcleos, rende como um i7'), @('Core i5-2500', 4, 'Uso geral', '4 núcleos')) }
    @{ Nome = 'LGA1155'; Chipset = '^(H61|H67|P67|Z68|B75|H77|Q75|Q77|Z75|Z77)$'; Topo = 'i7-[23]|E3-12[3-9]\d'; Fraco = 'i3-|Pentium|Celeron'; Mem = 'DDR3-1600'; Antiga = $true; Nota = 'Placas H61, H67, P67 e Z68 só aceitam a 3ª geração com BIOS nova. Sem ela, o limite é o Core i7-2600.'
       Opcoes = @(@('Core i7-3770', 8, 'Jogos', '4 núcleos'), @('Xeon E3-1240 v2', 8, 'O mais em conta', '4 núcleos, rende como um i7'), @('Core i5-3570', 4, 'Uso geral', '4 núcleos')) }
    @{ Nome = 'LGA1156'; Chipset = '^(H55|H57|P55|Q57)$'; Topo = 'i7.*8[67]\d'; Fraco = 'i3|Pentium|Celeron'; Mem = 'DDR3-1333'; Antiga = $true; Nota = ''
       Opcoes = @(@('Core i7-870', 8, 'Jogos', '4 núcleos, sem vídeo integrado'), @('Core i7-860', 8, 'Mais em conta', '4 núcleos, sem vídeo integrado'), @('Core i5-760', 4, 'Uso geral', '4 núcleos, sem vídeo integrado')) }
    @{ Nome = 'LGA1366'; Chipset = '^X58$'; Topo = '[XW]56\d\d'; Fraco = '^$'; Mem = 'DDR3-1333'; Antiga = $true; Nota = 'Os Xeon pedem BIOS nova.'
       Opcoes = @(@('Xeon X5675', 12, 'Jogos e trabalho pesado', '6 núcleos'), @('Xeon X5650', 12, 'O mais em conta', '6 núcleos')) }
    @{ Nome = 'LGA2011'; Chipset = '^X79$'; Topo = 'E5-2697 v2'; Fraco = '^$'; Mem = 'DDR3-1866'; Antiga = $true; Nota = 'Nas placas X79 chinesas, veja na loja se o modelo exato é aceito.'
       Opcoes = @(@('Xeon E5-2667 v2', 16, 'Jogos', '8 núcleos rápidos'), @('Xeon E5-2697 v2', 24, 'Trabalho pesado', '12 núcleos'), @('Core i7-4960X', 12, 'Jogos', '6 núcleos')) }
    @{ Nome = 'LGA2011-3'; Chipset = '^X99$'; Topo = 'E5-26[89]\d v4'; Fraco = '^$'; Mem = 'DDR4-2400'; Antiga = $true; Nota = 'Nas placas X99 chinesas, veja na loja se o modelo exato é aceito.'
       Opcoes = @(@('Xeon E5-2690 v4', 28, 'Trabalho pesado', '14 núcleos'), @('Xeon E5-2680 v4', 28, 'O mais em conta', '14 núcleos, um pouco mais lento'), @('Core i7-6850K', 12, 'Jogos', '6 núcleos rápidos')) }
    @{ Nome = 'LGA775'; Chipset = '^(G31|P31|G33|P35|G41|G43|G45|P43|P45|X48)$'; Topo = 'Q9[56]\d\d'; Fraco = '^$'; Mem = ''; Antiga = $true; Nota = 'Placas simples podem não aceitar os Q9000: confira antes.'
       Opcoes = @(@('Core 2 Quad Q9650', 4, 'O mais rápido', '4 núcleos'), @('Core 2 Quad Q9550', 4, 'Quase igual, mais em conta', '4 núcleos'), @('Core 2 Quad Q8400', 4, 'O mais barato', '4 núcleos')) }
    @{ Nome = 'AM3+'; Chipset = '^$'; Topo = 'FX(\(tm\))?-[89]'; Fraco = '^$'; Mem = 'DDR3-1866'; Antiga = $true; Nota = 'Placas simples não seguram os 125 W do FX-8350.'
       Opcoes = @(@('FX-8350', 8, 'O mais rápido', '8 núcleos, pede placa e cooler bons'), @('FX-8300', 8, 'Quase igual, esquenta menos', '8 núcleos'), @('FX-6300', 6, 'O mais em conta', '6 núcleos')) }
    @{ Nome = 'AM3'; Chipset = '^$'; Topo = 'X6'; Fraco = 'Athlon'; Mem = 'DDR3-1333'; Antiga = $true; Nota = 'Se a placa for AM3+, ela também aceita o FX-8350.'
       Opcoes = @(@('Phenom II X6 1090T', 6, 'O mais rápido', '6 núcleos'), @('Phenom II X6 1055T', 6, 'O mais em conta', '6 núcleos'), @('Phenom II X4 965', 4, 'Uso geral', '4 núcleos')) }
    @{ Nome = 'FM2'; Chipset = '^(A55|A58|A68|A75|A78|A85|A88)$'; Topo = 'A10-7|X4 8'; Fraco = 'A\d+-|Athlon'; Mem = 'DDR3-1866'; Antiga = $true; Nota = 'Os dois primeiros pedem placa FM2+. As FM2, sem o +, param no A10-6800K.'
       Opcoes = @(@('A10-7870K', 4, 'O melhor vídeo integrado', '4 núcleos'), @('Athlon X4 860K', 4, 'Para quem já tem placa de vídeo', '4 núcleos, sem vídeo integrado'), @('A10-6800K', 4, 'Placas FM2 comuns', '4 núcleos')) }
)
$velhaAm4 = $script:Plataformas[1].Clone(); $velhaAm4.Nome = 'AM4 (primeira geração)'; $velhaAm4.Chipset = '^(A320|B350|X370)$'; $velhaAm4.Nota = 'Nesta família, só parte das placas recebeu a BIOS que aceita esses modelos. Confira antes de comprar.'
$script:Plataformas += $velhaAm4
$script:MelhorConjunto = 'Placa AM5, Ryzen 7 9800X3D e DDR5'
# Placas de vídeo: nome, nota (a mesma régua de Get-ForcaGpu), fonte mínima que NVIDIA e AMD pedem e o que tem de bom.
$script:OpcoesGpu = @(
    @('RTX 3050 de 6 GB', 60, 300, 'Entrada', 'Não usa cabo da fonte: serve em PC de marca, com fonte fraca.'), @('RX 6600', 70, 450, 'Full HD gastando pouco', '8 GB. Boa parceira para processador antigo.')
    @('RTX 5060', 90, 550, 'Full HD', '8 GB. Tem DLSS 4.'), @('RX 9060 XT de 16 GB', 92, 450, 'Full HD no máximo', 'Memória de vídeo de sobra para os próximos anos.'), @('RTX 5060 Ti de 16 GB', 94, 600, 'Full HD no máximo', 'Memória de vídeo de sobra, com DLSS 4.')
    @('RTX 5070', 100, 650, 'Quad HD', '12 GB.'), @('RX 9070', 101, 650, 'Quad HD', '16 GB.'), @('RX 9070 XT', 105, 750, 'Quad HD no máximo e 4K', '16 GB.'), @('RTX 5070 Ti', 106, 750, 'Quad HD no máximo e 4K', '16 GB.'), @('RTX 5080', 110, 850, '4K', '16 GB.'), @('RTX 5090', 120, 1000, '4K no máximo', '32 GB. A mais forte e a mais cara.')
)

# Descobre a família pela placa-mãe. PC de marca não diz o chipset: aí vale o processador instalado.
function Get-Plataforma($a) {
    $m = [regex]::Match([string]$a.Placa, '(?i)(?<![A-Z0-9])A?([ABGHPQWXZ])(\d{2,3})(?!\d)'); $amd = $a.Cpu -match 'AMD|Ryzen|Athlon'
    if ($m.Success) {
        $chip = ($m.Groups[1].Value + $m.Groups[2].Value).ToUpper()
        $p = $script:Plataformas | Where-Object { $chip -match $_.Chipset -and ($_.Nome -match '^(AM|FM)') -eq $amd } | Select-Object -First 1
        if ($p) { return @{ P = $p; Chip = $chip } }
    }
    $nome = switch -Regex ($a.Cpu) {
        'FX(\(tm\))?-\d{4}'               { 'AM3+'; break }
        'Phenom|Athlon(\(tm\))? II'       { 'AM3'; break }
        'A\d+-[567]\d{3}|Athlon.* X4 [78]\d0' { 'FM2'; break }
        'E5-\d{4} v[34]|i7-(5[89]|6[89])\d{2}' { 'LGA2011-3'; break }
        'E5-\d{4}|i7-(3[89]|49)\d{2}'     { 'LGA2011'; break }
        'E3-12\d\d v[56]'                 { 'LGA1151 (6ª e 7ª geração)'; break }
        'E3-12\d\d v3'                    { 'LGA1150'; break }
        'E3-12\d\d'                       { 'LGA1155'; break }
        '(i7\s+CPU\s+|i7-)9\d\d(?!\d)|Xeon.*[XEWL]5[56]\d\d' { 'LGA1366'; break }
        'i[357](\s+CPU\s+|-)[5-8]\d\d(?!\d)|Xeon.*X34\d\d' { 'LGA1156'; break }
        'Core\(TM\)2|Core 2|Pentium.*Dual'  { 'LGA775'; break }
        'Ryzen \d (PRO )?[789]\d{3}'       { 'AM5'; break }
        'Ryzen \d (PRO )?[1-5]\d{3}'       { 'AM4'; break }
        'Ultra \d 2\d\d'                   { 'LGA1851'; break }
        'i\d-1[234]\d{3}'                  { 'LGA1700'; break }
        'i\d-11\d{3}'                      { 'LGA1200'; break }
        'i\d-10\d{3}'                      { 'LGA1200 (só 10ª geração)'; break }
        'i\d-[89]\d{3}'                    { 'LGA1151 (8ª e 9ª geração)'; break }
        'i\d-[67]\d{3}'                    { 'LGA1151 (6ª e 7ª geração)'; break }
        'i\d-4\d{3}'                       { 'LGA1150'; break }
        'i\d-[23]\d{3}'                    { 'LGA1155'; break }
    }
    if ($nome) { @{ P = ($script:Plataformas | Where-Object Nome -eq $nome); Chip = '' } }
}

# Uma nota aproximada da placa de vídeo, só para comparar com o que a resolução pede. Cada geração vale mais ou menos uma classe.
function Get-ForcaGpu([string]$Nome) {
    if ($Nome -match 'RTX (\d)0(\d)0') { return [int]$Matches[2] * 10 + ([int]$Matches[1] - 2) * 10 }
    if ($Nome -match 'RX 9\d(\d)0') { return [int]$Matches[1] * 10 + 30 }
    if ($Nome -match 'RX 7(\d)\d0') { return @{ 6 = 80; 7 = 90; 8 = 95; 9 = 105 }[[int]$Matches[1]] }
    if ($Nome -match 'RX 6(\d)\d0') { return @{ 4 = 50; 5 = 60; 6 = 70; 7 = 80; 8 = 88; 9 = 92 }[[int]$Matches[1]] }
    if ($Nome -match 'RX 5[67]\d0|RTX A?2|GTX 1080') { return 58 }
    if ($Nome -match 'GTX|GT \d|RX [45]\d0|R[579] |MX\d|Quadro') { return 45 }
    if ($Nome -match 'Arc.* B\d') { return 78 }
    if ($Nome -match 'Arc.* A\d') { return 65 }
    if ($Nome -match 'UHD|Iris|HD Graphics|Intel.*Graphics|Radeon(\(TM\))? (\d+M? )?Graphics|Vega') { return 0 }
}

# Os processadores que cabem na placa-mãe e são melhores que o atual, do melhor para o mais em conta.
function Get-OpcoesCpu($a, $p) {
    if (-not $p -or $a.Notebook) { return }
    $temPlaca = @($a.Gpus | Where-Object { $f = Get-ForcaGpu $_.Nome; $null -eq $f -or $f -gt 0 }).Count
    foreach ($o in $p.Opcoes) {
        if ($a.Cpu -match "$([regex]::Escape(($o[0] -replace '^Core 2 Quad |^Core ')))(?![A-Z0-9])") { continue }
        if (-not $temPlaca -and ($o[0] -like 'Xeon*' -or $o[3] -like '*sem vídeo integrado*')) { continue }   # ficaria sem imagem
        if ($o[0] -like '*X3D' -and $a.Cpu -notlike '*X3D*' -or $o[1] -gt $a.Threads -or ($a.Cpu -match $p.Fraco -and $o[1] -ge $a.Threads)) { , $o }
    }
}

# Tudo sobre a memória que as outras funções usam: tipo, encaixes, limite e o que dá para comprar.
function Get-DadosRam($a, $p) {
    $pentes = @($a.Pentes); $n = $pentes.Count; $encaixes = [math]::Max([int]$a.MemEncaixes, $n); $tipo = if ($a.MemTipo) { $a.MemTipo } elseif ($p) { $p.Mem -replace '-.*' } else { '' }
    $maior = if ($tipo -in 'DDR2', 'DDR3') { 8 } else { 32 }   # o maior pente comum de cada tipo
    $teto = if ($encaixes) { $encaixes * $maior } else { 2 * $maior }; if ($a.MemMaxGB -ge $a.RamGB -and $a.MemMaxGB -gt 0) { $teto = [math]::Min($teto, $a.MemMaxGB) }
    $vel = if ($tipo -eq 'DDR3' -and $p.Nome -like 'LGA1151*') { 'DDR3L-1600' } elseif ($p -and $p.Mem -like "$tipo-*") { $p.Mem } elseif ($tipo -eq 'DDR5') { 'DDR5-5600' } else { $tipo }
    if ($a.Notebook) { $vel = "$tipo SODIMM".Trim() }
    $extra = if ($vel -like 'DDR3L*') { 'Compre DDR3L, de 1,35 V: a DDR3 comum, de 1,5 V, não é indicada para estes processadores.' } elseif ($a.Notebook) { 'Abra ou veja o manual antes: alguns têm um pente soldado.' } else { '' }
    $op = New-Object System.Collections.Generic.List[object]
    if ($n -and -not ($a.Notebook -and -not $a.MemTrocavel)) {
        $g = [int]$pentes[0].GB; $iguais = -not ($pentes | Where-Object { [int]$_.GB -ne $g }); $mais = if ($n % 2) { 1 } else { 2 }
        if ($iguais -and $encaixes -ge $n + $mais -and $g * ($n + $mais) -le $teto) {
            $qual = if ($mais -eq 1) { "Somar 1 pente de $g GB" } else { "Somar $mais pentes de $g GB" }
            $op.Add(@($qual, ($g * ($n + $mais)), 'Gastar menos', "Fica com $($g * ($n + $mais)) GB e aproveita o que você já tem. Compre igual: $(if ($a.Notebook) { $vel } else { $vel -replace '-.*' })$(if ($pentes[0].Atual) { " de $($pentes[0].Atual) MT/s" }) e, se der, a mesma marca. $(if ($n + $mais -gt 2) { 'Quatro pentes podem rodar um pouco mais devagar que dois.' }) $extra")) }
        $jogo = if ($encaixes -eq 1) { 1 } else { 2 }
        foreach ($t in 4, 8, 16, 32) { if ($op.Count -lt 3 -and $t -le $maior -and $t * $jogo -gt $a.RamGB -and $t * $jogo -le $teto) {
            $op.Add(@($(if ($jogo -eq 1) { "1 pente de $t GB" } else { "Par de 2x$t GB" }), ($t * $jogo), $(if ($t * $jogo -ge 64) { 'Edição e trabalho pesado' } elseif ($t * $jogo -ge 32) { 'Jogos novos e muita coisa aberta' } elseif ($t * $jogo -ge 16) { 'Jogos e dia a dia' } else { 'Navegar e estudar' }), "$vel, vendido junto. Fica com $($t * $jogo) GB e sai o que está lá hoje. $extra")) } }
        if ($maior -eq 8 -and $encaixes -ge 4 -and $teto -ge 32 -and $a.RamGB -lt 32) { $op.Add(@('4 pentes de 8 GB', 32, 'O máximo com DDR3', "$vel. Ocupa os quatro encaixes. $extra")) }
    }
    [pscustomobject]@{ Tipo = $tipo; Vel = $vel; Teto = $teto; Maior = $maior; Encaixes = $encaixes; Livres = $encaixes - $n; Opcoes = $op; Extra = $extra }
}

# A lista pronta para a tela: peça, o que tem, a melhor opção, se vale a pena e por quê. A ordem é a de prioridade.
function Get-Upgrades($a) {
    $l = New-Object System.Collections.Generic.List[object]
    $add = { param($peca, $tem, $ideal, $nivel, $selo, $texto, $url) $l.Add([pscustomobject]@{ Peca = $peca; Tem = $tem; Ideal = $ideal; Nivel = $nivel; Selo = $selo; Texto = ($texto -replace '\s+', ' ').Trim(); Url = $url; Ordem = $l.Count }) }
    $traco = [string][char]0x2013; $f = Get-Plataforma $a; $p = $f.P
    $cpu = ($a.Cpu -replace '\((R|TM)\)|\s+\S+-Core Processor.*$|\s+with Radeon.*$|\s+CPU\s*@.*$|^\d+th Gen\s+', '').Trim()
    $placa = ([string]$a.Placa -replace '(?i)\s*(COMPUTER INC\.|Technology Co\., Ltd\.|International Co\., Ltd\.|, Inc\.)', '').Trim()
    $site = switch -Regex ($placa) { '^ASUS' { 'asus.com'; break } '^Micro-Star|^MSI' { 'msi.com'; break } '^Gigabyte' { 'gigabyte.com'; break } '^ASRock' { 'asrock.com'; break } }   # só o site da fabricante
    $conferir = if (-not $a.Notebook -and $placa) { 'https://www.google.com/search?q=' + [uri]::EscapeDataString("$placa CPU support$(if ($site) { " site:$site" })") }

    # Processador: o melhor que esta placa-mãe aceita.
    $trocar = $false; $op = @(Get-OpcoesCpu $a $p); $ram = Get-DadosRam $a $p
    if ($a.Notebook) { & $add 'Processador' $cpu 'Não dá para trocar' 'NaoVerificado' 'Fixo' 'Em notebook o processador quase sempre vem soldado. Memória e SSD são o caminho.' }
    elseif (-not $p) { & $add 'Processador' $cpu $traco 'NaoVerificado' 'Sem leitura' 'Não reconheci esta placa-mãe. A lista de processadores que ela aceita fica no site da fabricante.' $conferir }
    else {
        $encaixe = $p.Nome -replace ' \(.*'
        $onde = "$(if ($f.Chip) { "$($f.Chip), " })encaixe $encaixe"
        $outras = @($op | Select-Object -Skip 1 -First 3 | ForEach-Object { $_[0] }); $outras = if ($outras) { "Também cabem: $($outras -join ', ')." }
        if (-not $op -or $cpu -match $p.Topo) { & $add 'Processador' $cpu $cpu 'EmDia' 'Não precisa' "Já é um dos melhores que esta placa-mãe aceita ($onde)." }
        elseif ($p.Antiga) {
            $nivel = if ($a.Threads -lt 8) { 'Atencao' } else { 'NaoVerificado' }
            & $add 'Processador' $cpu $op[0][0] $nivel 'Só usado' "O melhor que cabe nesta placa-mãe ($onde). $outras $(if ($ram.Tipo) { "Você continua com a mesma memória $($ram.Tipo)." }) São modelos antigos: valem se saírem baratos. $($p.Nota)" $conferir
        }
        else {
            $trocar = $a.Threads -lt 12 -or $cpu -match $p.Fraco
            $nivel, $selo = if ($a.Threads -le 4) { 'Desatualizado', 'Troque primeiro' } elseif ($trocar) { 'Atencao', 'Vale a pena' } else { 'NaoVerificado', 'Opcional' }
            & $add 'Processador' $cpu $op[0][0] $nivel $selo "O melhor que cabe nesta placa-mãe ($onde). $outras $(if (-not $trocar) { 'O atual ainda dá conta: a troca só aparece em jogos que exigem muito do processador.' }) $($p.Nota)" $conferir
        }
    }

    # Memória
    $pentes = @($a.Pentes); $uso = if ($a.RamTotalMB) { 100 * ($a.RamTotalMB - $a.RamLivreMB) / $a.RamTotalMB } else { 0 }
    $tipo = $ram.Tipo; $vel = $ram.Vel
    $tem = "$($a.RamGB) GB$(if ($tipo) { " $tipo" })$(if ($pentes.Count) { ", $($pentes.Count) pente$(if ($pentes.Count -ne 1) { 's' })$(if ($pentes[0].Atual) { " a $($pentes[0].Atual) MT/s" })" })"
    $alvo = [math]::Min($ram.Teto, 32); $jogo = if ($ram.Encaixes -eq 1) { 1 } elseif ($alvo / 2 -gt $ram.Maior) { 4 } else { 2 }
    $soldada = $a.Notebook -and -not $a.MemTrocavel; $somar = $ram.Opcoes | Where-Object { $_[0] -like 'Somar*' } | Select-Object -First 1
    $encaixes = "$(if ($ram.Livres -gt 0 -and $pentes.Count) { "O PC informa $($ram.Livres) encaixe$(if ($ram.Livres -ne 1) { 's' }) livre$(if ($ram.Livres -ne 1) { 's' })." } elseif ($pentes.Count) { 'Os encaixes estão ocupados: troque os pentes.' }) $(if ($somar) { "Para gastar menos: $($somar[0].ToLower() -replace ' gb', ' GB'), igual ao que você tem." }) $($ram.Extra)"
    $lenta = if ($a.Cpu -match 'Ryzen' -and $tipo -eq 'DDR4' -and $pentes.Count -and $pentes[0].Atual -gt 0 -and $pentes[0].Atual -lt 3000) { "Ryzen também ganha com memória mais rápida que os $($pentes[0].Atual) MT/s de agora." }
    if ($a.RamGB -ge 24) { & $add 'Memória RAM' $tem "$($a.RamGB) GB" 'EmDia' 'Não precisa' 'Sobra para jogos e vários programas abertos.' }
    elseif ($soldada -or $alvo -le $a.RamGB) { & $add 'Memória RAM' $tem $traco 'NaoVerificado' 'Talvez não troque' $(if ($soldada) { 'Neste notebook a memória parece soldada. Confira no site da fabricante.' } else { 'Já está no máximo que o PC informa aceitar.' }) }
    else {
        $nivel, $selo = if ($a.RamGB -lt 12) { 'Desatualizado', 'Troque primeiro' } elseif ($uso -ge 75 -or ($pentes.Count -eq 1 -and -not $a.Notebook)) { 'Atencao', 'Vale a pena' } else { 'NaoVerificado', 'Opcional' }
        $porque = if ($a.RamGB -lt 12) { 'É pouca memória para hoje: vai ser a troca que mais se sente no dia a dia.' } elseif ($uso -ge 75) { "Agora mesmo ela está $([int]$uso)% cheia." } elseif ($pentes.Count -eq 1) { 'Um pente só trabalha pela metade: dois iguais rendem mais.' } else { '16 GB ainda bastam para a maioria dos jogos.' }
        & $add 'Memória RAM' $tem "$alvo GB (${jogo}x$($alvo / $jogo)) $vel".Trim() $nivel $selo "$porque $encaixes $lenta"
    }
    if ($pentes.Count -and $pentes[0].Atual -gt 0 -and $pentes[0].Nominal -gt $pentes[0].Atual) { & $add 'Velocidade da RAM' "$($pentes[0].Atual) MT/s" "$($pentes[0].Nominal) MT/s" 'Instalado' 'De graça' 'A memória que você já tem aceita mais. Ligue o perfil XMP, DOCP ou EXPO na BIOS.' }

    # Placa de vídeo, comparada com o que a resolução do monitor pede.
    $g = @($a.Gpus) | Sort-Object @{ e = { [int](Get-ForcaGpu $_.Nome) }; Descending = $true }, @{ e = 'VramGB'; Descending = $true } | Select-Object -First 1
    $linhas = if ($a.Tela) { [math]::Min($a.Tela.Largura, $a.Tela.Altura) } else { 1080 }
    $pede, $sugestao, $reso = if ($linhas -ge 2000) { 105, 'RTX 5080 ou acima', '4K' } elseif ($linhas -ge 1400) { 95, 'RTX 5070 ou RX 9070', 'Quad HD' } else { 80, 'RTX 5060 ou RX 9060 XT', 'Full HD' }
    $forca = $null
    if ($g) {
        $forca = Get-ForcaGpu $g.Nome; $nome = ($g.Nome -replace '\((R|TM)\)|^(NVIDIA|AMD|Intel)\s+(GeForce\s+)?', '').Trim(); $tem = "$nome$(if ($g.VramGB) { ", $($g.VramGB) GB" })"
        $antes = 'Antes de comprar, veja a potência e os cabos da fonte e o espaço no gabinete.'
        if ($a.Notebook) { & $add 'Placa de vídeo' $tem 'Não dá para trocar' 'NaoVerificado' 'Fixa' 'Em notebook a placa de vídeo vem soldada.' }
        elseif ($null -eq $forca) { & $add 'Placa de vídeo' $tem $sugestao 'NaoVerificado' 'Sem leitura' "Não conheço este modelo. Para $reso, a referência é $sugestao. $antes" }
        elseif ($forca -eq 0) { & $add 'Placa de vídeo' $tem $sugestao 'NaoVerificado' 'Se você joga' "O vídeo é integrado ao processador: basta para o dia a dia, mas não para jogos pesados. $antes" }
        elseif ($forca -ge $pede) { & $add 'Placa de vídeo' $tem $nome 'EmDia' 'Não precisa' "Dá conta de jogos em $reso, a resolução do seu monitor.$(if ($linhas -lt 1400) { ' Só pense em trocar se for para um monitor Quad HD: aí a referência é RTX 5070 ou RX 9070.' })" }
        else {
            $nivel, $selo = if ($forca -le $pede - 20) { 'Atencao', 'Vale a pena' } else { 'NaoVerificado', 'Opcional' }
            & $add 'Placa de vídeo' $tem $sugestao $nivel $selo "$(if ($nivel -eq 'Atencao') { "É a peça que mais muda os jogos em $reso." } else { "Ainda roda bem em $reso baixando um pouco a qualidade." }) $(if ($trocar) { 'Troque o processador antes ou junto, senão a placa nova fica esperando por ele.' }) $antes"
        }
    }

    # Disco do Windows
    if ($a.Disco) {
        $d = $a.Disco; $livre = if ($d.TotalGB) { 100 * $d.LivreGB / $d.TotalGB } else { 100 }; $tem = "$($d.Midia) $($d.Barramento), $($d.LivreGB) GB livres de $($d.TotalGB) GB"
        if ($d.Midia -eq 'HDD') { & $add 'Disco' $tem 'SSD de 1 TB' 'Desatualizado' 'Troque primeiro' 'O Windows está em um HD comum. Passar para um SSD é a melhoria que mais se sente. Prefira NVMe se a placa-mãe tiver encaixe M.2.' }
        elseif ($livre -lt 15 -or $d.TotalGB -lt 230) { & $add 'Disco' $tem 'SSD NVMe de 1 TB ou mais' 'Atencao' 'Vale a pena' 'O espaço está no fim. Antes de comprar, veja o que dá para liberar na tela Limpeza.' 'aba:AbaLimpeza' }
        elseif ($d.Barramento -eq 'NVMe') { & $add 'Disco' $tem 'NVMe' 'EmDia' 'Não precisa' 'Já é do tipo mais rápido e tem espaço.' }
        else { & $add 'Disco' $tem 'SSD NVMe' 'NaoVerificado' 'Opcional' 'Já é rápido. Um NVMe ajuda ao copiar arquivos grandes, mas quase não muda os jogos.' }
    }

    # Bateria
    if ($a.Notebook -and $a.BateriaPct -gt 0) {
        $tem = "$($a.BateriaPct)% da capacidade de nova"
        if ($a.BateriaPct -ge 80) { & $add 'Bateria' $tem 'Manter esta' 'EmDia' 'Não precisa' 'Ainda segura bem a carga.' }
        else { & $add 'Bateria' $tem 'Bateria nova do mesmo modelo' $(if ($a.BateriaPct -lt 60) { 'Atencao' } else { 'NaoVerificado' }) $(if ($a.BateriaPct -lt 60) { 'Vale a pena' } else { 'Opcional' }) 'Ela já perdeu parte da carga. Compre original, pelo código escrito na bateria.' }
    }

    # Monitor
    if ($a.Tela) {
        $t = $a.Tela; $tem = "$($t.Largura)x$($t.Altura) a $($t.Hz) Hz"
        if ($t.HzMax -gt $t.Hz + 1) { & $add 'Monitor' $tem "$($t.HzMax) Hz" 'Instalado' 'De graça' 'O monitor que você já tem aceita mais. É só mudar a taxa no Windows.' 'ms-settings:display-advanced' }
        elseif ($t.Hz -ge 120 -or $a.Notebook) { & $add 'Monitor' $tem "$($t.Hz) Hz" 'EmDia' 'Não precisa' 'Já está na maior taxa que ele aceita.' }
        else { $bom = $forca -ge 70; & $add 'Monitor' $tem '144 Hz ou mais' $(if ($bom) { 'Atencao' } else { 'NaoVerificado' }) $(if ($bom) { 'Vale a pena' } else { 'Opcional' }) "Com $($t.Hz) Hz, o monitor mostra no máximo $($t.Hz) quadros por segundo$(if ($bom) { ', e a sua placa de vídeo faz mais que isso em muitos jogos' })." }
    }

    # Trocar o conjunto: placa-mãe nova pede processador e memória novos.
    if (-not $a.Notebook) {
        $tem = "$placa$(if ($p) { " ($($p.Nome))" })"
        if (-not $p) { & $add 'Placa-mãe e conjunto' $tem $traco 'NaoVerificado' 'Sem leitura' 'Sem reconhecer a placa-mãe, não dá para comparar.' }
        elseif ($p.Nome -eq 'AM5') { & $add 'Placa-mãe e conjunto' $tem 'Manter esta' 'EmDia' 'Não precisa' 'É o encaixe atual da AMD, que prometeu lançar processadores para ele até 2029.' }
        elseif ($p.Antiga) { & $add 'Placa-mãe e conjunto' $tem $script:MelhorConjunto 'Atencao' 'Vale a pena' "É o maior salto, e o mais caro: placa-mãe, processador e memória novos rendem muito mais que o melhor processador antigo.$(if ($ram.Tipo -in 'DDR2', 'DDR3') { " A $($ram.Tipo) não serve em nenhuma placa atual." }) Dá para manter SSD, fonte e placa de vídeo, se forem bons." }
        elseif ($p.Mem -like 'DDR5*') { & $add 'Placa-mãe e conjunto' $tem 'Manter esta' 'NaoVerificado' 'Opcional' 'É recente. Só pense em trocar quando o processador não der mais conta.' }
        else { & $add 'Placa-mãe e conjunto' $tem $script:MelhorConjunto 'NaoVerificado' 'Opcional' "Só depois do melhor processador para a placa atual: aqui você paga placa-mãe, processador e memória de uma vez. $(if ($op) { "O $($op[0][0]) costuma sair bem mais barato." })" }
    }
    $peso = @{ Desatualizado = 0; Instalado = 1; Atencao = 2; NaoVerificado = 3; EmDia = 4 }
    @($l | Sort-Object @{ e = { $peso[$_.Nivel] } }, Ordem)
}

# As opções para a pessoa escolher, peça por peça. Só entra o que cabe neste PC e é melhor que o atual.
function Get-OpcoesUpgrade($a) {
    $l = New-Object System.Collections.Generic.List[object]
    $add = { param($peca, $nome, $detalhe, $uso, $texto, $watts) $l.Add([pscustomobject]@{ Peca = $peca; Nome = $nome; Detalhe = $detalhe; Uso = $uso; Texto = ([string]$texto -replace '\s+', ' ').Trim(); Watts = [int]$watts }) }
    $p = (Get-Plataforma $a).P; $ram = Get-DadosRam $a $p
    foreach ($o in Get-OpcoesCpu $a $p) { & $add 'Processador' $o[0] $o[3] $o[2] "$($o[1]) threads; o seu tem $($a.Threads). $(if ($o[0] -like 'Xeon*') { 'Não tem vídeo integrado: precisa de placa de vídeo.' }) $(if ($p.Antiga) { 'Só usado.' }) $($p.Nota)" }
    foreach ($o in $ram.Opcoes) { & $add 'Memória RAM' $o[0] "$($o[1]) GB no total" $o[2] $o[3] }

    $g = @($a.Gpus | ForEach-Object { Get-ForcaGpu $_.Nome } | Sort-Object -Descending) | Select-Object -First 1
    $linhas = if ($a.Tela) { [math]::Min($a.Tela.Largura, $a.Tela.Altura) } else { 1080 }
    if (-not $a.Notebook) {
        $de, $ate = if ($linhas -ge 2000) { 100, 120 } elseif ($linhas -ge 1400) { 90, 110 } else { 70, 101 }
        $segura = $p.Antiga -or $a.Threads -lt 8; if ($segura) { $de = 60; $ate = 92 }
        $vale = @($script:OpcoesGpu | Where-Object { $_[1] -ge $de -and $_[1] -le $ate -and $_[1] -gt [int]$g + 10 -or ($_[1] -eq 60 -and $g -eq 0) } | Where-Object { $_[1] -ne 60 -or $g -eq 0 })
        foreach ($o in $vale | Select-Object -First 4) { & $add 'Placa de vídeo' $o[0] "Fonte de $($o[2]) W ou mais" $o[3] "$($o[4]) $(if ($segura) { 'Uma mais forte que estas ficaria esperando pelo processador.' }) Meça o espaço no gabinete." $o[2] }
    }

    if ($a.Disco) {
        $m2 = -not $p -or -not $p.Antiga -or $p.Nome -like 'LGA1151*' -or $p.Nome -eq 'LGA2011-3'; $so = 'Confira se há um encaixe M.2 NVMe livre.'
        if ($a.Disco.Midia -eq 'HDD') { & $add 'Disco' 'SSD SATA de 1 TB' 'No lugar do HD ou junto dele' 'Deixar tudo mais rápido' "Serve em praticamente qualquer PC ou notebook que use HD. $(if (-not $a.Notebook) { 'O HD pode continuar, só para guardar arquivos.' })" }
        if ($a.Disco.Midia -eq 'HDD' -or $a.Disco.Barramento -ne 'NVMe') { if ($m2) { & $add 'Disco' 'SSD NVMe de 1 TB' 'Encaixe M.2' 'O mais rápido' $so } else { & $add 'Disco' 'SSD SATA de 2 TB' 'Encaixe comum' 'Mais espaço' 'Placas desta idade não têm M.2: o SATA é o certo.' } }
        else { & $add 'Disco' 'SSD NVMe de 2 TB' 'No lugar do atual' 'Mais espaço, sem ocupar outro encaixe' 'Dá para copiar o Windows inteiro para ele com o programa da fabricante do SSD.' }
        & $add 'Disco' 'Segundo SSD de 1 TB' 'Junto do atual' 'Guardar jogos e arquivos' $(if ($a.Notebook) { 'Só alguns notebooks têm um segundo encaixe. Veja o manual do modelo.' } elseif ($m2) { "NVMe se houver encaixe M.2 livre; se não, SATA." } else { 'SATA, ligado por cabo.' })
    }

    if ($a.Tela) {
        $onde = if ($a.Notebook) { 'Monitor externo ' } else { '' }; $hz = [math]::Max($a.Tela.Hz, $a.Tela.HzMax)
        if ($a.Notebook -or $hz -lt 120) { & $add 'Monitor' "$($onde)Full HD de 144 Hz ou mais".Trim() 'Imagem mais fluida' 'Jogos de tiro e competitivos' $(if ($a.Notebook) { 'Veja se a saída HDMI ou USB-C do notebook manda 144 Hz.' } else { 'Use o cabo DisplayPort que vem com ele.' }) }
        if ($linhas -lt 1400) { & $add 'Monitor' "$($onde)Quad HD de 27 polegadas".Trim() 'Mais nitidez e espaço' 'Jogos bonitos e trabalho' $(if ($g -ge 90) { 'A sua placa de vídeo dá conta.' } else { 'Para jogar nele no máximo, a placa de vídeo também precisa ser mais forte.' }) }
    }

    if (-not $a.Notebook -and $p.Nome -ne 'AM5') {
        $velha = if ($ram.Tipo -in 'DDR2', 'DDR3') { "A $($ram.Tipo) que você tem não serve em nenhuma placa atual: a memória vai junto." } else { 'Sai placa-mãe, processador e memória de uma vez.' }
        if ($ram.Tipo -eq 'DDR4' -and $p.Antiga) { & $add 'Conjunto novo' 'Placa B550 e Ryzen 7 5700X3D' 'Aproveita a sua DDR4' 'Trocar gastando menos' 'Fica a memória que você já tem. É uma plataforma no fim, mas ainda muito boa para jogos.' }
        & $add 'Conjunto novo' 'Placa B650, Ryzen 5 9600X e 16 GB DDR5' '6 núcleos' 'Entrar na plataforma atual' "$velha Depois dá para trocar só o processador."
        & $add 'Conjunto novo' 'Placa B850, Ryzen 7 9800X3D e 32 GB DDR5' '8 núcleos e cache extra' 'Jogos' $velha
        & $add 'Conjunto novo' 'Placa Z890, Core Ultra 7 270K Plus e 32 GB DDR5' '24 núcleos' 'Trabalho pesado' "$velha O encaixe não deve receber outra geração."
    }

    if ($a.Notebook) {
        if ($a.BateriaPct -lt 80) { & $add 'Outros' 'Bateria nova' 'Do mesmo modelo' 'Usar longe da tomada' "$(if ($a.BateriaPct) { "A sua segura $($a.BateriaPct)% do que segurava nova." } else { 'Se ela dura pouco, é a troca certa.' }) Compre original, pelo código escrito na bateria." }
        & $add 'Outros' 'Limpeza e pasta térmica nova' 'Serviço de assistência' 'Notebook que esquenta' 'Quando esquenta demais, ele fica mais lento de propósito. Costuma render mais que um acessório.'
        & $add 'Outros' 'Suporte que levanta o notebook' 'Com ou sem ventoinha' 'Esquentar menos' 'O ar entra por baixo. É barato e ajuda em jogos longos.'
        & $add 'Outros' 'Placa de vídeo externa' 'Caixa eGPU' 'Jogar na mesa' 'Só com Thunderbolt 3 ou mais novo, ou USB4. Fica cara e rende menos que em um desktop.'
    }
    $l.ToArray()
}

# Uma frase com a escolha da pessoa e o que não combina.
function Get-ResumoEscolha($e) {
    if (-not $e) { return 'Marque o que você está pensando em trocar.' }
    $w = ($e | Measure-Object Watts -Maximum).Maximum; $pecas = $e.Peca
    "Sua escolha: $($e.Nome -join ' + ').$(if ($w) { " A fonte precisa ter $w W ou mais." })$(if ('Conjunto novo' -in $pecas -and ('Processador' -in $pecas -or 'Memória RAM' -in $pecas)) { ' Atenção: o conjunto novo já resolve processador e memória, e as peças da placa atual podem não servir nele.' })"
}
