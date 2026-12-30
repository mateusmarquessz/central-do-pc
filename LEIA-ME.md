# Central do PC

Um app só para cuidar do PC: analisa os componentes, deixa o Windows mais leve e atualiza os drivers.
Usa o PowerShell que já vem no Windows.

## Em que computador funciona

| Precisa ter | Para quê |
| --- | --- |
| Windows 11 ou 10 (versão 1809 ou mais nova), de 64 bits | O instalador é o mesmo, e o app se adapta. Ele foi testado num PC com Windows 11; a parte do Windows 10, só em simulação |
| Windows PowerShell 5.1 e .NET Framework 4.7.2 | Fazem o app rodar e desenham as janelas. Já vêm no Windows |
| Informações do sistema (WMI) | É de onde vem a análise do PC |
| Windows Update e internet | Só para procurar e instalar drivers |
| Ponto de restauração | Só para voltar atrás se algo der problema |

O instalador confere tudo na etapa **Requisitos**. Se um serviço do Windows estiver desligado, o botão **Corrigir** liga de novo,
com a sua permissão. Se faltar o .NET, ele abre a página da Microsoft. Processador AMD ou Intel e placa de vídeo de
qualquer marca servem. Não funciona em Windows de 32 bits, Windows 7 ou 8, Mac e Linux, nem foi testado em PC com processador ARM.

## Como instalar

1. Baixe o **Instalar Central do PC.exe**. É um arquivo só, com o app inteiro dentro.
2. Dê duplo clique nele e siga as etapas: veja se o PC tem o que precisa, escolha a pasta, os atalhos, confira o resumo e clique em **Instalar**.
   O Windows pede a sua permissão ao gravar em Arquivos de Programas.
   Se aparecer "O Windows protegeu o computador", clique em **Mais informações > Executar assim mesmo**.
3. Depois pode apagar o instalador. Se você não mudar a pasta, o app fica em `C:\Program Files\Central do PC`, para
   todos os usuários do PC. Numa pasta sua, fica só para o seu usuário e não pede permissão.

- **Atualizar**: quando sai uma versão nova, uma faixa aparece no alto do app. **Ver novidades e atualizar** baixa o instalador,
  confere e abre; ele atualiza na mesma pasta. Para procurar na hora, use o botão na tela **Histórico**. Para mudar de pasta,
  desinstale antes. Ao abrir, o app lê um arquivo no GitHub para saber se há versão nova; o GitHub vê só o endereço da conexão.
- **Desinstalar**: Configurações > Aplicativos > Aplicativos instalados > **Central do PC**. Os ajustes feitos no Windows
  continuam; se quiser voltar atrás, use a tela **Desfazer** antes.
- **O Windows bloqueou sem dar opção?** É o Controle Inteligente de Aplicativos, que barra programas sem assinatura paga.
  Nesse caso, baixe o projeto inteiro e use o **Iniciar Central do PC.cmd**, sem instalar.
- **Antes de formatar**: a pasta `Documentos\CentralDoPC` não vai junto. O backup do Desfazer só serve para o Windows atual.

## Como usar

1. Abra a **Central do PC** pelo atalho. Para usar sem instalar, dê duplo clique em **Iniciar Central do PC.cmd** (mantenha
   a pasta inteira junta).
   Ele abre sem pedir administrador e já começa a analisar o PC (uns 10 segundos).
   As telas ficam no menu da esquerda. O botão ☰ recolhe o menu e deixa só os ícones; o app lembra da sua escolha. O tema
   claro ou escuro é o do Windows. As animações de carregamento ficam paradas se os efeitos de animação do Windows estiverem
   desligados.
2. **Análise do PC**: processador, memória, placa de vídeo, monitor, disco, Windows, drivers e o que está usando memória
   agora. Vermelho é problema, amarelo merece atenção, verde está bom. A coluna **Resolver** abre a tela
   certa com um clique, e a faixa **Temperatura geral** mostra se algo está esquentando. O botão **Possíveis upgrades**
   mostra que peça vale trocar primeiro, e a aba **Escolher opções** traz os processadores que a placa-mãe aceita,
   a memória para somar ou trocar e as outras peças que cabem no PC ou no notebook.
3. **Inicialização**: marque o que não precisa abrir junto com o Windows e clique em **Desativar marcados**.
   Nada é desinstalado.
4. **Otimizações**: os recomendados já vêm marcados. Leia o "Efeito colateral", desmarque o que não quiser e clique em
   **Aplicar marcados**.
5. **Aplicativos do Windows**: remove apps que vieram com o Windows. Limpa o menu Iniciar, mas quase não muda a velocidade.
6. **Drivers**: clique em **Verificar drivers** (de alguns segundos a 5 minutos). Vermelho tem versão mais nova, amarelo é
   opcional, verde está em dia. Instale os marcados, confirmando um a um, ou todos os desatualizados de uma vez.
7. **Reinicie o PC** no final para tudo valer.

## Modo Jogo

1. Antes de jogar, abra **Modo Jogo** e marque o que pode fechar. O app lembra da escolha na próxima vez.
2. Clique em **Ligar Modo Jogo** e confirme. Salve antes o que estiver aberto nesses programas.
3. Quando terminar, clique em **Reabrir programas**. Funciona mesmo se você fechou o app ou reiniciou o PC.

**Pede para fechar** é como clicar no X: nada é forçado. **Fecha direto** encerra programas que só vão para perto do
relógio, como Discord e WhatsApp. Jogos, anti-cheats e drivers não aparecem na lista.

O Windows só pede permissão de administrador na hora de aplicar um ajuste que precise dela ou de instalar um driver.
Antes disso o app cria um **ponto de restauração**. Se não conseguir criar, nada é alterado.

## Monitor ao vivo

Mostra o uso do processador, da memória e da placa de vídeo a cada segundo, e as temperaturas da placa de vídeo e do SSD. A
medição começa quando o app abre. Deixe ele minimizado enquanto joga: quando voltar, o gráfico e o **Máximo** mostram como
foi. Passe o mouse no gráfico para ver a hora e o valor. A medição para quando você fecha o app, e nada fica gravado.

- A placa de vídeo pode ser de qualquer marca. As NVIDIA mostram também a memória de vídeo, a frequência e o consumo.
- A temperatura do SSD aparece nos modelos NVMe e em parte dos SATA, junto com a vida útil já usada.
- Em PCs que informam ao Windows o sensor da placa-mãe, ele aparece também.
- **Aviso de temperatura**: se a placa de vídeo passar de 88 °C ou o SSD de 80 °C por 10 segundos, o app toca um som e mostra
  um quadro no canto da tela, sem tirar você do jogo. Em jogos de tela cheia exclusiva talvez só o som apareça. O botão na tela
  Monitor liga e desliga, e a Central precisa estar aberta (pode ficar minimizada).
- A temperatura do processador fica de fora: para ler o sensor dele é preciso instalar um driver no núcleo do Windows, como
  fazem o HWMonitor e parecidos, e os anti-cheats podem bloquear.

## Internet

**Testar agora** mede em uns 25 segundos o ping, a perda de pacotes, a variação do ping, o ping com a internet ocupada, o
download e o envio. Testa também o caminho até o seu roteador: assim dá para saber se o problema está em casa ou no provedor.

- O teste completo usa até 600 MB. No 4G ou 5G, use **Só o ping**.
- A velocidade é medida com o servidor de testes da Cloudflare (o do site speed.cloudflare.com) e o ping, com 1.1.1.1. Eles veem
  só o endereço da sua conexão, como qualquer site. Nenhum dado do PC é enviado.
- Para um resultado justo, pare downloads e vídeos antes. O ping de cada jogo depende de onde fica o servidor dele.

## Saúde do PC

Mostra o desgaste dos discos e o que o Windows registrou nos últimos 30 dias: desligamentos inesperados, telas azuis, erros de
hardware, de disco e da placa de vídeo, programas que travaram e atualizações que falharam. O app só lê, não corrige sozinho.

- **Desligamento inesperado** é todo aquele em que o Windows não foi encerrado: falta de luz, travamento ou botão segurado.
- O desgaste aparece em SSDs NVMe. Nos outros discos vale o que o Windows diz.

## Teste de RAM

Procura defeito na memória, causa comum de tela azul, travamento e desligamento sozinho. **Testar 1 minuto** ou **10 minutos**
grava valores na memória livre, lê de volta e confere, sem tocar nos seus arquivos. O app mostra quanto conseguiu testar: o que
está em uso ele não alcança. O **Teste completo do Windows** testa a memória inteira, mas precisa reiniciar; depois, a tela
mostra o resultado. Se houver erro, ela diz o que fazer.

## Antes e depois

Mostra se as mudanças valeram a pena. Para a comparação ser justa, meça sempre do mesmo jeito:

1. **Reinicie** o PC, espere 3 minutos sem abrir nada, abra **Antes e depois** e clique em **Medir agora**. Esse é o Antes.
2. Aplique os ajustes que quiser.
3. Reinicie, espere 3 minutos e meça de novo. O app mostra a diferença de cada item.

- Use **Reiniciar**, não Desligar: com a Inicialização rápida do Windows não dá para saber o tempo de ligar.
- O tempo até a tela de entrada não conta a BIOS nem a senha.
- O app não mede FPS. Para isso, use o contador do próprio jogo ou da NVIDIA.

## Limpeza

- **Dá para limpar**: temporários com mais de 7 dias, relatórios de erro, cache da placa de vídeo, dos navegadores e do
  Discord, e a Lixeira. Só os dois primeiros vêm marcados, e nada é apagado sem confirmar.
- **Jogos e pastas**: os que têm 1 GB ou mais, de todos os discos. Duplo clique entra na pasta. O app só mostra, não apaga.
- **Arquivos grandes**: os maiores do PC, dizendo quais você pode decidir apagar e quais são de um programa ou do Windows.

O que é limpo não volta, nem pela tela Desfazer. Limpar não deixa o PC mais rápido, a não ser que o disco esteja quase cheio.
Limpar o cache da placa de vídeo pode fazer os jogos engasgarem na primeira vez.

## Como desfazer

- **Ajustes**: aba **Desfazer**. Funciona mesmo depois de fechar o app ou reiniciar.
- **Aplicativos removidos**: a mesma aba abre a página certa da Loja para reinstalar.
- **Drivers**: Gerenciador de Dispositivos > botão direito no dispositivo > Propriedades > Driver > **Reverter Driver**.
- **Último recurso**: Win+R, `rstrui`, e escolha o ponto "Central do PC dd/mm/aaaa hh:mm".

## De onde vêm os drivers

Só de fonte oficial. O app consulta e instala pelo **Windows Update**, onde os próprios fabricantes publicam. NVIDIA, AMD,
Intel, Realtek e os fabricantes de PC não oferecem uma consulta automática confiável; para eles, a aba
**Drivers > Sites oficiais** mostra o site e a ferramenta certos. Nenhum site de terceiros é usado.

## O que ele não faz, de propósito

- Não desliga antivírus, firewall, UAC, Windows Update nem a integridade de memória. Isso deixaria o PC exposto, e
  anti-cheats como Vanguard e FACEIT dependem de proteções do Windows.
- Não desliga o SysMain nem mexe no arquivo de paginação: em PC com SSD isso não traz ganho e pode piorar.
- Não promete mais FPS. O ganho maior vem de ter menos programas abertos ocupando memória.

## Perguntas comuns

**Por que os Widgets aparecem como "Pelo Windows"?** O Windows 11 protege esse ajuste e não deixa outros programas mudarem.
Dê duplo clique na linha: o app abre a tela certa, e você desliga **Widgets** ali.
No Windows 10, no lugar dos Widgets aparece **Notícias e interesses**, que você desliga pelo botão direito na barra de tarefas.

**Não consegui criar o ponto de restauração.** A Proteção do Sistema deve estar desligada. O app oferece ligar. Para fazer
na mão: Win+R > `sysdm.cpl` > **Proteção do Sistema** > `C:` > **Configurar** > **Ativar a proteção do sistema**.

**O site da NVIDIA ou da AMD tem driver mais novo que o Windows Update.** É normal, eles publicam primeiro no próprio site.
Use a ferramenta oficial deles se quiser o mais recente.

**A consulta ao Windows Update deu erro.** Confira a internet e se o serviço **Windows Update** está ativo
(Win+R > `services.msc`).

## Onde ficam os arquivos

Em `Documentos\CentralDoPC`: `preferencias.json` (o menu recolhido e o aviso de temperatura), `Logs`, `Relatorios` (HTML e uma lista de drivers que abre no Excel) e `Backup`.
**Não apague a pasta `Backup`**: é ela que permite desfazer os ajustes, e guarda as medições do Antes e depois.

## Como o código está organizado

`CentralDoPC.ps1` só abre o app e carrega os módulos da pasta `src`:

| Pasta | O que tem |
| --- | --- |
| `src/nucleo` | Base usada por todos: log, administrador, ponto de restauração, aplicar e desfazer |
| `src/visual` | Cores, botões, tabelas, avisos e animações |
| `src/recursos` | O que o app faz: análise, ajustes, drivers, Modo Jogo, Monitor, Internet, Saúde, Teste de RAM, Antes e depois, Limpeza, relatório |
| `src/telas` | O que você vê: uma tela por arquivo |
| `instalador` | O código do instalador e o `criar.ps1`, que gera o `.exe` |
| `testes` | Conferem tudo com pastas, programas e chaves de mentira |

A tela mostra e recebe os cliques, o recurso faz o trabalho e o núcleo serve a todos. Para criar uma função nova:

1. Crie um arquivo em `src/recursos` e outro em `src/telas`, salvos em **UTF-8 com BOM** (sem isso os acentos quebram).
2. Inclua os dois na lista `$script:Modulos` de `CentralDoPC.ps1`.
3. Chame a tela em `src/telas/janela.ps1`, junto das outras. Se ela tiver trabalho demorado, escolha a animação em `src/telas/cenas.ps1`.
4. Aumente a versão em `CentralDoPC.ps1`, escreva o que mudou em `NOVIDADES.md` e gere o instalador de novo:
   `powershell -ExecutionPolicy Bypass -File instalador\criar.ps1`
   Envie juntos o `.exe` e o `versao.json`: é assim que quem já instalou recebe o aviso.
5. Rode os testes (uns 2 minutos): `powershell -ExecutionPolicy Bypass -File testes\rodar.ps1`
