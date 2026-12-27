# Pastas e valores iniciais do app.

function Initialize-App {
    $script:PastaBase = if ($Autoteste) { $Autoteste } else { Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'CentralDoPC' }
    foreach ($s in 'Logs', 'Relatorios', 'Temp', 'Backup') { [void](New-Item -ItemType Directory -Force -Path (Join-Path $script:PastaBase $s)) }
    $script:ArquivoLog = Join-Path $script:PastaBase ('Logs\log_{0}.txt' -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    $script:ArquivoBackup = Join-Path $script:PastaBase 'Backup\valores_originais.json'
    $script:NomeNivel = @{ Desatualizado = 'Problema'; Atencao = 'Atenção'; EmDia = 'Bom'; NaoVerificado = 'Informação'; Instalado = 'Atualizado' }
    $script:ArquivoJogo = Join-Path $script:PastaBase 'Backup\modo_jogo.json'
    $script:Jogo = @{ Escolhas = @(); Fechados = @(); Desde = $null; LiberadoMB = 0 }
    $script:AbertosJogo = @(); $script:PreenchendoJogo = $false
    $script:ArquivoMedicoes = Join-Path $script:PastaBase 'Backup\medicoes.json'
    $script:Medicoes = @{ Itens = @(); Antes = ''; Depois = '' }; $script:LigadaMedicao = $null
    $script:Limpeza = @(); $script:PreparoMonitor = $null; $script:OtimParcial = $null; $script:InicioLidos = 0
    $script:ArquivoPreferencias = Join-Path $script:PastaBase 'preferencias.json'
    Import-Preferencias
    $script:AvisosTemperatura = @{}; $script:Espaco = $null
    $script:Tarefas = New-Object System.Collections.ArrayList
    $script:Backup = New-Object System.Collections.Generic.List[object]
    $script:Analise = $null; $script:Parecer = @(); $script:LinhasOtim = @()
    $script:Ocupado = $false; $script:Elevado = $null
    $script:Escaneamento = $null; $script:Hardware = @(); $script:AtualizacoesWU = @(); $script:LinhasComparacao = @(); $script:LinhasFontes = @()
    $script:WUVerificado = $false; $script:AutotesteWU = $false; $script:IdsAtualizados = @{}
    $script:Instalacoes = New-Object System.Collections.Generic.List[object]
    $script:PontosRestauracao = New-Object System.Collections.Generic.List[string]
}
