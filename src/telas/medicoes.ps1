# Tela Antes e depois.

function Invoke-Medir {
    if ($script:Ocupado) { return }
    if (-not $script:Analise) { [void](Show-Mensagem 'Espere a análise do PC terminar e tente de novo.'); return }
    $script:LigadaMedicao = Get-Ligada
    $min = [int][math]::Floor(((Get-Date) - $script:LigadaMedicao.Quando).TotalMinutes)
    if (-not (Test-BoaMedicao $min)) {
        $motivo = if ($min -lt 2) { "O PC foi ligado há menos de 2 minutos e o Windows ainda está carregando." } else { "O PC está ligado há $(Format-Ligado $min), e o que você abriu nesse tempo entra na conta." }
        if ((Show-Mensagem "Medir mesmo assim?`n`n$motivo`n`nPara uma comparação justa, reinicie o PC, espere 3 minutos sem abrir nada e meça." 'Question' 'YesNo') -ne 'Yes') { return }
    }
    Initialize-Medidor
    Write-Log 'Medindo o PC para o Antes e depois...'
    Start-Fundo $script:BlocoMedir 'Complete-Medir' 'Medindo por 10 segundos. Não mexa no PC...' @($script:CodigoJogo.ToString(), 10)
}

function Complete-Medir($Saida, $Erro) {
    if ($Erro) { Show-Erro "Não consegui medir: $Erro"; return }
    $bruto = $Saida | Where-Object { $_ -and $_.MemoriaGB } | Select-Object -Last 1
    $m = New-Medicao $bruto $script:LigadaMedicao (Get-Date) @($script:Analise.Inicio | Where-Object { $_.Ativo }).Count
    Add-Medicao $m
    Write-Log ("  Medição: {0} GB em uso, {1} programas abertos ({2}), {3} processos, {4} abrem com o Windows, tela de entrada: {5}, processador {6}%, {7} GB livres, {8} min depois de ligar" -f
        $m.Memoria, $m.Programas, ($m.Nomes -join ', '), $m.Processos, $m.Inicio, (Format-Medida 'Entrada' $m.Entrada), $m.Cpu, $m.Disco, $m.LigadoMin) 'OK'
    Update-Medicoes $m.Id
}

function Invoke-PapelMedicao([string]$Papel) {
    $r = $script:UI.GradeMedicoes.CurrentRow
    if (-not $r) { [void](Show-Mensagem 'Clique primeiro em uma medição da lista.'); return }
    $id = $r.Tag.Id
    Set-PapelMedicao $Papel $id
    Update-Medicoes $id
}

function Invoke-ExcluirMedicao {
    $r = $script:UI.GradeMedicoes.CurrentRow
    if (-not $r) { [void](Show-Mensagem 'Clique primeiro em uma medição da lista.'); return }
    if ((Show-Mensagem "Excluir esta medição?`n`n$((ConvertTo-DataOuNulo $r.Tag.Data).ToString('dd/MM/yyyy HH:mm')), $(Format-Medida 'Memoria' $r.Tag.Memoria) em uso. Não dá para recuperar depois." 'Question' 'YesNo') -ne 'Yes') { return }
    Remove-Medicao $r.Tag.Id
    Update-Medicoes
}

# Redesenha os cartões, a conclusão e a lista.
function Update-Medicoes([string]$Selecionar) {
    $ui = $script:UI; $a = Get-Medicao 'Antes'; $d = Get-Medicao 'Depois'
    foreach ($k in $script:Medidas.Keys) {
        $c = $ui.CartoesMedicao[$k]
        $mostra = if ($d) { $d } else { $a }
        $c.Valor = if ($mostra) { Format-Medida $k $mostra.$k } else { [string][char]0x2013 }
        $dif = if ($d) { Get-Diferenca $k $a.$k $d.$k } else { $null }
        $c.Situacao = if ($dif) { $dif.Texto } else { '' }
        $c.Cor = $script:Cores[$(if ($dif) { $dif.Nivel } else { 'NaoVerificado' })]
        $c.Detalhe = if ($d) { "Antes: $(Format-Medida $k $a.$k)" } elseif ($a) { 'Este é o seu Antes' } else { 'Ainda não medido' }
        if ($k -eq 'Entrada' -and $mostra -and $null -eq $mostra.Entrada) { $c.Detalhe = 'Só depois de Reiniciar (não de Desligar)' }
        if ($k -eq 'Programas' -and $d) {
            $saiu = @($a.Nomes | Where-Object { @($d.Nomes) -notcontains $_ }); $entrou = @($d.Nomes | Where-Object { @($a.Nomes) -notcontains $_ })
            if ($saiu) { $c.Detalhe += ". Saiu: $($saiu -join ', ')" } elseif ($entrou) { $c.Detalhe += ". Entrou: $($entrou -join ', ')" }
        }
        $c.Invalidate()
    }
    $texto, $nivel = Get-Conclusao $a $d
    $ui.EstadoMedicao.ForeColor = if ($nivel) { $script:Cores[$nivel] } else { [CentralDoPC.Tema]::Texto }
    $ui.EstadoMedicao.Text = $texto

    $ui.GradeMedicoes.Rows.Clear()
    $itens = @($script:Medicoes.Itens); [array]::Reverse($itens)   # a mais nova em cima
    foreach ($m in $itens) {
        $papel = if ($m.Id -eq $script:Medicoes.Antes) { 'Antes' } elseif ($m.Id -eq $script:Medicoes.Depois) { 'Depois' } else { '' }
        $boa = Test-BoaMedicao $m.LigadoMin
        Add-Linha $ui.GradeMedicoes @($papel, (ConvertTo-DataOuNulo $m.Data), (Format-Medida 'Memoria' $m.Memoria), $m.Programas, (Format-Medida 'Entrada' $m.Entrada),
            $(if ($boa) { 'Boa para comparar' } else { "Ligado há $(Format-Ligado $m.LigadoMin)" })) $m $(if ($boa) { 'EmDia' } else { 'Atencao' })
        if ($m.Id -eq $Selecionar) { $ui.GradeMedicoes.CurrentCell = $ui.GradeMedicoes.Rows[$ui.GradeMedicoes.Rows.Count - 1].Cells[0] }
    }
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaMedicoes {
    $ui.CartoesMedicao = @{}
    $seis = New-Object System.Windows.Forms.TableLayoutPanel
    $seis.Dock = 'Top'; $seis.ColumnCount = 3; $seis.RowCount = 2; $seis.Height = & $px 264
    foreach ($n in 1..3) { [void]$seis.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 33.33))) }
    foreach ($n in 1..2) { [void]$seis.RowStyles.Add((New-Object System.Windows.Forms.RowStyle('Percent', 50))) }
    $i = 0
    foreach ($k in $script:Medidas.Keys) {
        $x = New-Object CentralDoPC.Cartao
        $x.Rotulo = $script:Medidas[$k].T; $x.Glifo = [string][char]$script:Medidas[$k].G; $x.Dock = 'Fill'
        $x.Margin = & $margem $(if ($i % 3) { 6 } else { 0 }) 0 $(if ($i % 3 -lt 2) { 6 } else { 0 }) 12
        $seis.Controls.Add($x, ($i % 3), [math]::Floor($i / 3)); $ui.CartoesMedicao[$k] = $x; $i++
    }
    $ui.GradeMedicoes = & $novaGrade @(
        @{ N = 'Papel'; T = 'Papel'; P = 10; M = 70 }; @{ N = 'Data'; T = 'Medido em'; P = 18; F = 'dd/MM/yyyy HH:mm'; M = 130 }; @{ N = 'Mem'; T = 'Memória em uso'; P = 14 }
        @{ N = 'Prog'; T = 'Programas'; P = 11 }; @{ N = 'Ent'; T = 'Tela de entrada'; P = 14 }; @{ N = 'Cond'; T = 'Condição'; P = 22; K = 'pilula'; M = 150 }) ''
    $ui.GradeMedicoes.Vazio = 'Nenhuma medição ainda. Clique em Medir agora para guardar o seu Antes.'
    $ui.GradeMedicoes.Columns['Papel'].DefaultCellStyle.Font = $T::Forte
    $ui.EstadoMedicao = New-Rotulo ''
    $ui.EstadoMedicao.Font = $T::Forte; $ui.EstadoMedicao.Padding = & $margem 0 0 0 10
    $painelA = New-Object System.Windows.Forms.Panel
    $painelA.Dock = 'Fill'
    $painelA.Controls.Add((& $emoldurar $ui.GradeMedicoes)); $painelA.Controls.Add($seis); $painelA.Controls.Add($ui.EstadoMedicao)
    $bMed = New-Botao 'Medir agora' { Invoke-Seguro { Invoke-Medir } } -Principal
    $bUsA = New-Botao 'Usar como Antes' { Invoke-Seguro { Invoke-PapelMedicao 'Antes' } }
    $bUsD = New-Botao 'Usar como Depois' { Invoke-Seguro { Invoke-PapelMedicao 'Depois' } }
    $bExc = New-Botao 'Excluir medição' { Invoke-Seguro { Invoke-ExcluirMedicao } }
    [void](& $novaAba 'Antes e depois' ('Mede o PC antes e depois das mudanças para mostrar se valeu a pena. Verde melhorou, amarelo piorou. ' +
        'O tempo até a tela de entrada não conta a BIOS nem a senha. O app não mede FPS.') $painelA @($bMed, $bUsA, $bUsD, $bExc))
}
