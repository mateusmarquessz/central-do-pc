# Tela Drivers (três páginas dentro de uma).

function Get-TextoItem($l) {
    "Dispositivo: $($l.Dispositivo)`n" +
    "Instalado: $($l.VersaoInstalada) ($(Format-Data $l.DataInstalada))`n" +
    "Disponível: $($l.VersaoNova) ($(Format-Data $l.DataNova)) — $($l.TamanhoMB) MB`n" +
    "Fonte: Windows Update — $($l.Titulo)`n" +
    "Situação: $($l.Status)"
}

function Install-Selecionadas {
    $marcadas = @(Get-Marcadas $script:UI.GradeComparacao)
    if (-not $marcadas) { [void](Show-Mensagem 'Marque pelo menos uma atualização na coluna "Instalar".'); return }
    $aprovadas = New-Object System.Collections.Generic.List[object]
    $n = 0
    foreach ($l in $marcadas) {
        $n++
        $txt = "Atualização $n de $($marcadas.Count)`n`n$(Get-TextoItem $l)`n`n" +
               "Sim = incluir esta    Não = pular esta    Cancelar = não instalar nada"
        $resp = Show-Mensagem $txt 'Question' 'YesNoCancel'
        if ($resp -eq 'Cancel') { Write-Log 'Instalação cancelada pelo usuário na confirmação individual.' 'AVISO'; return }
        if ($resp -eq 'Yes') { $aprovadas.Add($l) } else { Write-Log "Usuário pulou: $($l.Titulo)" }
    }
    if ($aprovadas.Count -eq 0) { [void](Show-Mensagem 'Nenhuma atualização foi confirmada. Nada será instalado.'); return }
    Start-Instalacao $aprovadas.ToArray()
}

function Install-Todas {
    $todas = @($script:LinhasComparacao | Where-Object { $_.Instalavel -and $_.Nivel -eq 'Desatualizado' })
    if (-not $todas) { [void](Show-Mensagem 'Não há atualizações marcadas como desatualizadas para instalar.'); return }
    $lista = ($todas | ForEach-Object { "• $($_.Dispositivo): $($_.VersaoInstalada) → $($_.VersaoNova)" }) -join "`n"
    $outras = @($script:LinhasComparacao | Where-Object { $_.Instalavel -and $_.Nivel -ne 'Desatualizado' }).Count
    $aviso = if ($outras) { "`n`n($outras oferta(s) marcada(s) como 'Atenção' NÃO entram aqui; se quiser alguma, marque-a e use 'Instalar selecionadas'.)" } else { '' }
    $txt = "Instalar TODAS as $($todas.Count) atualizações abaixo de uma vez?`n`n$lista$aviso`n`n" +
           "Antes de instalar será criado um ponto de restauração. O Windows vai pedir permissão de administrador."
    if ((Show-Mensagem $txt 'Question' 'YesNo') -ne 'Yes') { Write-Log 'Usuário não confirmou "Instalar todas".' ; return }
    Start-Instalacao $todas
}

function Update-GradeDrivers {
    if (-not $script:Escaneamento) { return }
    $g = $script:UI.GradeDrivers
    $filtro = $script:UI.Filtro.Text.Trim()
    $ocultarMs = $script:UI.OcultarMs.Checked
    $g.Comecar()
    $n = 0
    foreach ($d in $script:Escaneamento.Drivers) {
        if ($ocultarMs -and $d.Provedor -eq 'Microsoft') { continue }
        if ($filtro) {
            $texto = '{0} {1} {2} {3} {4}' -f $d.Dispositivo, $d.Fabricante, $d.Provedor, $d.Classe, $d.Versao
            if ($texto.IndexOf($filtro, [System.StringComparison]::OrdinalIgnoreCase) -lt 0) { continue }
        }
        $i = $g.Rows.Add([object[]]@($d.Dispositivo, $d.Classe, $d.Fabricante, $d.Provedor, $d.Versao, (ConvertTo-DataOuNulo $d.Data), $d.Inf))
        if ($d.SemDriver) { $g.Rows[$i].DefaultCellStyle.ForeColor = $script:Cores.Desatualizado }
        $n++
    }
    $g.Terminar()
    $script:UI.ContagemDrivers.Text = "$n de $(@($script:Escaneamento.Drivers).Count) exibidos (em vermelho = dispositivo sem driver)"
}

function Update-GradeFontes {
    $fontes = [ordered]@{}
    $fontes['Microsoft'] = [pscustomobject]@{
        Para = New-Object System.Collections.Generic.List[string]; Fabricante = 'Microsoft'; Ferramenta = 'Windows Update (consultado automaticamente por este app)'
        Instalada = 'Sim (faz parte do Windows)'; Url = 'ms-settings:windowsupdate-optionalupdates'; Obs = 'Os drivers do Windows Update são publicados pelos próprios fabricantes.'
    }
    $fontes['Microsoft'].Para.Add('Todos os dispositivos')
    foreach ($h in $script:Hardware) {
        $f = Get-FonteOficial $h
        if (-not $fontes.Contains($f.Fabricante)) {
            $obs = $f.Obs
            if ($f.Fabricante -eq 'Intel' -and $script:Escaneamento.Sistema.Notebook) { $obs = 'Em notebooks, se o Intel DSA avisar que o driver é personalizado pelo fabricante, use o site do fabricante do notebook.' }
            $fontes[$f.Fabricante] = [pscustomobject]@{
                Para = New-Object System.Collections.Generic.List[string]; Fabricante = $f.Fabricante; Ferramenta = $f.Ferramenta
                Instalada = Test-FerramentaInstalada $f.Detectar; Url = $f.Url; Obs = $obs
            }
        }
        $item = "$($h.Categoria): $($h.Nome)"
        if (-not $fontes[$f.Fabricante].Para.Contains($item)) { $fontes[$f.Fabricante].Para.Add($item) }
    }
    $oem = $script:FonteOem
    if (-not $fontes.Contains($oem.Fabricante)) {
        $fontes[$oem.Fabricante] = [pscustomobject]@{
            Para = New-Object System.Collections.Generic.List[string]; Fabricante = $oem.Fabricante; Ferramenta = $oem.Ferramenta
            Instalada = Test-FerramentaInstalada $oem.Detectar; Url = $oem.Url; Obs = $oem.Obs
        }
    }
    $fontes[$oem.Fabricante].Para.Insert(0, "BIOS e drivers do modelo ($($oem.Modelo))")
    if (-not $fontes[$oem.Fabricante].Obs) { $fontes[$oem.Fabricante].Obs = $oem.Obs }

    $script:LinhasFontes = @($fontes.Values)
    $g = $script:UI.GradeFontes
    $g.Comecar()
    foreach ($f in $script:LinhasFontes) {
        $i = $g.Rows.Add([object[]]@($f.Fabricante, ($f.Para -join '; '), $f.Ferramenta, $f.Instalada, $(if ($f.Url) { $f.Url } else { '(procure o site oficial)' }), $f.Obs))
        $g.Rows[$i].Tag = $f
    }
    $g.Terminar()
}

function Open-SiteOficial($Linha) {
    if (-not $Linha) { [void](Show-Mensagem 'Selecione uma linha primeiro.'); return }
    if ($Linha.Url) {
        Write-Log "Abrindo fonte oficial: $($Linha.Url)"
        Start-Process $Linha.Url
    }
    else {
        [void](Show-Mensagem $script:FonteOem.Obs)
    }
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaDrivers {
    $dentro = New-Object CentralDoPC.Paginas
    $ui.AbasDrivers = $dentro
    $tudo = New-Object System.Windows.Forms.Panel
    $tudo.Dock = 'Fill'
    $seg = New-Object System.Windows.Forms.FlowLayoutPanel
    $seg.Dock = 'Top'; $seg.AutoSize = $true; $seg.Padding = & $margem 0 0 0 4
    $tudo.Controls.Add($dentro); $tudo.Controls.Add($seg)
    $ui.AbaDrivers = & $novaAba 'Drivers' '' $tudo $null
    $dentro.Add_SelectedIndexChanged({ foreach ($n in $script:UI.Segmentos) { $n.Selecionado = ($n.Tag -eq $script:UI.AbasDrivers.SelectedTab); $n.Invalidate() } })

    $ui.GradeComparacao = & $novaGrade @(
        @{ N = 'Dispositivo'; T = 'Dispositivo'; P = 30; K = 'dupla' }; @{ N = 'VerInst'; T = 'Instalada'; P = 16; K = 'dupla'; M = 116 }
        @{ N = 'VerNova'; T = 'Mais recente'; P = 18; K = 'dupla'; M = 116 }; @{ N = 'Status'; T = 'Situação'; P = 40; K = 'ponto' }) 'Instalar'
    $ui.GradeComparacao.Add_CellDoubleClick({ param($s, $e) if ($e.RowIndex -ge 0 -and $e.ColumnIndex -gt 0) { Invoke-Seguro { Open-SiteOficial $script:UI.GradeComparacao.Rows[$e.RowIndex].Tag } } })
    $ui.ResumoComparacao = New-Rotulo ''
    $ui.ResumoComparacao.Font = $T::Forte; $ui.ResumoComparacao.Padding = & $margem 0 0 0 10
    $painelD = New-Object System.Windows.Forms.Panel
    $painelD.Dock = 'Fill'
    $painelD.Controls.Add((& $emoldurar $ui.GradeComparacao)); $painelD.Controls.Add($ui.ResumoComparacao)
    $bSel = New-Botao 'Instalar marcados (confirmar um a um)...' { Invoke-Seguro { Install-Selecionadas } }
    $bTod = New-Botao 'Instalar todos os desatualizados...' { Invoke-Seguro { Install-Todas } }
    $bSit = New-Botao 'Abrir site oficial do item selecionado' { Invoke-Seguro { $r = $script:UI.GradeComparacao.CurrentRow; Open-SiteOficial $(if ($r) { $r.Tag } else { $null }) } }
    $bDrv = New-Botao 'Verificar drivers' { Invoke-Seguro { Start-VerificacaoWU } } -Principal
    [void](& $novaAba 'Atualizações' ('Vermelho = há driver mais novo. Amarelo = opcional ou exige cuidado (driver do fabricante, oferta mais antiga ou BIOS). Verde = em dia no Windows Update. ' +
        'A NVIDIA e a AMD costumam lançar primeiro no próprio site: duplo clique numa linha abre o site oficial.') $painelD @($bDrv, $bSel, $bTod, $bSit) $dentro)

    $ui.GradeDrivers = & $novaGrade @(
        @{ N = 'Dispositivo'; T = 'Dispositivo'; P = 32 }; @{ N = 'Classe'; T = 'Classe'; P = 12 }; @{ N = 'Fabricante'; T = 'Fabricante'; P = 16 }; @{ N = 'Provedor'; T = 'Provedor do driver'; P = 14 }
        @{ N = 'Versao'; T = 'Versão'; P = 13 }; @{ N = 'Data'; T = 'Data'; P = 9; F = 'dd/MM/yyyy' }; @{ N = 'Inf'; T = 'Arquivo INF'; P = 10 }) ''
    $ui.GradeDrivers.AutoSizeRowsMode = 'None'; $ui.GradeDrivers.DefaultCellStyle.WrapMode = 'False'   # lista longa: linhas simples abrem mais rápido
    $filtro = New-Object System.Windows.Forms.FlowLayoutPanel
    $filtro.Dock = 'Top'; $filtro.AutoSize = $true; $filtro.Padding = & $margem 0 0 0 8
    $rot = New-Object System.Windows.Forms.Label
    $rot.Text = 'Filtrar:'; $rot.AutoSize = $true; $rot.Margin = & $margem 0 5 4 3
    $ui.Filtro = New-Object System.Windows.Forms.TextBox
    $ui.Filtro.Width = & $px 260; $ui.Filtro.BorderStyle = 'FixedSingle'; $ui.Filtro.BackColor = $T::Cartao; $ui.Filtro.ForeColor = $T::Texto
    $ui.Filtro.Add_TextChanged({ Invoke-Seguro { Update-GradeDrivers } })
    $ui.OcultarMs = New-Object System.Windows.Forms.CheckBox
    $ui.OcultarMs.Text = 'Ocultar drivers genéricos da Microsoft'; $ui.OcultarMs.AutoSize = $true; $ui.OcultarMs.Margin = & $margem 14 4 3 3
    $ui.OcultarMs.Add_CheckedChanged({ Invoke-Seguro { Update-GradeDrivers } })
    $ui.ContagemDrivers = New-Object System.Windows.Forms.Label
    $ui.ContagemDrivers.AutoSize = $true; $ui.ContagemDrivers.ForeColor = $T::Suave; $ui.ContagemDrivers.Margin = & $margem 14 5 3 3
    $filtro.Controls.AddRange([System.Windows.Forms.Control[]]@($rot, $ui.Filtro, $ui.OcultarMs, $ui.ContagemDrivers))
    $pg = & $novaAba 'Todos os drivers' '' (& $emoldurar $ui.GradeDrivers) $null $dentro
    $pg.Controls.Add($filtro)

    $ui.GradeFontes = & $novaGrade @(
        @{ N = 'Fabricante'; T = 'Fabricante'; P = 11 }; @{ N = 'Para'; T = 'Usado para'; P = 28 }; @{ N = 'Ferramenta'; T = 'Ferramenta oficial'; P = 20 }
        @{ N = 'Instalada'; T = 'Já instalada?'; P = 10 }; @{ N = 'Url'; T = 'Site oficial'; P = 22 }; @{ N = 'Obs'; T = 'Observação'; P = 22 }) ''
    $ui.GradeFontes.Columns['Url'].DefaultCellStyle.WrapMode = 'False'
    $ui.GradeFontes.Add_CellDoubleClick({ param($s, $e) if ($e.RowIndex -ge 0) { Invoke-Seguro { Open-SiteOficial $script:UI.GradeFontes.Rows[$e.RowIndex].Tag } } })
    $bFon = New-Botao 'Abrir site oficial selecionado' { Invoke-Seguro { $r = $script:UI.GradeFontes.CurrentRow; Open-SiteOficial $(if ($r) { $r.Tag } else { $null }) } } -Principal
    [void](& $novaAba 'Sites oficiais' 'O Windows Update é consultado automaticamente. Os fabricantes não oferecem consulta automática confiável, então aqui estão os sites e ferramentas oficiais deles. Nada de sites de terceiros.' (& $emoldurar $ui.GradeFontes) @($bFon) $dentro)
    foreach ($p in $dentro.TabPages) {
        $b = New-Botao $p.Text { $script:UI.AbasDrivers.Ir($this.Tag) }
        $b.Tag = $p; $b.Selecionado = ($p -eq $dentro.TabPages[0]); $b.Margin = & $margem 0 0 8 4
        $ui.Segmentos.Add($b); $seg.Controls.Add($b)
    }
}
