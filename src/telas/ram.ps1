# Tela Teste de RAM: procura defeito na memória.

function Start-TesteRam([int]$Segundos) {
    if ($script:Ocupado) { return }
    $antes = $script:Ram
    $script:Ram = [hashtable]::Synchronized(@{ Teste = $null; Windows = $antes.Windows; Lido = $true; Rodando = $true; Cancelar = $false; Quando = Get-Date; Linhas = @() })
    $script:UI.GradeRam.Rows.Clear(); $script:UI.GradeRam.Vazio = 'Testando. Dá para usar o PC, mas ele pode ficar mais lento.'
    Start-Fundo $script:BlocoRam 'Complete-TesteRam' 'Testando a memória RAM...' @($script:CodigoRam, $script:Ram, $Segundos)
    $script:UI.PararRam.Enabled = $true
    Update-AndamentoRam; $script:UI.RelogioRam.Start()
}

function Stop-TesteRam {
    if (-not $script:Ram.Rodando) { return }
    $script:Ram.Cancelar = $true; if ($script:Ram.Teste) { $script:Ram.Teste.Cancelar = $true }
    $script:UI.PararRam.Enabled = $false
}

function Update-AndamentoRam {
    $t = $script:Ram.Teste
    if ($t -and $script:Ram.Cancelar) { $t.Cancelar = $true }
    $script:UI.EstadoRam.ForeColor = [CentralDoPC.Tema]::Texto
    $script:UI.EstadoRam.Text = if (-not $t) { 'Preparando o teste...' } elseif ($t.Cancelar) { 'Parando...' } else { "$($t.Etapa)... $([int](100 * $t.Feito))%" }
    Update-CartoesRam $t
    $c = $script:UI.GradeRam.Cena
    if ($c -and $t) { $c.Feito = $t.Feito; if ($t.Erros -gt 0) { $c.Modo = 'erro' } }
}

function Update-CartoesRam($t) {
    $traco = [string][char]0x2013; $a = $script:Analise; $p = if ($a) { @($a.Pentes) } else { @() }; $w = $script:Ram.Windows
    $porLinha = @{}; foreach ($l in $script:Ram.Linhas) { $porLinha[$l.Nome] = $l }
    $dados = @{
        'Memória'          = @($(if ($a) { "$($a.RamGB) GB" } else { $traco }), $(if ($p.Count) { "$($p.Count) pente$(if ($p.Count -ne 1) { 's' }) a $($p[0].Atual) MT/s" } else { 'Neste PC' }), $null)
        'Testado'          = @($(if ($t -and $t.Bytes -gt 0) { Format-Tamanho $t.Bytes } else { $traco }), $(if ($t -and $t.Voltas) { "$($t.Voltas) volta$(if ($t.Voltas -ne 1) { 's' }) completa$(if ($t.Voltas -ne 1) { 's' })" } else { 'Da memória livre' }), $null)
        'Erros'            = @($(if ($t -and $t.Bytes -gt 0) { $t.Erros.ToString('N0') } else { $traco }), 'Encontrados pelo app', $porLinha['Teste do app'])
        'Teste completo'   = @($(if (-not $w) { 'Sem resultado' } elseif ($w.Id -in 1102, 1202) { 'Com erro' } elseif ($w.Id -in 1101, 1201) { 'Sem erro' } else { 'Não terminou' }), $(if ($w) { "Em $($w.Quando.ToString('dd/MM/yyyy'))" } else { 'Testa a memória inteira' }), $porLinha['Teste completo do Windows'])
    }
    foreach ($k in $dados.Keys) {
        $c = $script:UI.CartoesRam[$k]; $c.Valor, $c.Detalhe, $l = $dados[$k]; $c.Situacao = ''
        if ($l -and $l.Nivel -ne 'NaoVerificado') { $c.Situacao = $script:NomeNivel[$l.Nivel]; $c.Cor = $script:Cores[$l.Nivel] }
        $c.AccessibleName = "$($k): $($c.Valor), $($c.Detalhe). $($c.Situacao)"; $c.Invalidate()
    }
}

function Complete-TesteRam($Saida, $Erro) {
    $script:UI.RelogioRam.Stop(); $script:UI.PararRam.Enabled = $false; $script:Ram.Rodando = $false
    $t = $script:Ram.Teste
    if ($Erro -or -not $t) { $script:Ram.Teste = $null; Show-ResultadoRam; $script:UI.EstadoRam.Text = 'O teste parou antes de terminar.'; Show-Erro "Não consegui testar a memória: $Erro"; return }
    Show-ResultadoRam
    Write-Log @(@('Teste de RAM:') + @($script:Ram.Linhas | ForEach-Object { "  [$($script:NomeNivel[$_.Nivel])] $($_.Nome): $($_.Tem)" }))
    if ($t.Erros -gt 0) { Write-Log ('  Primeiro erro: gravou {0:X16} e leu {1:X16}.' -f $t.Esperado, $t.Veio) 'AVISO' }
}

function Complete-LeituraRam($Saida, $Erro) { Show-ResultadoRam }

function Show-ResultadoRam {
    $t = $script:Ram.Teste; $a = $script:Analise
    $linhas = @(Get-ParecerRam $t $script:Ram.Windows $(if ($a) { $a.RamTotalMB } else { 0 })); $script:Ram.Linhas = $linhas
    $g = $script:UI.GradeRam
    $g.Comecar()
    foreach ($l in $linhas) { Add-Linha $g @("$($l.Nome)`n$($l.Tem)", $script:NomeNivel[$l.Nivel], $l.Texto, $(if ($l.Url) { 'Testar tudo' } else { '' })) $l $l.Nivel }
    $g.Terminar()
    Update-CartoesRam $t
    $ruim = @($linhas | Where-Object Nivel -eq 'Desatualizado'); $e = $script:UI.EstadoRam
    if ($ruim) { $e.ForeColor = $script:Cores.Desatualizado; $e.Text = 'A memória tem defeito. Veja abaixo o que fazer.' }
    elseif (-not $t) { $e.ForeColor = [CentralDoPC.Tema]::Texto; $e.Text = $script:ConviteRam }
    elseif ($t.Voltas -lt 1) { $e.ForeColor = [CentralDoPC.Tema]::Texto; $e.Text = 'O teste não terminou.' }
    else { $e.ForeColor = $script:Cores.EmDia; $e.Text = "Nenhum erro na parte testada. Testado às $($script:Ram.Quando.ToString('HH:mm'))." }
}

# O teste do Windows só roda ao reiniciar. Quem escolhe a hora é a pessoa, na janela do próprio Windows.
function Open-TesteWindows {
    $txt = "Abrir o Diagnóstico de Memória do Windows?`n`nEle testa a memória inteira, mas precisa reiniciar o PC. Leva de 10 minutos a mais de uma hora, conforme a quantidade de memória.`n`n" +
           "1. Salve o que estiver aberto.`n2. Na janela do Windows, escolha reiniciar agora ou na próxima vez que ligar.`n3. Depois, volte a esta tela para ver o resultado."
    if ((Show-Mensagem $txt 'Question' 'YesNo') -ne 'Yes') { return }
    try { Start-Process (Join-Path $env:SystemRoot 'System32\MdSched.exe'); Write-Log 'Diagnóstico de Memória do Windows aberto.' }
    catch { [void](Show-Mensagem 'O teste do Windows não abriu: a permissão não foi concedida.' 'Warning') }
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaRam {
    $script:Ram = @{ Teste = $null; Windows = $null; Lido = $false; Rodando = $false; Linhas = @() }
    $script:ConviteRam = 'Feche o que puder antes: quanto mais memória livre, maior a parte testada.'
    $ui.CartoesRam = @{}
    $quatro = & $novosCartoes $ui.CartoesRam @(@('Memória', $script:GlifoRam), @('Testado', 0xE9D9), @('Erros', 0xE7BA), @('Teste completo', 0xE72C))
    $ui.GradeRam = & $novaGrade @(
        @{ N = 'Item'; T = 'O que foi testado'; P = 34; K = 'dupla' }; @{ N = 'Sit'; T = 'Situação'; P = 14; K = 'pilula' }; @{ N = 'Txt'; T = 'O que isso significa'; P = 52 }; @{ N = 'Acao'; T = 'Resolver'; P = 16; K = 'link'; M = 128 }) ''
    $ui.GradeRam.Vazio = 'Procurando o último resultado do Windows...'
    $ui.GradeRam.Add_CellClick({ param($s, $e) if ($e.RowIndex -ge 0 -and $e.ColumnIndex -ge 0 -and $s.Columns[$e.ColumnIndex].Name -eq 'Acao' -and $s.Rows[$e.RowIndex].Tag.Url) { Invoke-Seguro { Open-TesteWindows } } })
    $ui.EstadoRam = New-Rotulo $script:ConviteRam
    $ui.EstadoRam.Font = $T::Forte; $ui.EstadoRam.Padding = & $margem 0 0 0 10
    $painelR = New-Object System.Windows.Forms.Panel
    $painelR.Dock = 'Fill'
    $painelR.Controls.Add((& $emoldurar $ui.GradeRam)); $painelR.Controls.Add($quatro); $painelR.Controls.Add($ui.EstadoRam)
    $bRam = New-Botao 'Testar 1 minuto' { Invoke-Seguro { Start-TesteRam 60 } } -Principal
    $bRa2 = New-Botao 'Testar 10 minutos' { Invoke-Seguro { Start-TesteRam 600 } }
    $ui.PararRam = New-Botao 'Parar' { Invoke-Seguro { Stop-TesteRam } }; $ui.PararRam.Enabled = $false
    $bRaW = New-Botao 'Teste completo do Windows...' { Invoke-Seguro { Open-TesteWindows } }
    $ui.AbaRam = & $novaAba 'Teste de RAM' ('Procura defeito na memória, causa comum de tela azul, travamento e desligamento sozinho. O app testa a parte que está livre, sem mexer nos seus arquivos. ' +
        'Para testar a memória inteira, use o teste do Windows, que roda ao reiniciar.') $painelR @($bRam, $bRa2, $ui.PararRam, $bRaW)
    $ui.RelogioRam = New-Object System.Windows.Forms.Timer
    $ui.RelogioRam.Interval = 300
    $ui.RelogioRam.Add_Tick({ Invoke-Seguro { Update-AndamentoRam } })
    $form.Add_FormClosed({ $script:UI.RelogioRam.Stop(); $script:Ram.Cancelar = $true; if ($script:Ram.Teste) { $script:Ram.Teste.Cancelar = $true } })
    $abas.Add_SelectedIndexChanged({ if ($script:UI.Abas.SelectedTab -eq $script:UI.AbaRam -and -not $script:Ram.Rodando) { Invoke-Seguro { Update-CartoesRam $script:Ram.Teste; if (-not $script:Ram.Lido) { $script:Ram.Lido = $true; Start-Fundo $script:BlocoLerRam 'Complete-LeituraRam' 'Procurando o último teste do Windows...' @(, $script:Ram) } } } })
}
