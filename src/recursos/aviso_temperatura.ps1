# Decide quando avisar que um componente está muito quente.

$script:SegundosQuente = 10; $script:MinutosEntreAvisos = 10
$script:ConselhoTemperatura = @{
    Temp        = 'Se continuar assim, baixe os gráficos do jogo e veja se as ventoinhas giram e se a entrada de ar está livre.'
    TempDisco   = 'Pause cópias e downloads grandes. Se for comum, veja se o SSD tem dissipador e se passa ar por ele.'
    TempSistema = 'Veja se as ventoinhas do gabinete giram e se há poeira nas entradas de ar.'
}

# Recebe uma leitura por segundo e devolve o que merece aviso agora. Um pico rápido não conta: precisa ficar 10 segundos
# seguidos muito quente. Depois de avisar, só repete se esfriar e esquentar de novo ou se passarem 10 minutos.
function Get-AvisosTemperatura($Leitura) {
    foreach ($i in (Get-Temperaturas $Leitura).Itens) {
        $e = $script:AvisosTemperatura[$i.Medida]
        if (-not $e) { $e = $script:AvisosTemperatura[$i.Medida] = @{ Seguidas = 0; Avisou = $null } }
        if ($i.Nivel -ne 'Desatualizado') { $e.Seguidas = 0; if ($i.Nivel -eq 'EmDia') { $e.Avisou = $null }; continue }
        $e.Seguidas++
        if ($e.Seguidas -lt $script:SegundosQuente) { continue }
        if ($e.Avisou -and ($Leitura.Hora - $e.Avisou).TotalMinutes -lt $script:MinutosEntreAvisos) { continue }
        $e.Avisou = $Leitura.Hora
        $i
    }
}
