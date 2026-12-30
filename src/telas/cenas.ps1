# Que animação aparece em cada trabalho em segundo plano, e em que tabela.

# A chave é a função que recebe o resultado do trabalho. Ate = 'linhas' deixa a cena até a tabela ser preenchida.
$script:CenasDaTarefa = @{
    'Complete-Analise'        = @(
        @{ Grade = 'GradeAnalise'; Tipo = 'pecas'; Titulo = 'Analisando o PC'; Texto = 'Olhando processador, memória, placa de vídeo, disco e Windows.' }
        @{ Grade = 'GradeUpgrades'; Tipo = 'upgrade'; Titulo = 'Montando o seu próximo PC'; Texto = 'Conferindo o que a sua placa-mãe aceita e o que vale trocar primeiro.' }
        @{ Grade = 'GradeOtim'; Tipo = 'ajustes'; Titulo = 'Vendo como o Windows está ajustado'; Texto = 'Por enquanto é só leitura: nada muda sem você confirmar.'; Ate = 'linhas' }
        @{ Grade = 'GradeInicio'; Tipo = 'partida'; Titulo = 'Vendo quem abre junto com o Windows'; Texto = 'E quanta memória cada um usa.'; Ate = 'linhas' }
        @{ Grade = 'GradeApps'; Tipo = 'apps'; Titulo = 'Separando os aplicativos do Windows'; Texto = 'Só entram na lista os que podem sair sem quebrar nada.'; Ate = 'linhas' }
        @{ Grade = 'GradeOpcoes'; Tipo = 'upgrade'; Titulo = 'Separando as peças que cabem no seu PC'; Texto = 'Processador, memória, placa de vídeo, disco e monitor.' })
    'Complete-ListaJogo'      = @(@{ Grade = 'GradeJogo'; Tipo = 'jogo'; Modo = 'procurar'; Titulo = 'Vendo os programas abertos'; Texto = 'E quanta memória cada um devolve para o jogo.' })
    'Complete-FecharJogo'     = @(@{ Grade = 'GradeJogo'; Tipo = 'jogo'; Titulo = 'Abrindo espaço para o jogo'; Texto = 'Fechando os programas que você escolheu.' })
    'Complete-ReabrirJogo'    = @(@{ Grade = 'GradeJogo'; Tipo = 'jogo'; Modo = 'abrir'; Titulo = 'Trazendo os programas de volta'; Texto = 'O jogo acabou, tudo volta para o lugar.' })
    'Complete-Escaneamento'   = @(
        @{ Grade = 'GradeComparacao'; Tipo = 'drivers'; Titulo = 'Conferindo os drivers'; Texto = 'Vendo a versão instalada de cada peça.' }
        @{ Grade = 'GradeDrivers'; Tipo = 'drivers'; Titulo = 'Conferindo os drivers'; Texto = 'Vendo a versão instalada de cada peça.' })
    'Complete-VerificacaoWU'  = @(@{ Grade = 'GradeComparacao'; Tipo = 'drivers'; Titulo = 'Procurando drivers mais novos'; Texto = 'Perguntando ao Windows Update. Pode levar alguns minutos.' })
    'Complete-ListaLimpeza'   = @(@{ Grade = 'GradeLimpeza'; Tipo = 'limpeza'; Titulo = 'Procurando sujeira'; Texto = 'Medindo o que dá para limpar. Nada é apagado agora.' })
    'Complete-Limpeza'        = @(@{ Grade = 'GradeLimpeza'; Tipo = 'limpeza'; Titulo = 'Varrendo'; Texto = 'Apagando só o que você marcou.' })
    'Complete-Espaco'         = @(
        @{ Grade = 'GradeEspaco'; Tipo = 'disco'; Titulo = 'Medindo jogos e pastas'; Texto = 'Passando por todos os discos. Pode levar um minuto.' }
        @{ Grade = 'GradeArquivos'; Tipo = 'disco'; Titulo = 'Procurando os maiores arquivos'; Texto = 'Passando por todos os discos. Pode levar um minuto.' })
    'Complete-TesteInternet'  = @(@{ Grade = 'GradeInternet'; Tipo = 'rede'; Titulo = 'Procurando a conexão'; Texto = 'Do PC ao roteador, do roteador ao mundo.' })
    'Complete-Saude'          = @(@{ Grade = 'GradeSaude'; Tipo = 'saude'; Titulo = 'Ouvindo o coração do PC'; Texto = 'Lendo o desgaste dos discos e os erros que o Windows registrou.' })
    'Complete-TesteRam'       = @(@{ Grade = 'GradeRam'; Tipo = 'memoria'; Titulo = 'Testando a memória'; Texto = 'Azul grava, verde confere se voltou igual. Dá para usar o PC enquanto isso.' })
    'Complete-LeituraRam'     = @(@{ Grade = 'GradeRam'; Tipo = 'memoria'; Titulo = 'Procurando o último teste do Windows'; Texto = 'Vendo se ele já testou a memória inteira.' })
    'Complete-Medir'          = @(@{ Grade = 'GradeMedicoes'; Tipo = 'medir'; Titulo = 'Medindo por 10 segundos'; Texto = 'Não mexa no PC, para a conta sair justa.' })
    'Complete-RemoverApps'    = @(@{ Grade = 'GradeApps'; Tipo = 'apps'; Modo = 'remover'; Titulo = 'Removendo aplicativos'; Texto = 'Só os que você marcou.' })
}
# Com a janela de administrador trabalhando, a cena depende da tela em que a pessoa está.
$script:CenasElevado = @{
    'Otimizações'   = @{ Grade = 'GradeOtim'; Tipo = 'ajustes'; Titulo = 'Aplicando os ajustes' }
    'Inicialização' = @{ Grade = 'GradeInicio'; Tipo = 'partida'; Titulo = 'Mudando o que abre com o Windows' }
    'Drivers'       = @{ Grade = 'GradeComparacao'; Tipo = 'drivers'; Titulo = 'Instalando os drivers' }
    'Desfazer'      = @{ Grade = 'GradeDesfazer'; Tipo = 'voltar'; Titulo = 'Voltando ao que era antes' }
}

$script:CenasAbertas = @{}

# -Ja cobre na hora, sem esperar para ver se o trabalho é rápido.
function Show-Cena($Cena, [string]$Tarefa, [switch]$Ja) {
    $g = $script:UI[$Cena.Grade]
    if (-not $g -or -not $g.Parent) { return }
    if ($Cena.Ate -eq 'linhas' -and $g.RowCount) { return }   # essa tabela já tem o que mostrar
    if (-not $g.Cena) {
        $tudo = $g; while ($tudo.Parent -and $tudo.Parent -isnot [System.Windows.Forms.TabPage]) { $tudo = $tudo.Parent }   # cartões e tabela; o título e os botões ficam
        if (-not $tudo.Parent) { return }
        $g.Cena = New-Object CentralDoPC.Cena; $g.Cena.Alvo = $tudo
    }
    $g.Cena.Tag = if ($Cena.Ate) { $Cena.Ate } else { $Tarefa }
    $g.Cena.Mostrar($Cena.Tipo, $Cena.Titulo, [string]$Cena.Texto, [string]$Cena.Modo, ($g.RowCount -gt 0 -and -not $Ja))
    $script:CenasAbertas[$Cena.Grade] = $g.Cena
}

function Start-CenaTarefa([string]$Tarefa) {
    foreach ($c in $script:CenasDaTarefa[$Tarefa]) { if ($c) { Show-Cena $c $Tarefa } }
}

function Start-CenaElevado {
    $aba = if ($script:UI.Abas) { $script:UI.Abas.SelectedTab }
    $c = if ($aba) { $script:CenasElevado[$aba.Text] }
    if ($c) { $c.Texto = 'Acompanhe na janela de administrador.'; Show-Cena $c 'elevado' }
}

# Sem dizer a tarefa, encerra todas.
function Stop-CenaTarefa([string]$Tarefa) {
    foreach ($k in @($script:CenasAbertas.Keys)) { $c = $script:CenasAbertas[$k]; if (-not $Tarefa -or $c.Tag -eq $Tarefa) { $c.Parar(); $script:CenasAbertas.Remove($k) } }
}

# Durante o teste, a cena da internet acompanha o que está sendo medido.
function Update-CenaInternet($Teste) {
    $c = $script:UI.GradeInternet.Cena
    if (-not $c -or -not $c.Ativa -or -not $Teste) { return }
    $modo, $titulo, $texto = switch -Wildcard ($Teste.Etapa) {
        '*ping*'     { 'ping', 'Contando a ida e a volta', 'O pacote sai do PC, chega ao servidor e volta. É isso que dá o ping.' }
        '*download*' { 'baixar', 'Baixando o máximo que dá', "$(if ($Teste.Fora -and $Teste.Fora.Media -ge 0) { "Ping: $(Format-Ms $Teste.Fora.Media). " })Agora, quanto a sua internet entrega." }
        '*envio*'    { 'enviar', 'Enviando o máximo que dá', "$(if ($Teste.Baixar -gt 0) { "Download: $(Format-Mbps $Teste.Baixar). " })Agora no sentido contrário, do PC para fora." }
    }
    if ($modo) { $c.Modo = $modo; $c.Dizer($titulo, $texto) }
}

# No teste de RAM, mostra quanto já foi e se apareceu erro.
function Update-CenaRam($Teste) {
    $c = $script:UI.GradeRam.Cena
    if (-not $c -or -not $c.Ativa -or -not $Teste) { return }
    $c.Feito = $Teste.Feito
    if ($Teste.Erros -gt 0) { $c.Modo = 'erro' }
    $erros = if ($Teste.Erros -gt 1) { "$($Teste.Erros.ToString('N0')) erros" } elseif ($Teste.Erros) { '1 erro' } else { 'nenhum erro' }
    $c.Dizer($(if ($Teste.Cancelar) { 'Parando...' } else { "Testando a memória: $([int](100 * $Teste.Feito))%" }), "Azul grava, verde confere$(if ($Teste.Bytes -gt 0) { ". $(Format-Tamanho $Teste.Bytes) testados, $erros" }). Dá para usar o PC enquanto isso.")
}
