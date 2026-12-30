# Central do PC

Um app só para cuidar do computador: mostra o que ele tem por dentro, deixa o Windows mais leve, atualiza os drivers, vigia a temperatura e acha o que ocupa espaço. Tudo em português, explicando o que cada coisa faz antes de mudar.

### [⬇ Baixar o instalador](https://github.com/mateusmarquessz/central-do-pc/raw/main/Instalar%20Central%20do%20PC.exe)

Para Windows 11 e Windows 10 de 64 bits. É um arquivo só, com o app inteiro dentro.

![Tela Análise do PC, com a situação de cada componente](imagens/analise.png)

**Como ele funciona**

- **Nada muda sem você confirmar.** O app mostra o que vai fazer e o efeito colateral de cada ajuste.
- **Dá para voltar atrás.** O valor antigo fica guardado na tela Desfazer, e um ponto de restauração é criado antes de mexer no sistema.
- **Drivers só de fonte oficial.** Nenhum site de terceiros é usado.
- **Não mexe na segurança.** Antivírus, firewall e o que os anti-cheats usam ficam como estão.

## Índice

- [O que dá para fazer](#o-que-dá-para-fazer)
- [Como instalar](#como-instalar)
- [As telas](#as-telas)
  - Dia a dia: [Análise do PC](#análise-do-pc) · [Monitor](#monitor) · [Modo Jogo](#modo-jogo) · [Internet](#internet)
  - Melhorar o PC: [Possíveis upgrades](#possíveis-upgrades) · [Otimizações](#otimizações) · [Inicialização](#inicialização) · [Limpeza](#limpeza) · [Aplicativos do Windows](#aplicativos-do-windows) · [Drivers](#drivers)
  - Acompanhar: [Saúde do PC](#saúde-do-pc) · [Teste de RAM](#teste-de-ram) · [Antes e depois](#antes-e-depois) · [Desfazer](#desfazer) · [Histórico](#histórico)
- [Aparência](#aparência)
- [O que ele não faz, de propósito](#o-que-ele-não-faz-de-propósito)
- [Perguntas comuns](#perguntas-comuns)
- [Para quem quer mexer no código](#para-quem-quer-mexer-no-código)

## O que dá para fazer

| Você quer | Tela |
| --- | --- |
| Saber se o PC está bem e o que pesa nele | [Análise do PC](#análise-do-pc) |
| Ver uso e temperatura enquanto joga, com aviso se esquentar | [Monitor](#monitor) |
| Fechar programas para sobrar memória para o jogo | [Modo Jogo](#modo-jogo) |
| Descobrir se a internet está ruim em casa ou no provedor | [Internet](#internet) |
| Saber que peça vale trocar e o que a placa-mãe aceita | [Possíveis upgrades](#possíveis-upgrades) |
| Deixar o Windows mais leve | [Otimizações](#otimizações) |
| Escolher o que abre junto com o Windows | [Inicialização](#inicialização) |
| Liberar espaço e achar o que ocupa o disco | [Limpeza](#limpeza) |
| Tirar apps que vieram com o Windows | [Aplicativos do Windows](#aplicativos-do-windows) |
| Atualizar drivers com segurança | [Drivers](#drivers) |
| Ver o desgaste do SSD e os erros do Windows | [Saúde do PC](#saúde-do-pc) |
| Descobrir se a memória está com defeito | [Teste de RAM](#teste-de-ram) |
| Provar se as mudanças valeram a pena | [Antes e depois](#antes-e-depois) |
| Voltar atrás | [Desfazer](#desfazer) |

## Como instalar

1. [Baixe o instalador](https://github.com/mateusmarquessz/central-do-pc/raw/main/Instalar%20Central%20do%20PC.exe) e dê duplo clique.
2. Se aparecer "O Windows protegeu o computador", clique em **Mais informações > Executar assim mesmo**. O aviso aparece porque o app não tem assinatura digital, que é paga.
3. Siga as etapas. O instalador confere se o PC tem o que precisa e, se um serviço do Windows estiver desligado, o botão **Corrigir** liga de novo, com a sua permissão.

| | |
| --- | --- |
| ![Etapa de boas-vindas do instalador](imagens/instalador_1_inicio.png) | ![Etapa que confere os requisitos](imagens/instalador_2_requisitos.png) |
| ![Etapa para escolher a pasta](imagens/instalador_3_pasta.png) | ![Etapa para escolher os atalhos](imagens/instalador_4_opcoes.png) |

- **Atualizar**: quando sai uma versão nova, o app avisa ao abrir. Clique em **Ver novidades e atualizar**. Quem tem a versão 3.1 ou mais antiga precisa baixar o instalador novo uma vez; ele atualiza na mesma pasta.
- **Desinstalar**: Configurações > Aplicativos > Aplicativos instalados > **Central do PC**. Os ajustes feitos no Windows continuam; para voltar atrás, use a tela **Desfazer** antes.
- **Usar sem instalar**: baixe o projeto inteiro em **Code > Download ZIP**, extraia e abra o **Iniciar Central do PC.cmd**. Serve também se o Windows bloquear o instalador sem dar opção.

<details>
<summary><b>Em que computador funciona</b></summary>

| Precisa ter | Para quê |
| --- | --- |
| Windows 11 ou 10 (versão 1809 ou mais nova), de 64 bits | O instalador é o mesmo, e o app se adapta. Ele foi testado num PC com Windows 11; a parte do Windows 10, só em simulação |
| Windows PowerShell 5.1 e .NET Framework 4.7.2 | Fazem o app rodar e desenham as janelas. Já vêm no Windows |
| Informações do sistema (WMI) | É de onde vem a análise do PC |
| Windows Update e internet | Só para procurar e instalar drivers |
| Ponto de restauração | Só para voltar atrás se algo der problema |

Processador AMD ou Intel e placa de vídeo de qualquer marca servem. Não funciona em Windows de 32 bits, Windows 7 ou 8, Mac e Linux, nem foi testado em PC com processador ARM.

</details>

![Faixa no alto do app avisando que saiu uma versão nova](imagens/atualizacao.png)

O que mudou em cada versão está em [Novidades](NOVIDADES.md).

## As telas

As imagens usam dados de exemplo em algumas telas.

### Análise do PC

É a primeira tela. Em uns 10 segundos, sem pedir administrador, ela olha processador, memória, placa de vídeo, monitor, disco, Windows e drivers.

- **Vermelho** é problema, **amarelo** merece atenção, **verde** está bom. O pior aparece primeiro.
- Cada linha explica o que aquilo significa, e a coluna **Resolver** abre a tela certa com um clique.
- A faixa **Temperatura geral** mostra se algo está esquentando.
- À direita ficam os programas que mais usam memória agora.
- **Possíveis upgrades** mostra o que vale trocar neste PC.
- **Gerar relatório** salva tudo em uma página que abre no navegador.

### Monitor

Uso do processador, da memória e da placa de vídeo a cada segundo, e as temperaturas da placa de vídeo e do SSD.

![Tela Monitor, com os gráficos de uso e de temperatura](imagens/monitor.png)

- Deixe o app minimizado enquanto joga. Quando voltar, o gráfico e o **Máximo** mostram como foi.
- Dá para ver o último minuto, 10 minutos ou 1 hora. Passe o mouse no gráfico para ver a hora e o valor.
- As placas NVIDIA mostram também a memória de vídeo e a frequência. A temperatura do SSD aparece nos modelos NVMe e em parte dos SATA.

**Aviso de temperatura.** Se a placa de vídeo passar de 88 °C ou o SSD de 80 °C por 10 segundos, o app toca um som e mostra este quadro no canto da tela:

![Quadro de aviso: placa de vídeo a 90 °C](imagens/aviso.png)

Em jogos de tela cheia exclusiva talvez só o som apareça. O aviso pode ser desligado na própria tela.

A temperatura do processador fica de fora: para ler o sensor dele é preciso instalar um driver no núcleo do Windows, e os anti-cheats podem bloquear.

### Modo Jogo

Fecha os programas que você marcar, para sobrar memória para o jogo, e reabre depois.

![Tela Modo Jogo, com a lista de programas que podem ser fechados](imagens/modo_jogo.png)

1. Antes de jogar, marque o que pode fechar. O app lembra da escolha na próxima vez.
2. Clique em **Ligar Modo Jogo** e confirme. Salve antes o que estiver aberto nesses programas.
3. Quando terminar, clique em **Reabrir programas**. Funciona mesmo se você fechou o app ou reiniciou o PC.

**Pede para fechar** é como clicar no X. **Fecha direto** encerra programas que só vão para perto do relógio, como Discord e WhatsApp. Jogos, anti-cheats e drivers não aparecem na lista.

### Internet

Mostra se a internet está boa para jogar e onde está o problema: em casa ou no provedor.

![Tela Internet, com ping, perda de pacotes, download e envio](imagens/internet.png)

- Mede ping, perda de pacotes, variação do ping, ping com a internet ocupada, download e envio, em uns 25 segundos.
- Testa separado o caminho até o seu roteador. Se a falha já aparece ali, o problema é o cabo, o Wi-Fi ou o roteador.
- O teste completo usa até 600 MB. No 4G ou 5G, use **Só o ping**.
- A velocidade é medida com o servidor de testes da Cloudflare e o ping, com o endereço 1.1.1.1. Eles veem só o endereço da sua conexão, como qualquer site.

### Possíveis upgrades

O que vale trocar no PC, peça por peça, a partir da placa-mãe que ele tem. Ao abrir, as peças antigas saem do gabinete, as novas entram e aparece o resultado:

![Animação de Possíveis upgrades: processador, memória, placa de vídeo e SSD novos entram no gabinete e o desempenho sobe](imagens/animacao_upgrades.gif)

![Tela Possíveis upgrades, com o que trocar primeiro e a melhor opção de cada peça](imagens/upgrades.png)

- **O que vale trocar** mostra o que mais compensa, do urgente ao que não precisa. **De graça** é o que dá para ganhar sem comprar nada, como um monitor rodando abaixo da taxa que aceita.
- **Conferir a lista** procura a página de compatibilidade no site da fabricante da placa-mãe.

Em **Escolher opções** você compara as peças que cabem no seu PC e marca as que quer. O app monta a sua lista, diz que fonte ela pede e avisa se algo não combina:

![Aba Escolher opções, com processadores e memórias para uma placa-mãe com DDR3](imagens/upgrades_opcoes.png)

- **Processador**: até cinco modelos por placa-mãe, do mais rápido ao mais em conta. Vai das placas atuais às antigas com DDR3, para quem ainda não quer trocar tudo.
- **Memória**: somar um pente igual ao que você tem ou trocar por um par maior, com o tipo certo e dentro do limite da placa.
- **Placa de vídeo**: pela resolução do monitor e pelo processador, com a fonte mínima de cada uma.
- **Notebook**: memória, SSD, monitor externo, bateria e o que ajuda a esquentar menos.

É uma indicação geral, com modelos conferidos em dezembro de 2026. Antes de comprar, confirme o modelo e a versão da BIOS na lista da fabricante, e veja a fonte e o espaço no gabinete: o Windows não informa os dois. O app não mostra preços nem promete FPS.

### Otimizações

Ajustes que deixam o Windows mais leve. Os recomendados já vêm marcados, mas nada muda até você clicar em **Aplicar** e confirmar.

![Tela Otimizações, com o efeito colateral de cada ajuste](imagens/otimizacoes.png)

Antes de aplicar, o app mostra o resumo do que vai mudar:

![Pergunta de confirmação antes de aplicar os ajustes](imagens/confirmacao.png)

<details>
<summary><b>Ver todos os ajustes e o que cada um causa</b></summary>

| Ajuste | Grupo | Ganho | Efeito colateral |
| --- | --- | --- | --- |
| Tirar resultados da internet da busca do Iniciar | Segundo plano | Médio | Pesquisar algo da web no Iniciar deixa de funcionar |
| Desligar os Widgets (pela tela do Windows, veja abaixo) | Segundo plano | Médio | O painel de Widgets some da barra de tarefas |
| Impedir o Edge de rodar sem estar aberto | Segundo plano | Médio | O Edge abre um pouco mais devagar e mostra "gerenciado pela organização" |
| Desligar a gravação de jogos do Windows | Jogos | Médio | Gravar com Win+Alt+R para de funcionar. NVIDIA, AMD, Steam e Discord continuam |
| Manter o Modo de Jogo ligado | Jogos | Baixo | Nenhum conhecido na maioria dos PCs |
| Plano de energia "Alto desempenho" | Jogos | Baixo | Gasta mais energia e esquenta mais. Evite em notebook |
| Parar propaganda e instalação automática de apps | Limpeza | Baixo | Nenhum |
| Tirar os destaques da caixa de busca | Limpeza | Baixo | Só o visual da busca muda |
| Não enviar atualizações para outros PCs | Rede | Baixo | Com vários PCs em casa, cada um baixa a sua atualização |
| Desligar as tarefas de "melhoria da experiência" | Privacidade | Baixo | Nenhum no uso diário |
| Reduzir a telemetria ao mínimo | Privacidade | Baixo | Quem usa o Windows Insider deixa de receber versões de teste |
| Desligar a transparência das janelas | Visual | Baixo | Visual mais simples |
| Desligar animações e abrir menus mais rápido | Visual | Sensação | O PC parece mais ágil, mas não ganha FPS |
| Desligar o serviço de impressão | Avançado | Baixo | Não imprime mais, nem para PDF |
| Desligar a indexação de arquivos | Avançado | Baixo | Procurar arquivos fica bem mais lento |

</details>

**Por que os Widgets aparecem como "Pelo Windows"?** O Windows 11 protege esse ajuste e não deixa outros programas mudarem. Dê duplo clique na linha: o app abre a tela certa, e você desliga **Widgets** ali. Na volta, ele confere e marca como já aplicado. No Windows 10, no lugar dos Widgets aparece **Notícias e interesses**, que você desliga pelo botão direito na barra de tarefas.

### Inicialização

Os programas que abrem junto com o Windows e quanta memória cada um usa.

![Tela Inicialização, com a memória usada por cada programa](imagens/inicializacao.png)

Desativar aqui é igual a fazer pelo Gerenciador de Tarefas: nada é desinstalado, o programa só deixa de abrir sozinho. O que é necessário, como a segurança do Windows e os anti-cheats, aparece como **Necessário** e não pode ser marcado.

### Limpeza

São três abas.

**Dá para limpar**: temporários com mais de 7 dias, relatórios de erro, cache da placa de vídeo, dos navegadores e do Discord, e a Lixeira. Só os dois primeiros vêm marcados.

![Aba Dá para limpar, com o tamanho e o efeito de cada item](imagens/limpeza.png)

**Jogos e pastas**: os que têm 1 GB ou mais, de todos os discos. Duplo clique entra na pasta e mostra o que há dentro.

![Aba Jogos e pastas, do maior para o menor](imagens/limpeza_pastas.png)

**Arquivos grandes**: os maiores do PC. O app diz quais são seus e você decide se apaga, e quais são de um programa ou do Windows.

![Aba Arquivos grandes, dizendo de quem é cada arquivo](imagens/limpeza_arquivos.png)

Nas abas de jogos, pastas e arquivos o app só mostra, não apaga. O que é limpo na primeira aba não volta, nem pela tela Desfazer. Limpar não deixa o PC mais rápido, a não ser que o disco esteja quase cheio.

### Aplicativos do Windows

Apps que vieram com o Windows e podem sair sem quebrar nada. Nenhum vem marcado.

![Tela Aplicativos do Windows, com os apps que podem ser removidos](imagens/aplicativos.png)

Remover limpa o menu Iniciar, mas quase não muda a velocidade. Para trazer de volta, a tela Desfazer abre a página certa da Loja.

### Drivers

Confere a versão instalada de cada driver e procura uma mais nova no Windows Update, onde os próprios fabricantes publicam.

![Tela Drivers, com a versão instalada e a mais recente](imagens/drivers.png)

- **Vermelho** tem versão mais nova, **amarelo** é opcional ou pede cuidado, **verde** está em dia.
- Instale os marcados, confirmando um a um, ou todos os desatualizados de uma vez.
- Antes de instalar, o app cria um **ponto de restauração**. Se não conseguir criar, nada é alterado.

A aba **Sites oficiais** mostra o site e a ferramenta certos de cada fabricante do seu PC:

![Aba Sites oficiais, com os fabricantes do PC](imagens/drivers_sites.png)

### Saúde do PC

O desgaste dos discos e o que o Windows registrou nos últimos 30 dias. O app só lê, não corrige sozinho.

![Tela Saúde do PC, com a vida útil do SSD e os erros recentes](imagens/saude.png)

- **Discos**: vida útil, quanto já foi gravado e horas de uso (nos SSDs NVMe). Nos outros discos vale o que o Windows diz.
- **Desligamentos inesperados**: toda vez que o Windows não foi encerrado, por falta de luz, travamento ou botão segurado.
- **Erros**: telas azuis, hardware, disco, placa de vídeo, programas que travaram e atualizações que falharam.

### Teste de RAM

Procura defeito na memória, causa comum de tela azul, travamento e desligamento sozinho.

![Tela Teste de RAM, com o resultado do teste](imagens/teste_ram.png)

- **Testar 1 minuto** ou **10 minutos**: grava valores na memória livre, lê de volta e confere. Dá para usar o PC, e seus arquivos não são tocados.
- O app só alcança a memória que está livre, e mostra quanto testou. Fechar programas antes aumenta essa parte.
- **Teste completo do Windows**: testa a memória inteira, mas precisa reiniciar. Depois, a tela mostra o resultado.
- Se achar erro, a tela diz o que fazer, passo a passo.

### Antes e depois

Mostra se as mudanças valeram a pena.

![Tela Antes e depois, comparando duas medições](imagens/antes_e_depois.png)

1. **Reinicie** o PC, espere 3 minutos sem abrir nada e clique em **Medir agora**. Esse é o Antes.
2. Aplique os ajustes que quiser.
3. Reinicie, espere 3 minutos e meça de novo. O app mostra a diferença de cada item.

Use **Reiniciar**, não Desligar: com a Inicialização rápida do Windows não dá para saber o tempo de ligar. O app não mede FPS.

### Desfazer

Tudo o que o app mudou e ainda está valendo, com o valor que havia antes. Funciona mesmo depois de reiniciar.

![Tela Desfazer, com os ajustes que podem voltar atrás](imagens/desfazer.png)

- **Drivers**: Gerenciador de Dispositivos > botão direito no dispositivo > Propriedades > Driver > **Reverter Driver**.
- **Último recurso**: Win+R, `rstrui`, e escolha o ponto "Central do PC dd/mm/aaaa hh:mm".

### Histórico

Tudo o que o app verificou e mudou, com data e hora.

![Tela Histórico, com o registro da sessão](imagens/historico.png)

## Aparência

O tema claro ou escuro é o do Windows, e o botão ☰ recolhe o menu e deixa só os ícones.

| Tema claro | Menu recolhido |
| --- | --- |
| ![Tela Análise no tema claro](imagens/tema_claro.png) | ![Tela Análise com o menu recolhido](imagens/menu_recolhido.png) |

Enquanto trabalha, cada tela dá lugar a uma animação do que está fazendo e, no fim, mostra o resultado. Na Internet, os pacotes mudam de direção entre ping, download e envio. No Teste de RAM, o azul grava e o verde confere.

![Animações de carregamento: Internet, Análise do PC, Limpeza, Drivers, Saúde do PC e Modo Jogo](imagens/animacoes.gif)

Elas param quando a janela está minimizada ou em outra tela, e ficam paradas se os efeitos de animação do Windows estiverem desligados.

## O que ele não faz, de propósito

- Não desliga antivírus, firewall, UAC, Windows Update nem a integridade de memória. Isso deixaria o PC exposto, e anti-cheats como Vanguard e FACEIT dependem de proteções do Windows.
- Não desliga o SysMain nem mexe no arquivo de paginação: em PC com SSD isso não traz ganho e pode piorar.
- Não promete mais FPS. O ganho maior vem de ter menos programas abertos ocupando memória.

## Perguntas comuns

**Precisa de administrador?** Só na hora de aplicar um ajuste que precise ou de instalar um driver. O Windows pergunta antes.

**Não consegui criar o ponto de restauração.** A Proteção do Sistema deve estar desligada, e o app oferece ligar. Para fazer na mão: Win+R > `sysdm.cpl` > **Proteção do Sistema** > `C:` > **Configurar** > **Ativar a proteção do sistema**.

**O site da NVIDIA ou da AMD tem driver mais novo que o Windows Update.** É normal, eles publicam primeiro no próprio site. Use a ferramenta oficial deles se quiser o mais recente.

**A consulta ao Windows Update deu erro.** Confira a internet e se o serviço **Windows Update** está ativo (Win+R > `services.msc`).

**O app usa a internet para quê?** Ao abrir, ele lê um arquivo aqui do GitHub para saber se saiu versão nova. O GitHub vê só o endereço da sua conexão, como qualquer site. Fora isso, só quando você testa a internet ou procura drivers.

**Tenho o Windows 10. Vale a pena?** O app funciona igual, mas o suporte normal do Windows 10 acabou em outubro de 2025. Para receber correções de segurança até outubro de 2027, inscreva o PC no programa ESU, no Windows Update. A tela Análise do PC lembra disso.

**Onde ficam os arquivos do app?** Em `Documentos\CentralDoPC`: preferências, registros, relatórios e a pasta `Backup`. Não apague a `Backup`: é ela que permite desfazer os ajustes. Se for formatar, saiba que ela só serve para o Windows atual.

## Para quem quer mexer no código

O app é feito em PowerShell, com as janelas em Windows Forms e algumas partes em C#. Não precisa instalar nada para rodar: abra o `Iniciar Central do PC.cmd`.

| Pasta | O que tem |
| --- | --- |
| `CentralDoPC.ps1` | Só abre o app e carrega os módulos da pasta `src` |
| `src/nucleo` | Base usada por todos: log, administrador, ponto de restauração, aplicar e desfazer |
| `src/visual` | Cores, botões, tabelas, gráficos, avisos e animações |
| `src/recursos` | O que o app faz: análise, ajustes, drivers, Monitor, Internet, Saúde, Limpeza e os outros |
| `src/telas` | O que você vê: uma tela por arquivo |
| `instalador` | O código do instalador e o `criar.ps1`, que gera o `.exe` |
| `testes` | Conferem o app usando pastas, programas e chaves de mentira |
| `NOVIDADES.md` | O que mudou em cada versão. O `criar.ps1` monta com ele o `versao.json`, que o app lê para avisar |
| `imagens` | As imagens desta página |

Para criar uma função nova:

1. Crie um arquivo em `src/recursos` e outro em `src/telas`, salvos em **UTF-8 com BOM** (sem isso os acentos quebram).
2. Inclua os dois na lista `$script:Modulos` de `CentralDoPC.ps1`.
3. Chame a tela em `src/telas/janela.ps1`, junto das outras. Se ela tiver trabalho demorado, escolha a animação em `src/telas/cenas.ps1`.
4. Rode os testes:

   ```powershell
   powershell -ExecutionPolicy Bypass -File testes\rodar.ps1
   ```

5. Aumente a versão em `CentralDoPC.ps1`, escreva o que mudou em `NOVIDADES.md` e gere o instalador de novo:

   ```powershell
   powershell -ExecutionPolicy Bypass -File instalador\criar.ps1
   ```

   Envie juntos o `.exe` e o `versao.json`: é assim que quem já instalou recebe o aviso.
