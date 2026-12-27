# Relatório em HTML e lista de drivers para o Excel.

function ConvertTo-HtmlSeguro($Texto) { [System.Net.WebUtility]::HtmlEncode([string]$Texto) }

function New-TabelaHtml([string[]]$Cabecalhos, [object[]]$Linhas) {
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('<table><thead><tr>')
    foreach ($c in $Cabecalhos) { [void]$sb.Append('<th>' + (ConvertTo-HtmlSeguro $c) + '</th>') }
    [void]$sb.Append('</tr></thead><tbody>')
    foreach ($l in $Linhas) {
        if (-not $l) { continue }
        [void]$sb.Append("<tr class='$($l.Classe)'>")
        foreach ($v in $l.Celulas) {
            $t = [string]$v
            if ($t -match '^https://') { [void]$sb.Append("<td><a href='$(ConvertTo-HtmlSeguro $t)'>$(ConvertTo-HtmlSeguro $t)</a></td>") }
            else { [void]$sb.Append('<td>' + (ConvertTo-HtmlSeguro $t) + '</td>') }
        }
        [void]$sb.Append('</tr>')
    }
    [void]$sb.Append('</tbody></table>')
    return $sb.ToString()
}

function New-LinhaHtml([string]$Classe, [object[]]$Celulas) { [pscustomobject]@{ Classe = $Classe; Celulas = $Celulas } }

function New-Relatorio {
    if (-not $script:Analise) { throw 'Analise o PC antes de gerar o relatório.' }
    Complete-Pendentes
    $arq = Join-Path $script:PastaBase ('Relatorios\relatorio_{0}.html' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    $css = ':root{color-scheme:light dark;--f:#f3f5f8;--c:#fff;--b:#dfe4eb;--t:#1a1e26;--s:#59626f;--d:#1f5fd6;--p:#c02b2b;--a:#8a5700;--o:#17713f}' +
           '@media(prefers-color-scheme:dark){:root{--f:#16181d;--c:#1e2128;--b:#2d323c;--t:#e9ebef;--s:#a0a8b5;--d:#5b9bff;--p:#ff7b7b;--a:#f2bc4b;--o:#4ccb8a}}' +
           'body{font:14px/1.5 "Segoe UI",Arial,sans-serif;max-width:1240px;margin:0 auto;padding:32px 24px;color:var(--t);background:var(--f)}h1{font-size:28px;font-weight:600;margin:0 0 4px}h2{font-size:18px;font-weight:600;margin:32px 0 10px}p{color:var(--s);margin:0 0 10px}a{color:var(--d)}' +
           'table{border-collapse:separate;border-spacing:0;width:100%;font-size:13px;background:var(--c);border:1px solid var(--b);border-radius:10px;overflow:hidden}th,td{padding:9px 12px;text-align:left;vertical-align:top;border-top:1px solid var(--b);overflow-wrap:break-word}thead th{border-top:0;color:var(--s);font-weight:400}' +
           'td:first-child{border-left:3px solid transparent}tr.Desatualizado td:first-child{border-left-color:var(--p)}tr.Atencao td:first-child{border-left-color:var(--a)}tr.EmDia td:first-child{border-left-color:var(--o)}tr.Instalado td:first-child{border-left-color:var(--d)}@media print{:root{color-scheme:light}}'
    $h = "<!DOCTYPE html><html lang='pt-BR'><head><meta charset='utf-8'><title>Relatório do PC</title><style>$css</style></head><body>"
    $h += "<h1>Relatório do PC</h1><p>Gerado em $(Get-Date -Format 'dd/MM/yyyy HH:mm') pelo $($script:NomeApp) $($script:VersaoApp). $(ConvertTo-HtmlSeguro $script:UI.Resumo.Text)</p>"
    $h += '<h2>Análise do PC</h2>' + (New-TabelaHtml @('Componente', 'O que você tem', 'Situação', 'O que isso significa') @($script:Parecer | ForEach-Object { New-LinhaHtml $_.Nivel @($_.Componente, $_.Tem, $script:NomeNivel[$_.Nivel], $_.Texto) }))
    if ($script:Monitor -and $script:Monitor.Ultima) {
        $h += '<h2>Temperaturas</h2>' + (New-TabelaHtml @('Componente', 'Agora', 'Máxima nesta sessão', 'Situação') @((Get-Temperaturas $script:Monitor.Ultima).Itens | ForEach-Object { New-LinhaHtml $_.Nivel @($_.Nome, "$($_.Valor.ToString('0')) °C", "$($script:Monitor.Maximos[$_.Medida].Valor.ToString('0')) °C", $_.Situacao) }))
    }
    if ($script:Saude) { $h += "<h2>Saúde do PC</h2><p>Últimos $($script:Saude.Dados.Dias) dias.</p>" + (New-TabelaHtml @('O que foi verificado', 'Resultado', 'Situação', 'O que isso significa') @($script:Saude.Linhas | ForEach-Object { New-LinhaHtml $_.Nivel @($_.Nome, $_.Tem, $script:NomeNivel[$_.Nivel], $_.Texto) })) }
    if ($script:Ram -and $script:Ram.Teste -and $script:Ram.Linhas) { $h += "<h2>Teste de RAM</h2><p>Feito em $($script:Ram.Quando.ToString('dd/MM/yyyy HH:mm')).</p>" + (New-TabelaHtml @('O que foi testado', 'Resultado', 'Situação', 'O que isso significa') @($script:Ram.Linhas | ForEach-Object { New-LinhaHtml $_.Nivel @($_.Nome, $_.Tem, $script:NomeNivel[$_.Nivel], $_.Texto) })) }
    if ($script:Internet -and $script:Internet.Linhas) { $h += "<h2>Internet</h2><p>Testada em $($script:Internet.Quando.ToString('dd/MM/yyyy HH:mm')).</p>" + (New-TabelaHtml @('O que foi medido', 'Resultado', 'Situação', 'O que isso significa') @($script:Internet.Linhas | ForEach-Object { New-LinhaHtml $_.Nivel @($_.Nome, $_.Tem, $script:NomeNivel[$_.Nivel], $_.Texto) })) }
    $h += '<h2>O que mais usava memória</h2>' + (New-TabelaHtml @('Programa', 'Processos', 'Memória (MB, aproximada)') @($script:Analise.Top | ForEach-Object { New-LinhaHtml '' @($_.Nome, $_.Qtd, $_.MB) }))
    $h += '<h2>Otimizações</h2>' + (New-TabelaHtml @('Ajuste', 'O que faz', 'Ganho', 'Efeito colateral', 'Situação') @($script:LinhasOtim | ForEach-Object { New-LinhaHtml $_.Nivel @($_.Item.Nome, $_.Item.Faz, $_.Item.Ganho, $_.Item.Efeito, $_.Situacao) }))
    $h += '<h2>Programas na inicialização</h2>' + (New-TabelaHtml @('Programa', 'Memória agora (MB)', 'Abre sozinho?') @($script:Analise.Inicio | ForEach-Object { New-LinhaHtml '' @($_.Nome, $_.MB, $(if ($_.Ativo) { 'Sim' } else { 'Não' })) }))
    $h += '<h2>Mudanças em vigor feitas pelo app</h2>'
    if ($script:Backup.Count) { $h += New-TabelaHtml @('Data', 'Item', 'Detalhe técnico') @($script:Backup | ForEach-Object { New-LinhaHtml '' @((Format-Data $_.Data), $_.Nome, $_.Chave) }) } else { $h += '<p>Nenhuma.</p>' }
    if ($script:Escaneamento) {
        $wu = if ($script:WUVerificado) { "Windows Update consultado em $($script:DataVerificacaoWU.ToString('dd/MM/yyyy HH:mm'))." } else { 'O Windows Update não foi consultado nesta sessão.' }
        $h += "<h2>Drivers: instalado x mais recente</h2><p>$wu</p>" + (New-TabelaHtml @('Categoria', 'Dispositivo', 'Versão instalada', 'Data', 'Versão mais recente', 'Data', 'Situação') @($script:LinhasComparacao | ForEach-Object { New-LinhaHtml $_.Nivel @($_.Categoria, $_.Dispositivo, $_.VersaoInstalada, (Format-Data $_.DataInstalada), $_.VersaoNova, (Format-Data $_.DataNova), $_.Status) }))
        $h += '<h2>Drivers instalados pelo app nesta sessão</h2>'
        if ($script:Instalacoes.Count) {
            $h += "<p>$(ConvertTo-HtmlSeguro ($script:PontosRestauracao -join ' '))</p>" + (New-TabelaHtml @('Dispositivo', 'Versão anterior', 'Versão nova', 'Resultado', 'Código') @($script:Instalacoes | ForEach-Object { New-LinhaHtml $(if ($_.Sucesso) { 'EmDia' } else { 'Desatualizado' }) @($_.Dispositivo, $_.VersaoAnterior, $_.VersaoNova, $_.Resultado, $_.Codigo) }))
        } else { $h += '<p>Nenhum.</p>' }
        $h += '<h2>Sites oficiais dos fabricantes</h2>' + (New-TabelaHtml @('Fabricante', 'Usado para', 'Ferramenta oficial', 'Já instalada?', 'Site') @($script:LinhasFontes | ForEach-Object { New-LinhaHtml '' @($_.Fabricante, ($_.Para -join '; '), $_.Ferramenta, $_.Instalada, $_.Url) }))
        $h += '<h2>Todos os drivers</h2>' + (New-TabelaHtml @('Dispositivo', 'Classe', 'Fabricante', 'Provedor', 'Versão', 'Data') @($script:Escaneamento.Drivers | Sort-Object Classe, Dispositivo | ForEach-Object { New-LinhaHtml $(if ($_.SemDriver) { 'Desatualizado' } else { '' }) @($_.Dispositivo, $_.Classe, $_.Fabricante, $_.Provedor, $_.Versao, (Format-Data $_.Data)) }))
        $script:Escaneamento.Drivers | Select-Object Dispositivo, Classe, Fabricante, Provedor, Versao, @{ n = 'Data'; e = { Format-Data $_.Data } }, Inf, DeviceID |
            Export-Csv -LiteralPath ($arq -replace 'relatorio_(\d+_\d+)\.html$', 'drivers_$1.csv') -NoTypeInformation -Delimiter ';' -Encoding UTF8
    }
    [System.IO.File]::WriteAllText($arq, "$h</body></html>", (New-Object System.Text.UTF8Encoding($true)))
    Write-Log "Relatório gerado: $arq" 'OK'
    return $arq
}
