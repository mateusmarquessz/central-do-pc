# Diagnóstico: salva capturas das telas e o relatório, sem mudar nada.

function Complete-Autoteste {
    try {
        $foto = {
            param($nome, $f = $script:UI.Form)
            $f.Refresh(); [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 400   # tempo para o Windows terminar de redesenhar
            $bmp = [CentralDoPC.Tema]::Foto($f)
            $bmp.Save((Join-Path $Autoteste "$nome.png"), [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
        }
        Initialize-Medidor; Complete-Saude @(& $script:BlocoSaude $script:DiasSaude) $null
        $n = 0
        foreach ($aba in $script:UI.Abas.TabPages) {
            $n++; $script:UI.Abas.SelectedTab = $aba
            Update-Tudo; Update-Comparacao; Complete-Pendentes   # redesenha com a aba visível, como acontece depois de aplicar algo
            if ($aba -eq $script:UI.AbaMonitor) {
                $ate = (Get-Date).AddSeconds(8)   # espera algumas leituras para o gráfico aparecer
                while ($script:UI.Graficos.Cpu.Pontos -lt 5 -and (Get-Date) -lt $ate) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 100 }
            }
            if ($aba -ne $script:UI.AbaDrivers) { & $foto "aba_$n"; continue }
            for ($i = 0; $i -lt $script:UI.AbasDrivers.TabPages.Count; $i++) { $script:UI.AbasDrivers.SelectedIndex = $i; & $foto "aba_${n}_$($i + 1)" }
        }
        # O menu recolhido, sem guardar a preferência
        Set-MenuRecolhido $true
        foreach ($i in 0, 1) { $script:UI.Abas.SelectedIndex = $i; & $foto "menu_recolhido_$($i + 1)" }
        Set-MenuRecolhido $false
        foreach ($x in @('dialogo_1', 'Question', 'YesNo', "Aplicar 2 ajuste(s)?`n`n• Desligar os Widgets`n    Efeito: O painel de Widgets some da barra de tarefas.`n• Manter o Modo de Jogo ligado`n    Efeito: Nenhum conhecido.`n`nO valor original fica guardado na aba Desfazer."),
                       @('dialogo_2', 'Warning', 'YesNoCancel', ((1..60 | ForEach-Object { "Linha de teste $_" }) -join "`n"))) {
            $d = New-Dialogo $x[3] $x[1] $x[2]
            $d.StartPosition = 'Manual'; $d.Location = New-Object System.Drawing.Point(-20000, -20000); $d.Show()
            & $foto $x[0] $d
            $d.Close(); $d.Dispose()
        }
        [void](New-Relatorio)
        Write-Log 'Autoteste concluído.' 'OK'
    }
    catch { Write-Log "Autoteste falhou: $($_.Exception.Message)" 'ERRO' }
    $script:UI.Form.Close()
}
