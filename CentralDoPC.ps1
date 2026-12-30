#requires -Version 5.1
<#
.SYNOPSIS
    Central do PC: análise, otimização do Windows e drivers em um app só (interface em português).

.DESCRIPTION
    - Abre analisando o PC: processador, memória, vídeo, monitor, disco, Windows e o que está pesando agora.
    - Modo Jogo: fecha os programas que você escolher antes de jogar e reabre depois.
    - Monitor: uso do processador, da memória e da placa de vídeo ao vivo, com as temperaturas e os máximos.
      Avisa com som e um quadro no canto da tela se algo ficar muito quente.
    - Internet: ping, perda de pacotes e velocidade, e se o problema está em casa ou no provedor.
    - Teste de RAM: procura defeito na memória livre e abre o teste completo do Windows.
    - Saúde do PC: desgaste dos discos e erros que o Windows registrou nos últimos 30 dias.
    - Antes e depois: mede o PC antes e depois das mudanças e mostra a diferença.
    - Limpeza: apaga sobras conhecidas, só as que você marcar, e mostra as pastas e os arquivos que mais ocupam o disco.
    - Mostra ajustes que deixam o Windows mais leve, com ganho esperado e efeito colateral de cada um.
    - Mostra os programas que abrem junto com o Windows e quanta memória cada um usa agora.
    - Lista os drivers, compara com o Windows Update e instala os que você confirmar. Para o resto, aponta
      só a ferramenta/site oficial de cada fabricante.
    - Remove aplicativos que vieram com o Windows (só os que você marcar).
    - Guarda o valor ORIGINAL de tudo antes de mudar; a aba "Desfazer" devolve como estava.
    - Avisa quando sai uma versão nova e baixa o instalador, só se você confirmar.
    - Nunca mexe em antivírus, firewall, UAC, Windows Update ou integridade de memória.

    Roda SEM administrador. A permissão (UAC) só é pedida ao aplicar um ajuste que precise dela;
    nesse caso é criado antes um ponto de restauração.

.PARAMETER ArquivoTarefa
    Uso interno: executa as mudanças e instalações que exigem administrador.

.PARAMETER Autoteste
    Diagnóstico: analisa, salva capturas das abas e o relatório na pasta indicada e fecha. NÃO muda nada.

.PARAMETER Tema
    Auto (padrão) segue o tema claro ou escuro do Windows.
#>
[CmdletBinding()]
param(
    [string]$ArquivoTarefa,
    [string]$Autoteste,
    [ValidateSet('Auto', 'Claro', 'Escuro')][string]$Tema = 'Auto'
)

$ErrorActionPreference = 'Stop'
$script:CaminhoScript = $PSCommandPath
$script:PastaApp      = $PSScriptRoot
$script:NomeApp       = 'Central do PC'
$script:VersaoApp     = '3.5'
$script:ArquivoLog    = $null
$script:ModoElevado   = [bool]$ArquivoTarefa
$script:LinhasElevado = New-Object System.Collections.Generic.List[object]
$script:SidUsuario    = $null
$script:UI            = $null

# =====================================================================================
#  Módulos: cada arquivo de src cuida de uma coisa só
#    nucleo   = base usada por todos: log, administrador, ponto de restauração, desfazer
#    visual   = cores, botões, tabelas e avisos
#    recursos = o que o app faz: análise, ajustes, drivers, Modo Jogo, Monitor, Internet, Saúde, relatório
#    telas    = o que você vê: uma tela por arquivo
#  Arquivo novo em src só entra no app se estiver nesta lista. A ordem importa.
# =====================================================================================

$script:Modulos = @(
    'nucleo\comum', 'nucleo\preferencias', 'nucleo\ponto_restauracao', 'nucleo\segundo_plano', 'nucleo\acoes', 'nucleo\backup', 'nucleo\operacoes', 'nucleo\administrador', 'nucleo\inicio'
    'visual\tema', 'visual\cenas', 'visual\grafico', 'visual\aviso', 'visual\dialogos', 'visual\componentes'
    'recursos\catalogo', 'recursos\analise', 'recursos\upgrades', 'recursos\aplicativos', 'recursos\drivers_fontes', 'recursos\drivers_consulta', 'recursos\drivers_instalar', 'recursos\modo_jogo', 'recursos\monitor', 'recursos\sensores', 'recursos\aviso_temperatura', 'recursos\saude', 'recursos\internet', 'recursos\ram', 'recursos\atualizacao', 'recursos\medicoes', 'recursos\limpeza', 'recursos\espaco', 'recursos\relatorio', 'recursos\autoteste'
    'telas\cenas', 'telas\analise', 'telas\upgrades', 'telas\modo_jogo', 'telas\monitor', 'telas\internet', 'telas\saude', 'telas\ram', 'telas\atualizacao', 'telas\medicoes', 'telas\limpeza', 'telas\otimizacoes', 'telas\inicializacao', 'telas\aplicativos', 'telas\drivers', 'telas\desfazer', 'telas\log', 'telas\janela'
)
try { foreach ($moduloAtual in $script:Modulos) { . (Join-Path $PSScriptRoot "src\$moduloAtual.ps1") } }
catch {
    Add-Type -AssemblyName System.Windows.Forms
    [void][System.Windows.Forms.MessageBox]::Show("Não consegui carregar uma parte do app ($moduloAtual). Confira se a pasta src está junto do CentralDoPC.ps1.`n`n$($_.Exception.Message)", 'Central do PC', 'OK', 'Error')
    exit 1
}

# =====================================================================================
#  Ponto de entrada
# =====================================================================================

if ($ArquivoTarefa) { Invoke-ModoElevado $ArquivoTarefa; exit }
try { Start-Interface }
catch {
    Write-Log "Erro fatal: $($_.Exception.Message)" 'ERRO'
    Add-Type -AssemblyName System.Windows.Forms
    [void][System.Windows.Forms.MessageBox]::Show("A Central do PC encontrou um erro e precisa fechar:`n`n$($_.Exception.Message)", 'Central do PC', 'OK', 'Error')
    exit 1
}
