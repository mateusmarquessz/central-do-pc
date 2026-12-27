# Lista dos ajustes e dos aplicativos removíveis. A janela de administrador só aceita o que está aqui.

$cv  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion'
$pol = 'HKLM:\SOFTWARE\Policies\Microsoft'

# O painel de notícias da barra de tarefas: Widgets no Windows 11, Notícias e interesses no 10.
# O UCPD, uma proteção do Windows, recusa esta mudança vinda de scripts, mesmo com administrador. Com ele ligado, quem muda é a pessoa, no próprio Windows.
$script:Noticias = @(
    [pscustomobject]@{ Id = 'widgets'; Grupo = 'Segundo plano'; Nome = 'Desligar os Widgets'
        Faz = 'Desativa o painel de notícias e clima, que roda sobre o Edge em segundo plano.'
        Ganho = 'Médio'; Efeito = 'O painel de Widgets some da barra de tarefas.'; Rec = { $true }
        Protecao = 'UCPD'; Tela = 'ms-settings:taskbar'; Conferir = (New-AcaoReg "$cv\Explorer\Advanced" 'TaskbarDa' 0)
        PelaTela = 'O Windows só deixa mudar na tela dele. Dê duplo clique aqui e, em Itens da barra de tarefas, desligue Widgets.'
        Acoes = @(New-AcaoReg "$pol\Dsh" 'AllowNewsAndInterests' 0) }
    [pscustomobject]@{ Id = 'noticias'; Grupo = 'Segundo plano'; Nome = 'Desligar Notícias e interesses'
        Faz = 'Desativa o painel de notícias e clima da barra de tarefas, que baixa conteúdo o tempo todo.'
        Ganho = 'Médio'; Efeito = 'O clima e as notícias somem da barra de tarefas.'; Rec = { $true }
        Protecao = 'UCPD'; Tela = ''; Conferir = (New-AcaoReg "$cv\Feeds" 'ShellFeedsTaskbarViewMode' 2)
        PelaTela = 'O Windows só deixa mudar nele. Clique com o botão direito na barra de tarefas > Notícias e interesses > Desativar.'
        Acoes = @(New-AcaoReg "$pol\Windows\Windows Feeds" 'EnableFeeds' 0) }
)

# Rec = vem marcado como recomendado? Recebe a análise do PC, para adaptar aos componentes.
$script:Catalogo = @(
    [pscustomobject]@{ Id = 'buscaweb'; Grupo = 'Segundo plano'; Nome = 'Tirar resultados da internet da busca do Iniciar'
        Faz = 'A busca do menu Iniciar passa a procurar só no seu PC, sem carregar páginas do Bing junto.'
        Ganho = 'Médio'; Efeito = 'Pesquisar algo da web no Iniciar deixa de funcionar; use o navegador.'; Rec = { $true }
        Acoes = @(New-AcaoReg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1) }
    $script:Noticias[[int]$script:Win10]
    [pscustomobject]@{ Id = 'edge'; Grupo = 'Segundo plano'; Nome = 'Impedir o Edge de rodar sem estar aberto'
        Faz = 'Desliga o pré-carregamento do Edge no início e faz ele fechar de verdade quando você fecha.'
        Ganho = 'Médio'; Efeito = 'O Edge abre um pouco mais devagar e mostra "gerenciado pela organização".'; Rec = { $true }
        Acoes = @((New-AcaoReg "$pol\Edge" 'StartupBoostEnabled' 0), (New-AcaoReg "$pol\Edge" 'BackgroundModeEnabled' 0)) }
    [pscustomobject]@{ Id = 'gravacao'; Grupo = 'Jogos'; Nome = 'Desligar a gravação de jogos do Windows'
        Faz = 'Desativa a captura de tela e vídeo do Xbox, que pode usar a placa de vídeo durante o jogo.'
        Ganho = 'Médio'; Efeito = 'Gravar com Win+Alt+R para de funcionar. Overlay da NVIDIA/AMD, Steam e Discord continuam.'; Rec = { $true }
        Acoes = @((New-AcaoReg "$cv\GameDVR" 'AppCaptureEnabled' 0), (New-AcaoReg 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0)) }
    [pscustomobject]@{ Id = 'modojogo'; Grupo = 'Jogos'; Nome = 'Manter o Modo de Jogo ligado'
        Faz = 'O Windows dá prioridade ao jogo e segura tarefas de fundo enquanto você joga.'
        Ganho = 'Baixo'; Efeito = 'Nenhum conhecido na maioria dos PCs.'; Rec = { $true }
        Acoes = @(New-AcaoReg 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1) }
    [pscustomobject]@{ Id = 'energia'; Grupo = 'Jogos'; Nome = 'Plano de energia "Alto desempenho"'
        Faz = 'Mantém o processador em velocidade alta em vez de subir e descer conforme o uso.'
        Ganho = 'Baixo'; Efeito = 'Gasta mais energia e esquenta mais. Evite em notebook.'; Rec = { $false }
        Acoes = @(New-AcaoEnergia '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c') }
    [pscustomobject]@{ Id = 'sugestoes'; Grupo = 'Limpeza'; Nome = 'Parar propaganda e instalação automática de apps'
        Faz = 'Impede o Windows de instalar apps sugeridos sozinho e de mostrar dicas e propagandas.'
        Ganho = 'Baixo'; Efeito = 'Nenhum: você só para de ver sugestões.'; Rec = { $true }
        Acoes = @((New-AcaoReg "$cv\ContentDeliveryManager" 'SilentInstalledAppsEnabled' 0),
                  (New-AcaoReg "$cv\ContentDeliveryManager" 'SubscribedContent-338388Enabled' 0),
                  (New-AcaoReg "$cv\ContentDeliveryManager" 'SubscribedContent-338389Enabled' 0)) }
    [pscustomobject]@{ Id = 'destaques'; Grupo = 'Limpeza'; Nome = 'Tirar os destaques da caixa de busca'
        Faz = 'Remove as imagens e datas comemorativas que a busca baixa todo dia.'
        Ganho = 'Baixo'; Efeito = 'Nenhum: só o visual da busca muda.'; Rec = { $true }
        Acoes = @(New-AcaoReg "$cv\SearchSettings" 'IsDynamicSearchBoxEnabled' 0) }
    [pscustomobject]@{ Id = 'entrega'; Grupo = 'Rede'; Nome = 'Não enviar atualizações para outros PCs'
        Faz = 'O Windows Update baixa direto da Microsoft e para de usar sua internet para repassar a outros PCs.'
        Ganho = 'Baixo'; Efeito = 'Com vários PCs em casa, cada um baixa a sua própria atualização.'; Rec = { $true }
        Acoes = @(New-AcaoReg "$pol\Windows\DeliveryOptimization" 'DODownloadMode' 0) }
    [pscustomobject]@{ Id = 'ceip'; Grupo = 'Privacidade'; Nome = 'Desligar as tarefas de "melhoria da experiência"'
        Faz = 'Desativa duas tarefas agendadas que juntam dados de uso para mandar à Microsoft.'
        Ganho = 'Baixo'; Efeito = 'Nenhum no uso diário.'; Rec = { $true }
        Acoes = @((New-AcaoTarefa '\Microsoft\Windows\Customer Experience Improvement Program' 'Consolidator'),
                  (New-AcaoTarefa '\Microsoft\Windows\Customer Experience Improvement Program' 'UsbCeip')) }
    [pscustomobject]@{ Id = 'telemetria'; Grupo = 'Privacidade'; Nome = 'Reduzir a telemetria ao mínimo'
        Faz = 'Desativa o serviço de diagnóstico da Microsoft (DiagTrack) e limita o envio aos dados obrigatórios.'
        Ganho = 'Baixo'; Efeito = 'É mais privacidade que velocidade. Quem usa o Windows Insider deixa de receber versões de teste.'; Rec = { $false }
        Acoes = @((New-AcaoReg "$pol\Windows\DataCollection" 'AllowTelemetry' 1), (New-AcaoServico 'DiagTrack')) }
    [pscustomobject]@{ Id = 'transparencia'; Grupo = 'Visual'; Nome = 'Desligar a transparência das janelas'
        Faz = 'O Windows para de calcular o efeito de vidro no Iniciar, na barra e nas janelas.'
        Ganho = 'Baixo'; Efeito = 'Visual mais simples. Só faz diferença em PC com vídeo fraco ou pouca memória.'; Rec = { param($a) $a -and $a.RamGB -le 8 }
        Acoes = @(New-AcaoReg "$cv\Themes\Personalize" 'EnableTransparency' 0) }
    [pscustomobject]@{ Id = 'animacoes'; Grupo = 'Visual'; Nome = 'Desligar animações e abrir menus mais rápido'
        Faz = 'Janelas e barra deixam de deslizar, e os menus aparecem quase na hora.'
        Ganho = 'Sensação'; Efeito = 'Visual mais seco. O PC parece mais ágil, mas não ganha FPS.'; Rec = { param($a) $a -and $a.RamGB -le 8 }
        Acoes = @((New-AcaoReg 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' '0' 'String'),
                  (New-AcaoReg "$cv\Explorer\Advanced" 'TaskbarAnimations' 0),
                  (New-AcaoReg 'HKCU:\Control Panel\Desktop' 'MenuShowDelay' '100' 'String')) }
    [pscustomobject]@{ Id = 'impressora'; Grupo = 'Avançado'; Nome = 'Desligar o serviço de impressão'
        Faz = 'Desativa o serviço que gerencia impressoras.'
        Ganho = 'Baixo'; Efeito = 'NÃO imprime mais, nem para PDF. Só para quem nunca imprime.'; Rec = { $false }
        Acoes = @(New-AcaoServico 'Spooler') }
    [pscustomobject]@{ Id = 'indexacao'; Grupo = 'Avançado'; Nome = 'Desligar a indexação de arquivos'
        Faz = 'O Windows para de varrer seus arquivos em segundo plano para montar o índice da busca.'
        Ganho = 'Baixo'; Efeito = 'Procurar arquivos fica bem mais lento. Costuma compensar só em HD antigo.'; Rec = { $false }
        Acoes = @(New-AcaoServico 'WSearch') }
)

# Aplicativos do Windows que podem ser removidos sem quebrar nada (dá para reinstalar pela Loja).
$script:AppsRemoviveis = [ordered]@{
    'Clipchamp.Clipchamp'                    = 'Clipchamp|Editor de vídeo'
    'Microsoft.BingNews'                     = 'Notícias|Notícias da Microsoft'
    'Microsoft.BingWeather'                  = 'Clima|Previsão do tempo'
    'Microsoft.Copilot'                      = 'Copilot|Assistente de IA da Microsoft'
    'Microsoft.GetHelp'                      = 'Obter Ajuda|Suporte da Microsoft (alguns solucionadores de problemas do Windows usam este app)'
    'Microsoft.MicrosoftOfficeHub'           = 'Microsoft 365 Copilot|Atalho para o Office; não remove Word e Excel'
    'Microsoft.MicrosoftSolitaireCollection' = 'Solitaire|Jogos de cartas com propaganda'
    'Microsoft.OutlookForWindows'            = 'Outlook (novo)|E-mail; não remova se você usa'
    'Microsoft.PowerAutomateDesktop'         = 'Power Automate|Automação de tarefas'
    'Microsoft.Todos'                        = 'Microsoft To Do|Lista de tarefas'
    'Microsoft.WindowsFeedbackHub'           = 'Hub de Comentários|Envio de opiniões à Microsoft'
    'Microsoft.YourPhone'                    = 'Vincular ao Celular|Mostra o celular no PC; não remova se você usa'
    'MSTeams'                                = 'Microsoft Teams|Reuniões; não remova se você usa'
}
