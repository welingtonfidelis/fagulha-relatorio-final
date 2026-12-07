# Plano antes da história

**De 2026-12-06.** O usuário pediu um plano de trabalho para antes da Etapa 6, "o fim": a história, o colosso, o
estágio 5 e os dois finais (§22 do `RELATORIO-FINAL.md`). O plano junta três fontes:

- **A lista dele,** a §53.4 do relatório: 10 pedidos em aberto, e mais 3 que ele mandou depois do 5.6 (seção 4).
  Nenhum foi feito ainda.
- **Uma avaliação de game designer,** feita por um agente no modelo Fable em 2026-12-06. Ele leu o relatório, o
  código e cerca de 50 das 313 fotos de `tools/capturas`. Não jogou e não rodou o jogo. Cada achado dele vem
  marcado como **visto** (no código, no doc ou numa foto) ou **palpite**. Conferi no código os achados de números
  e de bugs que entram aqui.
- **O que ficou para trás** nas seções do relatório: a §50.5, a §66.11 e as §72 a §76.

Ele é um plano, não uma ordem. As decisões que são do usuário estão no fim (seção 4).

## 1. Como ler

Cada item tem um código, de onde veio, a prioridade e o custo:

- **De onde:** "pedido" é da lista dele (§53.4); "avaliação" é do game designer; "pendência" é do relatório.
- **Prioridade:** alta, média ou baixa.
- **Custo:** P (horas), M (um ou dois dias), G (vários dias).

Os blocos estão na ordem sugerida. A seção 3 diz onde entram o 5.5 e o 5.6, que ainda faltam na Etapa 5.

## 2. Os blocos

### Bloco A: base firme (antes de tudo)

Sem isso, nenhum teste no PC vale e tudo sobre desempenho é palpite.

- **A1. A biblioteca do Linux com conferência de versão.** Pendência §76 e avaliação 10.2. Alta, P.
  - Refazer a `.so` no PC, que ainda não tem o C++ das §73 a §76.
  - O C++ passa a dizer a versão dele, e o jogo confere ao abrir. Se não bater, aparece um aviso grande na tela.
    Hoje o GDScript se defende com `has_method` e roda a regra velha sem avisar.
- **A2. Uma prova de carga no PC.** Avaliação 9.1. Alta, P.
  - Uma cena com janela, a 1440p: 520 vivos na mistura do estágio 3, 1.500 carcaças, uma base de 300 muros e 20
    torres, 16 soldados e 3 máquinas.
  - Anotar o tempo de quadro médio, o pior 1%, os triângulos e as chamadas de desenho. A meta é 60 fps com 30% de
    folga.
  - Hoje só há a medida da Etapa 0 (insetos simples) e "40 bichos a 136 fps no Mac" (§28.4).
- **A3. Jogar o estágio 3 no PC.** Pendência §76. Alta, P.
  - Ver se os 6 s do monte bastam para chegar à saída do túnel e se a matriz é uma elite que se teme.
  - Ver a antiaérea: no teste, sozinha, ela derrubou as 4 vespas antes do mergulho.

### Bloco B: desempenho

É o maior risco do jogo. Pela conta do game designer (palpite até a A2 medir), cada inseto vivo tem de 7 a 9 mil
triângulos e cada carcaça de 6 a 10 mil. Não há nível de detalhe, todas as peças fazem sombra e a caixa do
MultiMesh nunca sai da tela.

- **B1. Carcaças baratas.** Avaliação 9.2 a, b e d. Alta, M. **Feito (relatório §84): a carcaça ficou com 750
  faces, e a GPU no PC caiu de 12,8 para 5,9 ms na vista do robô. O teto não precisou; a carcaça ficou sem sombra por escolha
  dele, e os vivos seguem com sombra.**
  - Uma malha própria para a carcaça, com 600 a 800 triângulos, sem sombra além de 30 m.
  - Um teto por orçamento, por exemplo 400 carcaças: a mais velha afunda no chão em 2 s.
  - Só os insetos de perto fazem sombra.
- **B2. Mandar ao MultiMesh só as instâncias usadas,** e não o buffer inteiro. Avaliação 9.2 e. Média, P. **Feito
  junto com a B6 (relatório §86): o desenho do enxame no PC caiu de 1,5 para 1,1 ms com 520 vivos.**
- **B3. Os prédios param de rodar à toa.** Avaliação 4.5 e 4.6. Média, M.
  - Hoje cada muro pergunta a vida ao C++ a cada quadro (300 muros, 300 chamadas). O C++ passa a devolver, por
    tick, só as estruturas cuja vida mudou. Muro, painel e poste desligam o `_process` fora de animação.
  - A luz "sem energia" de cada prédio fica invisível enquanto apagada.
- **B4. Miúdos do C++.** Avaliação 9.4 e 10.9. Baixa, P.
  - O hash espacial deixa de criar um vetor de 86 mil inteiros a cada tick.
  - Uma trava (`ERR_FAIL_COND`) no campo calculado na outra thread, para o próximo que mexer não quebrar.
- **B7. Menos chamadas de desenho na vista do drone.** Prova de carga (relatório §84). Alta, M.
  - Com a base cheia (300 muros, 20 torres), a vista do drone tem 8.000 chamadas de desenho e 12 mil objetos. A CPU
    de desenho leva 5,3 ms no PC, e o quadro cai para 44 fps, com a GPU em 8 ms.
  - Os muros são nós soltos, cada um com as suas malhas. Desenhá-los num MultiMesh (e juntar as peças repetidas das
    torres e dos painéis) deve cortar a maior parte.
  - **Medido e decidido (relatório §85):** no PC, os muros custam só 0,6 ms na vista do drone, e o MultiMesh ficou de
    fora. O maior gasto é a tropa (3,2 ms com os 16 soldados). As peças dos soldados foram juntadas por junta (o drone
    de 44 para 46 fps), e o resto fica para os modelos novos da tropa: **ele decidiu mudar os modelos da tropa na
    revisão geral dos modelos maduros (H9).** Ainda a ver: a sombra do sol custa 3,5 ms na vista do drone.
- **B5. Nível de detalhe completo por espécie.** Avaliação 9.2 c. Média, G.
  - Três malhas por espécie: inteira até 25 m, umas 1.500 faces até 80 m, umas 300 além disso. Só se a A2 pedir.

### Bloco C: bugs e riscos

- **C1. Insetos presos atrás da horda (o caso do gelo).** Pedido §53.4 e avaliação 10.5. Alta, M.
  - No campo de caminhos, as células sem caminho ganham a direção da célula boa mais perto. Hoje ficam com
    direção zero, e foi isso que prendeu a horda no alagado (§62).
  - Um vigia no C++: quem andou menos de 0,5 m em 4 s sem estar mordendo vai reto ao alvo por alguns segundos. Se
    seguir preso por 12 s, cava e sai na célula boa mais perto, com o visual do túnel que já existe.
  - Palpite do game designer: o relevo do gelo (cristas duras, pedras) pode ser a causa.
  - **Feito (relatório §90):** a reta só puxa quando concorda com o campo (era a oscilação da §81.4), as células
    sem caminho apontam para a boa mais perto, o caçador sem caminho segue a base, e um vigia em cada inseto (4 s
    parado: segue a seta da célula; 12 s: cava e sai adiante, sem passar por baixo de muro). A bússola marca os
    últimos 5. Teste em `tools/teste_presos.gd`.
- **C2. O erro "Invalid polygon" no log.** Pedido §53.4 e avaliação 10.6. Média, P.
  - Uma função única de polígono para as 17 chamadas (`hud_jogo.gd`, `vista_drone.gd`, `tela_fabrica.gd` e
    `roda_armas.gd`). Ela recusa área zero e desenha triângulos e quadriláteros sem triangular.
  - **Feito (relatório §88):** `Desenho2D.poligono`, nas 17 chamadas.
- **C3. A lista de presas bate no limite.** Avaliação 10.3, conferido. Alta, P.
  - O C++ persegue até 32 presas, e 12 coletores + 16 soldados + 3 máquinas + o robô dão 32. Mais um soldado (ou
    o estágio 4) e alguém é ignorado pela horda sem aviso. Subir para 64 e anotar no log quando cortar.
- **C4. A horda vem sempre na mesma sequência de lados.** Avaliação 6.11, conferido. Média, P.
  - O sorteio da partida começa sempre da semente 7 (`partida.gd`). Passa a usar a semente do planeta.
- **C5. Peças de inseto que somem em silêncio.** Avaliação 10.4. Média, P.
  - Se uma espécie passar da capacidade da malha dela (`CABE`), o inseto morde sem aparecer. Avisar no log e
    garantir na mistura que nenhuma passa. As crias da matriz são as suspeitas.
  - **Feito (relatório §88):** passando do CABE, a peça cresce no C++ (dobrando) até o teto de uma horda toda de uma
    espécie só; se um dia bater no teto, avisa no log. O `tools/teste_cabe.gd` confere com 900 corredores e 60 matrizes.
- **C6. O save.** Avaliação 10.1 e 1.2. Alta, M.
  - Salvar também ao sair na calma (hoje sai sem perguntar e perde o que fez desde o começo dela).
  - Guardar a cópia anterior e tentar ela se a leitura falhar.
  - Na pausa, mostrar "último salvamento há X min".
  - **Feito (relatório §89):** na calma, o jogo grava ao sair pela pausa, ao fechar a janela e de 30 em 30 s (o
    fechar à força do Steam perde no máximo isso); as obras pela metade e a transmissão em curso voltam a metal e
    dados, e a calma volta com o que faltava (no mínimo 30 s). O save de antes fica como cópia, lida se o save não
    abre. A pausa mostra "Salvo há X min" e o que sair faz.
- **C7. A tela branca depois do pouso.** Pedido §53.4 e avaliação 7.3. Alta, P a M.
  - Segurar a descida até o terreno avisar que está pronto, no lugar da cortina quase branca.
  - Atrás da cortina, desenhar uma vez cada inseto, efeito e prédio, para os shaders compilarem antes do jogo.
  - Medir no PC quanto tempo a tela fica parada (a A2 ajuda).
  - **Feito (relatório §87):** no PC, a tela parada foi de 6,1 s para 3,5 s (jogo novo) e o Continuar fica em 3,9 s.
    A cortina tem a cor da poeira e mostra o que está montando, com uma barra; o jogo monta em etapas. Os shaders não
    travavam no pouso (medido), então não houve o desenho prévio. O clarão da descida não trava mais (1,3 s → 84 ms
    no alagado).

- **C8. O lança-mísseis fora da roda de armas.** Pedido dele (2026-12-06, relatório §53.4). Alta, P.
  - "eu desbloqueei o lanca misseis no robo mas ele nao aparece na roda de selecionar armas".
  - **Feito (relatório §92):** a roda começa cheia (pistola e rajada, 2 encaixes) e a arma nova ficava guardada na
    Forja. Agora ela entra no lugar da última que não é a pistola, a Forja troca em vez de recusar, e a roda aberta
    escreve as guardadas embaixo. Falta ele jogar.
- **C9. O planeta volta a ser sorteado.** Pedido dele (2026-12-06, relatório §53.4). Média, P.
  - "remover opcao de planeta/bioma pro jogador escolher e voltar pro aleatorio". Sai a escolha do Novo jogo (§40.2),
    e com ela o fundo do texto dos biomas da G10.
  - **Feito (relatório §93):** sem save, Novo jogo salta direto para um planeta sorteado; com save, avisa antes, só
    com "Saltar para um planeta novo" e "Voltar". Falta ele jogar.

### Bloco D: ajustes e pausa

- **D1. Um menu de ajustes,** aberto do início e da pausa. Avaliação 1.1. Alta, M.
  - Áudio: barras separadas para música, efeitos, alertas e ambiente. Hoje a música é fixa em -5 dB.
  - Vídeo: janela ou tela cheia, resolução, escala 3D, vsync, limite de fps, sombras, densidade da flora e teto de
    carcaças.
  - Controle: sensibilidade, inverter o Y, zona morta, força da vibração e mira de segurar ou de apertar.
  - Leitura: tamanho do texto da tela (100%, 125% ou 150%) e força do tremor da câmera.
  - **Feito (relatório §91):** a tela abre na órbita e na pausa, com as quatro abas, no controle, no teclado e no
    mouse. Os quatro barramentos de som, as sombras em quatro níveis, a flora miúda, as carcaças, a mira de segurar
    ou alternar e o texto até 150% (a vista do drone ajustada para caber). Os ajustes ficam em `user://ajustes.cfg`,
    à parte do save; nas baterias vale o padrão. Falta ele jogar.
- **D2. A pausa útil:** o objetivo atual, o último salvamento e o mapa dos botões. Avaliação 1.2. Média, P.
  - **Feito (relatório §94):** a pausa ganhou uma coluna à direita: a fase, o próximo marco com cada régua (o que
    já está feito em verde) e os botões de agora (a pé ou da máquina pilotada), no aparelho em uso. O último
    salvamento já estava (§89). Falta ele jogar.

### Bloco E: números (o balanço barato)

São quase todos números em `num.gd` e `arsenal.gd`. Cada um muda a sensação do jogo e pede confirmação jogando.

- **E1. O andador com calor e som contínuo.** Pedido §53.4 e avaliação 6.6 e 8.5. Alta, P.
  - A barra de calor que ele pediu, com um limite maior que o da rajada do robô.
  - O game designer viu outro motivo: com 28 de dano por segundo, alcance de 70 m e nenhum limite, o andador apaga
    o robô, que o pilar 1 diz ser o herói. A proposta: uns 8 s de fogo e 3 s para esfriar, e uma torre que gira
    devagar.
  - O som em três partes: o começo (os canos girando), o miolo em laço e a cauda ao soltar.
  - **Feito (relatório §95):** a metralhadora do andador e a do cerco fervem em 8 s de fogo e voltam em uns 2,4 s,
    com a barra na tela da máquina; a torre do andador gira a 1,8 rad/s (era 2,4). O som é contínuo nas três
    máquinas: o começo, o laço na cadência de cada uma e a cauda, e um chiado ao ferver (`tools/sons_bloco_e.py`).
    Falta ele ouvir e jogar.
- **E2. Explosões maiores, na mesma proporção.** Pedido §53.4 e avaliação 4.2. Média, P a M.
  - Todos os raios ×1,5 para começar. O game designer acrescenta que, nas fotos, o estouro aparece pouco por
    contraste e duração: um clarão de 2 quadros, uma fumaça escura que fica 2 a 3 s, o anel de poeira e o tremor
    pela distância.
  - **Feito (relatório §96.1):** os raios de todas as armas de estouro ×1,5 (as do robô, das máquinas, das torres e
    da tropa), com o clarão de dois quadros, a fumaça escura mais longa, o anel de poeira e o tremor da câmera pela
    distância. O dano não mudou. Falta ele ver jogando.
- **E3. O conserto do muro custa mais que refazer.** Avaliação 6.4, conferido. Alta, P.
  - O muro custa 4 e tem 400 de vida. Consertar tudo sai por 8, e desmontar e refazer sai por 2. O conserto passa
    a ser uma parte do custo do prédio (a vida cheia, 50% do custo).
  - **Feito (relatório §96.2):** um teto de metade do custo. Só o muro muda (o conserto do zero sai por 2, era 8);
    nos outros o conserto já ficava abaixo disso. A conta da base arredonda uma vez só.
- **E4. A torre rende menos que o atirador.** Avaliação 6.5. Média, P.
  - Por metal, o atirador da tropa (35, anda e não gasta energia) rende 50% mais que a torre (75). Dar à torre o
    que só ela tem: mais alcance e mais dano, ou um bônus com muro na frente.
  - **Feito (relatório §96.3):** 26 m de alcance (eram 22) e 2 de dano por tiro (era 1,6).
- **E5. As armas do robô contra o corredor.** Avaliação 6.2 e 6.3. Média, P.
  - A pistola faz 1 de dano e o corredor tem 8: 8 apertos por corredor. A granada (7) e o míssil (7,5) deixam o
    corredor com 1 de vida.
  - Os insetos ficaram fortes de propósito na §28 ("poucos e fortes"). Por isso é para conferir jogando. Se pesar,
    a granada e o míssil vão a 8 ou 9, e a pistola a 2 ou 3.
  - **Feito em parte (relatório §96.4):** a granada e o míssil a 8 (o corredor morre). A pistola ficou em 1, para
    ele dizer jogando.
- **E6. O drone no tempo normal na calma.** Avaliação 6.9, conferido. Média, P.
  - Hoje o tempo corre a 25% sempre que o drone abre, e na calma as obras e o relógio andam 4 vezes mais devagar
    enquanto se constrói. Na horda, os 25% ficam (é uma boa ideia).
  - **Feito (relatório §96.5):** na calma o tempo corre normal com o drone; na sirene e na horda, 25%.
- **E7. A conta do marco 1.** Avaliação 6.8. Média, P.
  - Escrever no relatório quantas hordas e quantos lugares levam ao marco 1, e mirar em 4 ou 5 ciclos (30 a 40
    min).
  - **Feito (relatório §96.6):** 550 dados até o marco 1; em 4 ou 5 ciclos pede uns 16 lugares (3 a 4 por calma).
    Os números ficaram; se ele achar lento, o marco 1 pode pedir 150 dados em vez de 200.

### Bloco F: os primeiros minutos

- **F1. A lista de pouso.** Avaliação 7.1. Alta, M.
  - Hoje o ensino é um aviso de 7 s. A proposta são ordens da nave, na ficção, uma de cada vez no canto da tela,
    com o botão certo:
    1. Abrir o drone.
    2. Pôr um extrator numa jazida.
    3. Ligar um painel e um poste.
    4. Erguer uma torre e muros do lado da seta.
    5. Construir a antena e mandar o primeiro relatório.
    6. Escanear e estudar um lugar.
  - Cada passo se marca sozinho, dá para dispensar, e some no primeiro marco. Depois fica o objetivo atual: as três
    réguas do marco.
  - **Feito (relatório §97):** as seis ordens no alto à direita, com os botões; cada uma se marca sozinha (fora de
    ordem também) com um ✓ e um toque; depois da lista (ou do marco 1), o próximo marco com as réguas. A pausa
    esconde e mostra; o save leva. Falta ele jogar o começo.
- **F2. Dicas na primeira vez,** uma frase por save. Avaliação 7.2. Média, P.
  - No primeiro prédio sem energia, na primeira morte ("um corpo novo custa 50 de metal"), na primeira carcaça e no
    primeiro couraçado ("atire nas costas").
  - **Feito (relatório §98.1):** as três primeiras na lista de avisos, uma vez por save; a do couraçado ficou na F3.
- **F3. Cada espécie nova se apresenta.** Avaliação 7.4. Média, P.
  - O nome dela na tela quando chega pela primeira vez, e a primeira horda pelo lado da porta do módulo.
  - **Feito (relatório §98.2):** as dez espécies com o nome e a resposta no meio da tela, na chegada da horda; a
    primeira horda sai do ninho mais perto da porta (o sul).
- **F4. Os botões do aparelho em uso.** Avaliação 7.5. Média, M.
  - Hoje aparece "Create/M". Mostrar só o botão do controle ou só a tecla, pelo último usado.
  - **Feito (relatório §99):** `Botoes.texto` nas linhas sem imagem (a roda, a Forja, as cartas do drone), os
    rodapés da órbita e dos ajustes pelo aparelho, e o menu e a pausa vendo o aparelho.

### Bloco G: a tela e os menus

- **G1. O texto da tela maior e mais forte.** Avaliação 2.1. Alta, P.
  - Hoje há textos de 11 a 13 px com transparência. Mínimo de 16 px e opacidade de 80%, com o tamanho da D1.
  - **Feito (relatório §100):** o piso de 16 px e 80% na tela do jogo, no terminal, na visão do drone (menos a
    fileira das cartas, que a G6 refaz), na roda e nos menus.
- **G2. Ícones nos recursos,** com o saldo por minuto, e a energia como barra de produção contra consumo.
  Avaliação 2.2. Média, M.
  - **Feito (relatório §101):** os ícones cheios (o metal e a energia iguais aos das cartas), o que entrou no último
    minuto do lado de cada saldo e a energia em barra com "usa X de Y".
- **G3. Um trilho de alertas.** Avaliação 2.3. Alta, M.
  - Fixo, com ícone, seta de direção e som próprio por tipo: túnel, muro caindo, coletor atacado, sem energia,
    módulo atacado, vespa. O alerta fica enquanto a causa durar. Com o módulo apanhando, a borda da tela pisca do
    lado do dano.
  - **Feito (relatório §102):** os seis tipos na direita, embaixo das ordens, com ícone, detalhe, seta e som
    próprio (`tools/sons_bloco_g.py`); a borda pulsa do lado do módulo.
- **G4. Rótulos com cara de depuração.** Avaliação 2.4. Baixa, P.
  - "motor 0%" vira um arco pequeno, e as granadas viram marquinhas.
  - **Feito (relatório §103):** o arco da mira apagado quando frio e só "SUPERAQUECIDO" em texto; granadas, mísseis
    e morteiros em marquinhas com o ícone (`HudTeste.marcas`).
- **G5. A tela das máquinas pilotadas.** Avaliação 2.5. Média, M.
  - Um quadro por máquina: a vida, a arma de cada gatilho com a recarga, os foguetes e morteiros em marcas, o
    "ancorado" do cerco em destaque e a barra de calor da E1.
  - **Feito (relatório §104):** um quadro embaixo à esquerda com o nome, a vida e uma linha por gatilho (calor,
    espera, marquinhas e recarga); a faixa do cerco ancorado; os botões de andar embaixo.
- **G6. O menu do drone em grupos.** Avaliação 1.4. Alta, M.
  - Hoje são 20 cartas numa fila e teclas espalhadas (`1 2 3 Y U 4 5 6 ] 7 8 9 0 - = [ T G F X`).
  - Cinco grupos: defesa, energia, economia, produção e ordens. L1/R1 trocam o grupo, o direcional troca a carta. No
    teclado, Q/E trocam o grupo e 1 a 5 escolhem dentro dele.
  - **Ele achou o menu ruim** (2026-12-06, relatório §53.4): "o menu de construcoes e selecao do modo construção nao
    esta bom, apenas itens em baixo nao está intuitivo". Reagrupar não basta: a tela de construção muda de forma, e
    as miniaturas dos prédios ficam.
  - Antes de mexer, um rascunho da tela com 3 caminhos, para ele escolher.
  - **A folha (relatório §132):** `tools/capturas/rascunho2d_menu.png`, com as abas embaixo (M1), a roda (M2) e o
    painel de comando com as ordens à parte (M3), nas miniaturas de verdade. Espera a escolha dele.
  - **Espera o rascunho dele dos menus e do HUD** (2026-12-06, relatório §134): "me envia depois fotos de todos os
    menus e hud, vou criar rascunho pra refaze-los tambem". As fotos: `bash tools/fotos_telas.sh`, em
    `tools/capturas/telas/` e a folha `tools/capturas/telas_folha.png`.
- **G7. O terminal da antena no molde da tela da Fábrica.** Avaliação 1.3. Alta, M.
  - Hoje é uma lista de texto corrida. Em cima, as três réguas do marco e o relógio da transmissão. Embaixo, os
    projetos em cartas com miniatura, custo e o que abrem, em 4 colunas por tema.
  - **Feito (relatório §105):** `TelaAntena` com as réguas do marco em gomos, o relógio da transmissão e os projetos
    em cartas (miniatura ou ícone, nome, custo, "✓ aberto") em quatro colunas.
- **G8. Um mapa do planeta,** aberto de dentro do drone. Avaliação 1.7. Alta, M.
  - Só o que o robô já viu: as jazidas com o teor, os ninhos, os lugares, o posto e o lado das últimas hordas. Dá
    para marcar um ponto, que aparece na bússola.
  - **Feito (relatório §108):** `MapaPlaneta` (grade de 32 m, 150 m em volta do robô, 3 hordas, a marca, no save) e
    `TelaMapa` por cima do drone (K ou R3); o pino da marca na bússola, que sai na chegada.
- **G9. Os feixes azuis dos lugares.** Avaliação 4.4. Média, P.
  - A §35 já pedia que o brilho só aparecesse de perto. Nas fotos, vários feixes ainda enchem o céu. O feixe fica
    só para lugar não estudado, a até 300 m ou por 20 s depois do escâner, mais fino e apagando com a distância.
  - **Feito (relatório §106):** inteiro até 120 m, enfraquecendo até 300 m e apagado em 330 m; o escâner acende
    os lugares que a onda pegou por 20 s; 0,9 m de largura (era 1,4).
- **G10. Miúdos de tela.** Avaliação 1.5, 1.6 e 2.6. Baixa, P.
  - Uma faixa escura atrás do título do drone, que hoje cruza as barras de vida.
  - ~~Um fundo escuro no texto dos biomas, na escolha do planeta.~~ Saiu com a C9 (§93): não há mais a escolha.
  - Os insetos e as carcaças a menos de 1,5 m da câmera ficam transparentes. Numa foto, uma asa tapa a tela.
  - **Feito (relatório §107):** a faixa escura da largura do texto atrás do título e das dicas do drone; as peças dos
    insetos a menos de 1,5 m da câmera encolhem até sumir (no vértice, sem `discard`) e as asas apagam.

### Bloco H: o combate que se sente

- **H1. A cor dos insetos na partida.** Avaliação 3.1. Alta, P.
  - Nas folhas do Blender eles têm placas ocre e detalhe. No jogo, a horda é uma massa preta. Palpite: o shader
    converte a cor para linear uma segunda vez. Testar uma peça com e sem a conversão, lado a lado.
  - Depois, um piso de cor e uma luz de contorno na cor da espécie, que cresce com a distância.
  - **Feito (relatório §109):** o palpite estava certo (a cor já chega linear); o shader usa a cor como chega, com
    um piso de cor e o contorno que cresce de 18 a 70 m.
- **H2. A resposta de acerto.** Avaliação 3.3. Alta, M.
  - Faísca na cor do sangue da espécie e um tranco curto no corpo, pelo dano. Na frente do couraçado, faísca de
    metal e ricochete, para ensinar a atirar nas costas.
  - **Feito (relatório §110):** o tranco pelo dano (C++), a faísca na cor do sangue e, na couraça, faíscas de metal,
    o risco da bala saltando e o som do ricochete.
- **H3. As mortes animadas.** Pedido §53.4 e avaliação 3.4. Média, M.
  - Insetos: tombam (o que voa cai rodando), se debatem, encolhem as patas, e só então viram carcaça. A ideia do game
    designer: três mortes pelo peso da arma (tombo, arremesso pela explosão e queima), no C++, com as patas que já
    se mexem.
  - O robô e a tropa: o tranco do golpe, os joelhos cedendo, as faíscas e a luz dos olhos apagando.
  - **Feito para os insetos (relatório §112):** a carcaça cai de onde o bicho estava, com tombo, arremesso pela
    explosão ou queima (carvão com brasas), e se debate ao pousar. O robô e a tropa esperam a H9.
  - **Feito para a tropa (relatório §135):** caído, o robô de quatro patas abre as patas, deita a barriga no chão,
    tomba um pouco, a carga despenca, a chapa escurece e as lentes apagam. O robô do jogador esperava o rascunho
    dele, que virou o RECON-01 (relatório §136); a morte animada dele pode seguir.
- **H4. A tropa com as armas do robô.** Pedido §53.4. Média, M.
  - Ao mirar ou atirar, a mão entra no antebraço e a arma sai. O reparador faz igual com a ferramenta.
  - **Espera a H9** (relatório §112): a tropa vai mudar de modelo; animar a de hoje seria trabalho jogado fora.
  - **Feito com a tropa nova (relatório §135):** na tropa de quatro patas a arma é a carga de cima, que sobe e desce
    até a mira e volta ao descanso; o tiro sai da boca dela.
- **H5. As posições da tropa pelo drone.** Pedido §53.4. Média, M.
  - Na visão do drone, escolher um ou vários soldados e marcar no chão onde cada um fica de guarda.
  - **Feito (relatório §114):** na carta Tropa, o clique num robô escolhe; com escolhidos, o clique no chão marca o
    posto de guarda (escudo amarelo); X solta a guarda; uma ordem da tropa toda solta todos; o save guarda.
- **H6. O monte do túnel.** Avaliação 3.5. Média, M.
  - O chão rachando em raios, a terra pulsando cada vez mais rápido, jatos de poeira e a vibração do controle
    crescendo. O anel vermelho fica só na visão do drone.
  - **Feito (relatório §113):** rachaduras em raios que crescem, o monte batendo cada vez mais rápido, jatos de
    poeira, `Vibra.baque` com o robô a menos de 35 m, e o anel só no drone.
- **H7. A poeira em cachos de bolas** vira cartões de fumaça suave. Avaliação 4.3. Baixa, P.
  - **Feito (relatório §111):** `Base.cartao_fumaca` (a `smoke_07` girada, com a luz da cena) no vapor da base e na
    poeira do túnel.
- **H8. O robô sentado dentro da máquina,** que segue escondido. Pendência §50.5 e §66.11. Baixa, M.
  - **Espera a H9** (relatório §112): o robô entra na mesma folha da H9.
  - **Pode sair** (2026-12-06, relatório §53.4): a ideia dele da mente transferida (o robô hiberna onde está e
    controla a máquina de longe; se a máquina cai, ele acorda onde estava) tira o robô de dentro das máquinas, e com
    ele a H8.

### Bloco I: o som

- **I1. O som de cada planeta.** Pedido §53.4 e avaliação 8.2. Alta, M.
  - Um som contínuo por bioma (vento seco, chuva e água, gelo estalando, floresta viva), mais forte longe da base,
    e de 4 a 6 sons soltos em lugares ao acaso. Antes da horda, o ambiente se cala: o silêncio vira aviso.
  - **Feito (relatório §115):** `Ambiente` com um laço por bioma (-24 dB na base a -12 dB a 160 m), cinco lugares
    de sons soltos pela semente, calado no aviso e na horda; os sons em `tools/sons_bloco_i.py`.
- **I2. Um som de aviso por espécie perigosa.** Avaliação 8.3. Alta, M.
  - O gorgolejo antes do cuspe, o assobio descendo no mergulho da vespa, o ronco grave do escavador e o passo pesado
    da matriz. Hoje há 2 gritos e 4 mortes para 10 espécies.
  - **Feito (relatório §116):** o cuspidor arma 0,6 s com um gorgolejo antes do cuspe, a vespa assobia ao mergulhar
    (os dois avisos saem do C++, versão 2026120607), o monte do escavador ronca até abrir e a matriz dá um baque a cada
    passo.
- **I3. Os sons da interface e dos marcos.** Avaliação 8.4. Média, P a M.
  - O clique, a carta negada, a vinheta do marco e do estágio, e o alarme de prédio caído (no máximo um a cada 3 s).
  - **Feito (relatório §117):** `Som.ui` (toca também na pausa), o clique e a carta negada no terminal, na pausa e no
    drone, as vinhetas do relatório e do estágio no barramento da música, e o alarme de prédio caído nos alertas.
- **I4. A música em camadas.** Avaliação 8.1. Média, M.
  - A base da calma, a percussão que entra nos 45 s do aviso, uma camada pelo número de insetos perto e um acorde
    de alívio no rescaldo. Hoje são duas músicas.
  - **Feito (relatório §118):** a calma e a percussão do aviso juntas, e a horda e a camada dela juntas (dois
    `AudioStreamSynchronized` a 120 bpm); a percussão cresce nos 45 s do aviso, a camada sobe com os insetos a até
    60 m, e o acorde de alívio em ré maior toca quando a horda acaba.

### Bloco J: o mundo

- **J1. O mapa maior e sem quadrado.** Pedido §53.4. Média, M a G.
  - Mais chão para andar e uma serra irregular, com vales fundos e braços, sorteada por planeta.
  - Depende da C7 e da A2: o terreno de 2 km já leva uns 5 s para montar (numa thread, na descida). Debaixo da
    cortina, a importação no Terrain3D leva 1,4 s no PC (§87); um mapa maior cresce as duas.
  - **Feito (relatório §124):** a serra irregular, sorteada por planeta: de 3 a 5 vales (fundos nos cantos do
    quadrado, até 1.146 m) e de 2 a 4 braços (até 620 m do módulo), com um lugar no fim de cada vale fundo, e o mapa
    com a serra de verdade. O relevo das baterias segue redondo. O chão cresceu só 4%: um Terrain3D maior fica
    para a decisão dele (o tempo do pouso cresce com a área).
- **J2. A entrada do Continuar.** Pedido §53.4. Média, M.
  - Uma entrada própria para quem volta, que não pareça um pouso: a câmera sai da órbita e desce direto sobre a
    base montada, com um aviso de contato retomado, e termina atrás do robô.
  - **Feito (relatório §119):** a descida de quem volta não solta o módulo nem pega fogo (o olhar mergulha, com
    linhas de sinal, e para a 110 m sobre a base atrás de uma cortina escura); no jogo, a `EntradaVolta` desce dali
    por cima do módulo até o ombro do robô, com "contato retomado".
- **J3. O deserto perto da base.** Avaliação 5.1. Alta se for o bioma mostrado a outras pessoas; senão média. M.
  - O chão é laranja uniforme com a mesma textura repetida. Manchas de cor grandes, faixas de vento, afloramentos
    de rocha e arcos de osso como marcos, e areia soprada rente ao chão.
  - **Feito (relatório §122):** manchas de areia de uns 120 m, faixas de vento claras, afloramentos de rocha, as
    costelas gigantes como marcos (umas dez no mapa, o robô passa por baixo) e fiapos de areia soprada rente ao chão.
- **J4. O alagado escuro.** Avaliação 5.2. Média, M.
  - Mais luz ambiente, a névoa mais clara ao longe para as silhuetas se destacarem, e chuva em rajadas.
  - **Feito (relatório §120):** luz ambiente 1,8, o chão 20% mais claro, a névoa mais clara e mais rala, e a chuva
    em rajadas (de 30% a 100%, mais torta na rajada).
- **J5. O gelo.** Avaliação 5.3. Média, M.
  - Pedras grandes flutuando (assentar pela altura mais baixa sob a pedra e afundar um pouco), textura esticada nas
    encostas e cristas duras. Pode ter a ver com a C1.
  - **Feito (relatório §121):** as pedras assentam pela altura mais baixa embaixo delas (em todos os planetas), a
    textura vai de lado nas encostas fortes (a projeção do Terrain3D) e as cristas do gelo ficaram redondas no alto.
- **J6. O chão da floresta.** Avaliação 5.4. Baixa, P.
  - O céu é a melhor imagem do jogo e fica como está. O chão ganha uma segunda camada e raízes baixas.
  - **Feito (relatório §123):** placas de musgo, folhas caídas e musgo miúdo por cima do roxo (perto da base
    também), e raízes baixas sem colisão.

### Bloco K: grandes, para decidir antes

Cada um é uma escolha de desenho, e não só trabalho. Estão na seção 4.

- **K1. As silhuetas novas das espécies.** Avaliação 3.2. G, com folha 2D antes.
  - O corredor, o ferrão, o cuspidor e a matriz têm o mesmo perfil de pernas altas. Um traço exagerado por
    espécie, para ler a 40 m de cima e de trás.
  - **A folha (relatório §131):** `tools/capturas/rascunho2d_especies.png`, com o traço de hoje maior (S1), uma
    altura por espécie (S2) e uma forma vista de cima (S3), cada bicho de lado e, em sombra, de cima e de trás.
    Espera a escolha dele.
- **K2. Uma regra por planeta.** Avaliação 5.6. M.
  - Hoje o bioma só muda o ninho. Propostas:
    - deserto: tempestade de areia que corta o alcance;
    - floresta: mais biomassa, mas as carcaças atraem caçadores;
    - alagado: painel rende menos e geotérmico rende mais;
    - gelo: o corpo sara mais devagar longe de prédio ligado.
  - **Feito (relatório §125):** o deserto com tempestades de duas em duas hordas (torres a 70%, névoa fechada), a
    floresta com carcaças que rendem 50% mais mas contam como barulho no chão, o alagado com painel a 60% e geotérmico
    a 140%, e o gelo com o robô sarando a um terço longe de prédio ligado. A regra aparece no pouso, na órbita e na
    pausa.
- **K3. A pesquisa em faixas,** com projetos de 1, 2 e 3 créditos e pares de escolha exclusiva por partida.
  Avaliação 6.7. M.
  - **Feito (relatório §126):** os projetos custam 1, 2 ou 3 créditos, e três pares (lança-chamas ou arco, motor ou
    dissipador, cópia ou comando) trancam o outro na partida. Abrir tudo custa 25 créditos (eram 17): o número fica
    para ele ajustar jogando.
- **K4. Os insetos mudam com o estágio,** com placas e espinhos a mais e outra cor. Avaliação 3.6. M.
  - **Feito em parte (relatório §127):** a cor muda com o estágio (ocre, ferrugem, bronze-oliva e carvão azulado, e
    a brasa do laranja ao vermelho). As placas e os espinhos a mais são forma nova: ficam com a folha da K1.
  - **As placas e os espinhos na folha da K1 (relatório §131):** placas no dorso no estágio 2, espinhos no 3, placas
    grossas e a crista no 4. Entram no 3D com o caminho que ele escolher.
- **K5. A morte mais cara no fim do jogo.** Avaliação 6.10. M.
  - O corpo caído fica no campo com as armas forjadas e precisa ser buscado, ou o custo cresce com o chassi.
  - **Feito (relatório §128):** o custo cresce com o chassi (de 50 a 200 de metal, com o desconto da cópia, e de 2
    a 6 s a mais). O corpo caído com as armas no campo fica anotado como a outra saída.

## 3. A ordem sugerida

1. **O 5.5 e o 5.6,** para fechar a Etapa 5 (a decisão dele: "acaba tudo da etapa 5 antes"). O estágio 4 traz
   mais insetos e as outras armaduras. O balanço e a tela ficam melhores feitos com todas as espécies e máquinas
   dentro. **O 5.5 está feito (relatório §78). No 5.6 ele escolheu o caça C1 e o buggy S1: o 3D está feito (§79), e os dois
   estão na partida (§80). Depois (§82) o buggy saiu, o leve ficou livre desde o começo e o caça foi refeito pelo
   rascunho dele. Falta ele jogar.**
2. **O bloco A** (base firme) e, no PC, a C3, a C4 e a A1 juntas: são horas, e protegem tudo o que vem depois.
   **Feito (relatório §83): a A1 (versão com aviso na tela, `.so` refeita no PC), a C3 (64 presas, log no corte),
   a C4 (a semente do planeta) e a A2 no Mac (`--prova-carga`: as carcaças custam 24 ms e a sombra 20 ms de um
   quadro de 37 ms; os scripts quase nada) e no PC (vista do robô a 59 fps, com a GPU em 12,8 ms; drone a 44 fps; a
   sombra custa 8,2 ms e as carcaças 8,1 ms de GPU). Falta a A3 (ele jogar o estágio 3). A B1 está feita (§84);
   o próximo do bloco B é a B7 (as chamadas de desenho do drone).**
3. **O bloco B,** com o número da A2 na mão, e então a B6 (mais insetos). **Feitos a B1, a B2, a B6 e a B7. A B3, a
   B4 e a B5 ficaram de fora pela medida (relatório §88): os scripts custam quase nada e o PC já faz 60 fps na vista do
   robô; voltam se uma medida pedir.**
4. **Os blocos C, D e E:** bugs, ajustes, save e os números. **O bloco C está feito (relatório §83 e §87 a §90),
   o C8 e o C9 vieram depois, a pedido (§92 e §93), e o bloco D também (§91, o menu de ajustes; §94, a pausa útil).
   O bloco E está feito (§95 e §96); falta ele jogar e ouvir.**
5. **Os blocos F, G e H:** os primeiros minutos, a tela e o combate. **O bloco F está feito (§97 a §99).**
6. **Os blocos I e J:** o som e o mundo.
7. **O bloco K** (ele concordou com os cinco; a K6 veio depois) e a H9 (a tropa e o robô com o tom do jogo, e o voo
   do robô).
8. **A Etapa 6:** a história.

Os 15 primeiros do game designer, para comparar: A1, A2, B1, C3+C4+C5+C2, C6, D1, H1+G10, C1, o bloco E, F1+F2, C7,
G1+G2+G3, G6+G7, H2+I2+I1 e G8+G9.

### O jeito de seguir (2026-12-06, depois do D1)

"pode seguir o plano que o fable game designer fez sem me perguntar confirmacao, a cada etapa concluida voce faz
commit e push, ao final de tudo pode enviar uma build nova pro pc. coisas que dependerem de decisao minha deixe pro
final, prioridade nas tarefas que voce pode fazer sem mim."

- Cada etapa pronta vai com commit e push. A build nova vai ao PC no fim.
- Primeiro o que não depende dele. Ficam para o fim as folhas 2D com 3 caminhos (G6, H9, K1, K6), que pedem a
  escolha dele, e o que só ele pode conferir jogando.

## 4. As decisões dele (respondidas em 2026-12-06)

- **A ordem:** "acaba tudo da etapa 5 antes". O 5.5 e o 5.6 vêm primeiro, antes do bloco A. O passo 3 da ordem
  sugerida sobe para o começo.
- **O tom da tropa e do robô:** "ele tem razao, os robos fofos destoa. vamos endurecer ou mudar o design dos robos pra
  acompanhar a ideia do jogo". Vira o item **H9** (abaixo). Como é forma nova, vale a regra: folha 2D com 3 caminhos
  (endurecer o que existe, e dois desenhos novos) antes do 3D, e ele escolhe.
- **O pilar "milhares de insetos":** "podemos aumentar sim a quantidade de insetos, só precisamos medir o desempenho
  pra nao deixar o jogo impossivel de rodar". A horda cresce, mas só depois da prova de carga (A2) e das carcaças
  baratas (B1). Vira o item **B6** (abaixo). Até lá, os tetos novos (o do estágio 4 incluído) ficam modestos.
- **Os grandes do bloco K:** "concordo com as sugestões". Os cinco entram no plano como propostos (K1 a K5), depois
  do bloco J.

### Os itens que as respostas criaram

- **H9. A tropa e o robô com o tom do jogo.** Decisão dele. Alta, M a G.
  - Uma folha 2D com 3 caminhos: endurecer o que existe (desgaste na chapa, cabeça menor, visor estreito, o
    reparador sem rosa); um robô de serviço industrial; um robô militar de colônia. Ele escolhe, e só então o 3D.
  - O robô do jogador entra na mesma folha, para os dois ficarem da mesma família.
  - **Modelos mais simples na tropa** (pedido dele em 2026-12-06, na B7): "simplificar os modelos da tropa. talvez a
    gente mude e use robôs diferentes bem mais simples".
    - Hoje cada soldado tem de 72 a 116 peças soltas (53 a 60 depois da junção da B7, relatório §85), e os 16 da
      tropa eram o maior gasto de chamadas de desenho da vista do drone (umas 2.800 de 8.000).
    - Na folha 2D, um dos caminhos pode ser um robô bem mais simples, feito para poucas peças: poucas juntas e uma
      ou duas cores por junta.
    - **Decidido** (2026-12-06): "fica decidido mudar os modelos da tropa na revisão geral dos modelos maduros". A
      tropa troca de modelo aqui, e não na B7. Pode até não ser humanoide ("robôs diferentes"); aí ela ganha uma
      animação própria e deixa de ser da família do robô do jogador. A H4 (as armas da tropa) vem junto.
    - O custo de hoje, para comparar (relatório §85): no PC, na vista do drone, a tropa custa 3,2 ms do quadro e
      2.670 chamadas de desenho, mais que os muros (0,6 ms) e os insetos vivos (2,0 ms).
  - **O voo do robô** (pedido dele em 2026-12-06, relatório §53.4): "com as maquinas mecha e voador, o robo voar
    perde sentido e deixaria as maquinas quase desnecessárias pra locomoção".
    - Hoje o robô voa a 18 m/s, mais que o leve (8 a 13 m/s), o andador e o cerco.
    - No desenho mais maduro, o robô perde o voo ou fica com um voo curto (o pulo, um planar), e o caça vira o jeito
      de voar.
    - Conferir antes o que depende do voo: o zumbidor, os lugares nas serras e os muros.
    - **Decidido e feito** (2026-12-06, relatório §138): "pode remover o voo, jatos apenas pra pulo duplo". O voo
      saiu; os jatos ficaram no pulo duplo (11,5 m/s, uns 4,6 m com o pulo das pernas, passa o muro) e na esquiva.
      O robô atira no ar. As linhas do Motor e do Dissipador trocaram as peças de voo (as asas viraram os jatos de
      salto).
  - **A folha (relatório §130):** `tools/capturas/rascunho2d_tropa.png`, com os cinco da tropa e o robô em três
    caminhos: endurecer o que existe (T1), andarilhos industriais de duas patas (T2, umas 8 peças) e a infantaria da
    colônia (T3, umas 12 peças). Espera a escolha dele.
  - **Espera o rascunho dele** (2026-12-06, relatório §53.4): "quando for reimaginar os robos aliados, tenho um
    rascunho de sugestões pra te enviar". Antes de seguir da folha, pedir o rascunho.
  - **O rascunho dele chegou** (2026-12-06, `docs/rascunhos/h9_robos_utilitarios_dele.jpg`, relatório §134):
    "Robôs utilitários (não humanoides)", os cinco da tropa de quatro patas, brancos com chapas laranja e juntas
    cinza-escuras:
    - **atirador** (longo alcance): perfil baixo e estabilizado, canhão pesado preso ao chassi (corpo único), mira e
      óptica blindadas em cima, garras de ancoragem nos pés para o recuo;
    - **antiaéreo:** base que gira 360° sobre quatro patas robustas, canhões rápidos duplos com elevação alta, radar
      de rastreamento num mastro;
    - **lança-chamas:** tanques de combustível blindados nas costas, bocal térmico na frente, placas contra o calor;
    - **pesado:** blindagem grossa e escudos, morteiros de alto impacto em cima, pernas hidráulicas reforçadas;
    - **reparador** (suporte): guindaste com gancho, braço de solda com maçarico, garra para peças, sensores de
      análise de dano, kit de reparo atrás.
    - Os caminhos T1 a T3 da §130 (humanoides e andarilhos de duas patas) saem; a folha nova traduz o rascunho dele
      para o jogo em três caminhos (relatório §134).
  - **A folha nova (relatório §134):** `tools/capturas/rascunho2d_tropa_patas.png`: U1 como no rascunho (cada um
    com o seu corpo, 10 a 12 juntas), U2 um chassi e cinco cargas (um esqueleto só), U3 compactos em bando (6 ou 7
    juntas, a mais barata). Espera a escolha dele.
  - **Feito para a tropa (relatório §135):** ele escolheu o U2 ("depois segue a tropa u2"). `tools/tropa.py` (Blender)
    faz os cinco no mesmo chassi de quatro patas, cada um com a sua carga, e o `TropaPatas` os põe no jogo: o trote
    em diagonal com os pés no chão, a carga que mira (o tiro sai da boca de cada uma) e a queda com as patas abertas e
    as lentes apagadas. De 14 a 15 malhas por soldado (eram de 53 a 60).
  - **O robô espera o rascunho dele** (2026-12-06, relatório §135): "me da fotos do nosso robo hoje, vou fazer um
    rascunho de uma versao mais adulta". As fotos foram (`--foto-robo`, `tools/capturas/robo_folha.png`).
  - **Feito para o robô (relatório §136):** o rascunho dele chegou ("UNIDADE EXPLORADORA BÍPEDE (RECON-01) •
    REDESIGN ADULTO", `docs/rascunhos/robo_recon01_*.jpg`) e virou o robô do jogo: `tools/robo_recon.py` (Blender),
    com as mesmas juntas do robô de antes, a pintura gasta num shader próprio e as armas e as peças das melhorias
    levadas para o corpo novo. Depois, as pernas de lobo, só as armas e o corpo mais leve (§137), o
    robô sem voo (§138) e os dez pontos dele sobre o corpo (§139): o pescoço, as pernas e os pés, o atuador do joelho,
    as armas e os lançadores próprios e o tiro que espera o braço.
- **B6. Mais insetos, com medida.** Decisão dele. Alta, M.
  - Com o número da A2 e as carcaças da B1, subir os tetos e engrossar primeiro os pequenos (rastejador e saltador),
    que são baratos de desenhar. Medir de novo no PC a cada subida, com a meta de 60 fps e 30% de folga.
  - **Feito (relatório §86):** 1.200 vivos ao mesmo tempo (eram 600), 3 rastejadores por vaga (eram 2) e os tetos em
    160, 380, 620 e 800 vagas. No teto do estágio 4 são uns 1.030 bichos (eram 720). No PC, a vista do robô segura os
    60 fps até 1.200 vivos, com a GPU em 8,6 ms. A meta dele: "o objetivo de jogo fluido é no pc bazzite"; o Mac é
    a referência de PC fraco (47 fps com 1.000).
  - A vista do drone ganhou a sombra em duas faixas (de 44 para 46 fps com 1.000), mas segue abaixo dos 60 até a
    tropa nova da H9.

### Os pontos que ele mandou depois do 5.6 (2026-12-06)

Os três estão também na lista dele (relatório §53.4). Dois entraram em itens que já existiam (a H9 e a G6). O
terceiro é novo:

- **K6. Um prédio para as máquinas.** Pedido dele. Média, M a G.
  - "nao gostei dos hangares soltos pras maquinas, quero uma construção nova dedicada a elas."
  - Hoje cada máquina tem a sua vaga solta (relatório §66, §68 e §71). O prédio novo guarda as máquinas, monta as
    compradas, conserta e rearma, e o drone o constrói como os outros.
  - É forma nova: uma folha 2D com 3 caminhos antes do 3D.
  - Fica para depois, como ele disse. O caça ganhou uma vaga como as outras até o prédio chegar (o buggy saiu, §82).
  - **Depois, os veículos e o caça são construídos nele** (2026-12-06: "depois quero a construção desses veiculos e
    caça atraves do novo predio"). O caça entra agora com a carta Máquina do drone e a vaga solta; quando o prédio
    chegar, a compra e a montagem passam para ele.
  - **A folha (relatório §129):** `tools/capturas/rascunho2d_predio_maquinas.png`, com o galpão de arcos (P1), o
    pátio do pórtico (P2) e a rotunda (P3). Espera a escolha dele.

## 5. O que não mexer

O game designer pediu para manter, e eu concordo:

- A tela de órbita e a descida.
- A tela da Fábrica, que vira o molde das outras.
- As miniaturas das cartas do drone. O resto do menu de construção muda (G6, a pedido dele).
- O jeito da horda: chega, espera em arco e investe, em ondas, com os caçadores e o aviso do túnel.
- O barulho que vira pressão, e o geotérmico barulhento.
- O couraçado de frente dura e costas fracas. Falta só ensinar (H2 e F2).
- O tempo a 25% no drone durante a horda.
- O jeito do enxame em C++: vetores, tick de 20 Hz, campo fora da thread principal.
- A flora em blocos de 128 m.
- O branco e laranja das máquinas e da base, os ninhos, os lugares de estudo, o holograma do estudo e o cilindro por
  dentro.
- O céu da floresta.
- As baterias de teste sem janela.
- O rascunho 2D com 3 caminhos antes do 3D.

## 6. Depois deste plano

- **A Etapa 6, o fim:** as sondas antigas e a história, o colosso, o estágio 5, a transmissão final, os dois finais,
  o modo sem fim e o balanceador.
- **A Etapa 7, o acabamento:** a arte final dos insetos, o som, o tom adulto, o desempenho, as builds e os créditos,
  até a versão 1.0.
