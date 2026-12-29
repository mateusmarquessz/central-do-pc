# Tela Internet: ping, perda de pacotes e velocidade.

function Start-TesteInternet([bool]$Velocidade) {
    if ($script:Ocupado) { return }
    $script:Internet = [hashtable]::Synchronized(@{ Teste = $null; Velocidade = $Velocidade; Quando = Get-Date })
    $script:UI.GradeInternet.Rows.Clear()
    $script:UI.GradeInternet.Vazio = 'Testando...'
    Start-Fundo $script:BlocoInternet 'Complete-TesteInternet' 'Testando a internet...' @($script:CodigoInternet, $script:Internet, $Velocidade)
    Update-AndamentoInternet
    $script:UI.RelogioInternet.Start()
}

# Durante o teste, mostra cada número assim que ele fica pronto.
function Update-AndamentoInternet {
    $t = $script:Internet.Teste
    $script:UI.EstadoInternet.ForeColor = [CentralDoPC.Tema]::Texto
    $script:UI.EstadoInternet.Text = "$(if ($t) { $t.Etapa } else { 'Preparando o teste' })..."
    Update-CartoesInternet $t
    Update-CenaInternet $t
}

function Update-CartoesInternet($t, $Linhas) {
    $traco = [string][char]0x2013; $f = if ($t) { $t.Fora }
    $dados = @{
        'Ping'             = @($(if ($f) { Format-Ms $f.Media } else { $traco }), $(if ($f -and $f.Media -ge 0) { "Varia $(Format-Ms $f.Variacao), pior $(Format-Ms $f.Pior)" } else { 'Tempo de resposta' }))
        'Perda de pacotes' = @($(if ($f -and $f.Media -ge 0) { "$($f.Perda.ToString('0'))%" } else { $traco }), $(if ($f -and $f.Media -ge 0) { "de $($f.Enviados) pacotes" } else { 'O que não chegou' }))
        'Download'         = @($(if ($t) { Format-Mbps $t.Baixar } else { $traco }), 'Velocidade para baixar')
        'Envio'            = @($(if ($t) { Format-Mbps $t.Enviar } else { $traco }), 'Velocidade para enviar')
    }
    foreach ($k in $dados.Keys) {
        $c = $script:UI.CartoesInternet[$k]; $c.Valor = $dados[$k][0]; $c.Detalhe = $dados[$k][1]; $c.Situacao = ''
        $l = $Linhas | Where-Object Nome -eq $k | Select-Object -First 1
        if ($l) { $c.Situacao = $script:NomeNivel[$l.Nivel]; $c.Cor = $script:Cores[$l.Nivel] }
        $c.AccessibleName = "$($k): $($c.Valor), $($c.Detalhe). $($c.Situacao)"; $c.Invalidate()
    }
}

function Complete-TesteInternet($Saida, $Erro) {
    $script:UI.RelogioInternet.Stop()
    $t = $script:Internet.Teste
    if ($Erro -or -not $t) { $script:Internet = $null; $script:UI.EstadoInternet.Text = 'O teste parou antes de terminar.'; Show-Erro "Não consegui testar a internet: $Erro"; return }
    $linhas = @(Get-ParecerInternet $t); $script:Internet.Linhas = $linhas
    $g = $script:UI.GradeInternet
    $g.Comecar()
    foreach ($l in $linhas) { Add-Linha $g @("$($l.Nome)`n$($l.Tem)", $script:NomeNivel[$l.Nivel], $l.Texto) $l $l.Nivel }
    $g.Terminar()
    Update-CartoesInternet $t $linhas
    $frase, $nivel = Get-ConclusaoInternet $linhas
    $usou = if ($t.Usados -gt 0) { " O teste usou $(Format-Tamanho $t.Usados)." }
    $script:UI.EstadoInternet.ForeColor = $script:Cores[$nivel]; $script:UI.EstadoInternet.Text = "$frase Testado às $($script:Internet.Quando.ToString('HH:mm')).$usou"
    if ($t.ErroVelocidade) { Write-Log "Teste de velocidade: $($t.ErroVelocidade)" 'AVISO' }
    Write-Log @(@('Teste de internet:') + @($linhas | ForEach-Object { "  [$($script:NomeNivel[$_.Nivel])] $($_.Nome): $($_.Tem)" }))
}

# Chamada com ponto por New-JanelaPrincipal, de onde vêm $ui, $novaAba, $novaGrade e os outros atalhos.
function Add-TelaInternet {
    $script:Internet = $null
    $ui.CartoesInternet = @{}
    $quatro = & $novosCartoes $ui.CartoesInternet @(@('Ping', 0xEC4A), @('Perda de pacotes', 0xE9CE), @('Download', 0xE896), @('Envio', 0xE898))
    $ui.GradeInternet = & $novaGrade @(@{ N = 'Item'; T = 'O que foi medido'; P = 34; K = 'dupla' }; @{ N = 'Sit'; T = 'Situação'; P = 14; K = 'pilula' }; @{ N = 'Txt'; T = 'O que isso significa'; P = 56 }) ''
    $ui.GradeInternet.Vazio = 'Clique em Testar agora. Leva uns 25 segundos.'
    $ui.EstadoInternet = New-Rotulo 'Para um resultado justo, pare downloads e vídeos antes.'
    $ui.EstadoInternet.Font = $T::Forte; $ui.EstadoInternet.Padding = & $margem 0 0 0 10
    $painelI = New-Object System.Windows.Forms.Panel
    $painelI.Dock = 'Fill'
    $painelI.Controls.Add((& $emoldurar $ui.GradeInternet)); $painelI.Controls.Add($quatro); $painelI.Controls.Add($ui.EstadoInternet)
    $bNet = New-Botao 'Testar agora' { Invoke-Seguro { Start-TesteInternet $true } } -Principal
    $bPin = New-Botao 'Só o ping' { Invoke-Seguro { Start-TesteInternet $false } }
    $ui.AbaInternet = & $novaAba 'Internet' ('Mostra se a internet está boa para jogar e onde está o problema: em casa ou no provedor. O teste completo usa até 600 MB, então ' +
        'evite no 4G ou 5G; Só o ping quase não gasta. A velocidade é medida com o servidor de testes da Cloudflare, que recebe só o endereço da sua conexão, como qualquer site.') $painelI @($bNet, $bPin)
    $ui.RelogioInternet = New-Object System.Windows.Forms.Timer
    $ui.RelogioInternet.Interval = 300
    $ui.RelogioInternet.Add_Tick({ Invoke-Seguro { Update-AndamentoInternet } })
    $form.Add_FormClosed({ $script:UI.RelogioInternet.Stop(); if ($script:Internet -and $script:Internet.Teste) { $script:Internet.Teste.Cancelar = $true } })
}
