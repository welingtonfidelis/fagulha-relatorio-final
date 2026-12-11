# Os lugares de estudo: a fase visual (4ª peça)

A quarta peça da fase visual (`docs/PLANO-SONDA.md` §6). Ela segue o caminho de sempre:

1. o briefing (este documento);
2. a folha 2D com três caminhos (§7);
3. a escolha dele;
4. os ajustes na folha até ele aprovar;
5. o 3D no jogo.

As peças anteriores: a sonda e o drone em `docs/VISUAL-SONDA.md`, os menus e o HUD em `docs/VISUAL-HUD.md`, a base
em `docs/VISUAL-BASE.md`.

## 1. O pedido

- **A ordem dele** (2026-12-08): depois da sonda, dos menus e da base, "os lugares de estudo (os itens de pesquisa)".
  Por último, talvez os insetos mais assustadores.
- **"Vamos ao briefing"** (ele, 2026-12-08).
- **O contexto, nas palavras dele:** "uma sonda enviada a outro planeta pra avaliar possível colônia humana, o planeta
  é hostil por isso ela possui armas, encaixada na sonda está um drone que é o cérebro da operação e o drone sai pra
  escanear e estudar locais enquanto a sonda o protege."
- **O que já mudou no estudo e pede forma:**
  - o drone escaneando sobe, desce, chega perto e se afasta ao acaso (relatório §184);
  - o raio do escâner são dois leques de laser que riscam linhas na superfície do lugar (relatório §185). Um lugar
    com faces e relevo mostra melhor essas linhas.

## 2. O que os lugares são na história e no jogo

**Na história:**

- A sonda avalia o planeta para uma colônia humana. Cada lugar estudado transmite na hora para a Terra.
- Hoje são seis tipos, feitos na §51 para o jogo antigo (`tools/lugares.py`): a sonda antiga caída, a ossada grande,
  o cristal de veio, o ninho abandonado, a pedra marcada e a poça de resina.
- A história de cada um ficou em aberto (relatório §24). Uma das ideias de lá cabe aqui: a sonda é a sétima enviada,
  as seis anteriores pararam de transmitir, e os destroços delas pelo mapa contam como cada uma caiu.

**No jogo:**

- **Quantos:** de 14 a 15 por planeta, sorteados pelo mapa (`Mundo._sortear_ninhos_e_lugares`): seis perto, oito no
  meio e dez longe; os que passam de 455 m da base ficam de fora.
- **O nível** vem da distância da base: o 1 até uns 160 m, depois mais um a cada 100 m, até o 4. O tempo de estudo
  vai de 60 s (nível 1) a 150 s (nível 4). O último estudo, que a Terra pede no fim, é nível 5: 180 s e a maior
  horda.
- **Dia e noite** (relatório §161): do nível 2 para cima, alguns só se leem de noite (brilham e rendem 1,5 vez mais)
  e outros só de dia.
- **O arquivo da Terra** (relatório §163): o primeiro estudo de cada tipo, em qualquer partida, abre um projeto.

  | Tipo | Projeto que abre |
  |---|---|
  | sonda antiga | Casco das sondas antigas: +25% de vida no corpo |
  | ossada | Pontos fracos: +15% de dano das metralhadoras |
  | cristal | Bateria de cristal: +25% de vida no drone |
  | ninho | Cheiro de ninho: os bandos da noite com metade dos insetos |
  | pedra | Tripé firme: as mordidas tiram 15% menos do corpo |
  | resina | Solda de resina: o conserto e a reposição na metade do tempo |

**Onde o jogador o encontra:**

1. **De longe:** o farol, uma faixa azul que sobe do lugar e uma marca que flutua em cima. Inteiro até 120 m, fraco
   até 300 m, apagado depois (relatório §106). A bússola marca o mais perto.
2. **Chegando:** o modelo. A faixa some com a sonda a menos de 18 m.
3. **O convite:** a até 12 m da beira, o aviso "uma pedra marcada a 8 m".
4. **O estudo:** o drone sai e circula a 2,5 m da beira (de 1 m mais perto a 2,5 m mais longe), de 1,2 a 3,2 m do
   chão. A horda vem, e a sonda segura de 60 a 180 s.
5. **O fim:** a experiência, a transmissão e o farol apagado. O lugar fica no mapa, igual.

**A beira do lugar é jogo.** O drone circula em volta do raio do modelo. Um lugar mais largo põe o drone numa volta
maior, e a sonda tem mais chão para cobrir. O raio medido hoje tem teto de 8 m (`ModoSonda._medidas`).

## 3. Como está hoje

As fotos são do bot `godot --path . -- --foto-sonda --lugares --bioma=deserto`, em `tools/capturas/lugares/`. Cada
tipo aparece num chão plano perto da base, com a sonda ao lado para a escala, de três quartos, de perto e de noite.
Depois vêm os seis lado a lado e um lugar de verdade na vista do jogo: de longe, chegando, o convite e o estudo.
Por fim, os faróis vistos do alto, de dia e de noite.

A sonda tem 4,5 m de largura, 5 m de comprimento e 4 m de altura.

| Tipo | O que é | Raio | Alto | Triângulos |
|---|---|---|---|---|
| sonda antiga | a cápsula torta, o escudo de calor comido, a asa solar quebrada, a antena, o sulco no chão | 8 m (teto) | 4,1 m | 14.284 |
| ossada | o crânio com as presas, a coluna meio enterrada, as costelas em arco | 8 m (teto) | 4,7 m | 11.308 |
| cristal | prismas roxos de seis lados num pé de rocha, com luz | 5,3 m | 5,7 m | 2.566 |
| ninho | o monte de barro furado, o topo arrombado, cascas de ovo | 8 m (teto) | 3,5 m | 8.320 |
| pedra | o monólito preto lascado com glifos ciano acesos | 4 m | 6,6 m | 4.546 |
| resina | a poça de âmbar com bolhas, um monte escorrido, insetos presos | 5,9 m | 1,5 m | 6.698 |

## 4. O que funciona e o que não

**Funciona:**

- **o cristal e a pedra** têm silhueta e cor próprias e se leem de perto e de noite (o roxo, os glifos);
- **a ossada** conta uma história sozinha: um bicho grande morreu aqui;
- **o farol azul** acha o lugar quando nada mais acha;
- **são baratos:** de 2,5 mil a 14 mil triângulos.

**Não funciona:**

- **Do tamanho da sonda.** De 1,5 a 6,6 m de alto, o lugar é um objeto no chão, não um lugar. A 90 m, na vista do
  jogo, só a faixa do farol aparece (foto 21).
- **Soltos no chão.** Em volta não há nada: nem chão marcado, nem rastro, nem mudança de cor, nem plantas ou pedras da
  mesma família. Parecem postos ali (fotos 19 e 20).
- **Não dizem por que se estudam.** A sonda avalia uma colônia, e nada nos lugares fala de água, ar, solo, energia,
  abrigo ou perigo. Quatro dos seis são restos: a sonda, a ossada, o ninho e a resina com insetos.
- **Dois somem.** A resina é uma poça de 1,5 m, chata, que some a 30 m (foto 17). O ninho parece uma pedra
  (foto 11).
- **O estudo não muda o lugar.** O progresso só aparece no HUD. O lugar fica igual do começo ao fim, e lido só perde o
  farol: no mapa, um lugar estudado e um por estudar são iguais.
- **A noite apaga quase tudo.** Fora o roxo do cristal, os glifos e os lugares da noite, os lugares viram sombra
  (fotos 03, 06, 12 e 18). Do alto, de noite, só a faixa aparece (foto 27).
- **O nível não se vê.** Um lugar de nível 4, a 400 m, é igual a um de nível 1 perto da base.
- **O mesmo em todo planeta.** O deserto e o gelo recebem o mesmo modelo, só com a poeira da cor do planeta.
- **O farol é um risco fino.** A 90 m é uma linha (foto 21); do alto, de dia, quase some (foto 26).

## 5. O que os lugares novos têm de dizer

1. **Um lugar, não um objeto.** O que o drone circula, o núcleo, fica no tamanho de hoje, até uns 6 m de raio, para a
   volta do drone não crescer. Em volta, uma área de 15 a 25 m com o chão contando a história: marcas, pedaços,
   cor, plantas ou gelo da família do lugar. A área não muda a volta do drone.
2. **Se lê de longe, de dia e de noite.** Uma silhueta alta e própria de cada tipo, e uma luz própria de cada tipo de
   noite, além da faixa azul.
3. **Responde a uma pergunta da colônia,** ou conta a história do planeta. O jogador sabe o que a sonda veio ver ali.
4. **Mostra o estudo no próprio lugar.** Partes que acendem conforme o drone lê, e no fim o lugar muda e fica
   marcado. O mapa mostra o que já foi lido.
5. **O nível se vê.** Os de nível alto são maiores, mais estranhos e mais perigosos de olhar.
6. **Da família do planeta.** Variações por bioma: o mesmo tipo no deserto e no gelo com outra pele.
7. **Superfícies para o escâner.** Faces e relevo onde as linhas do raio (§185) corram bonito.
8. **Espaço para o drone e a horda.** Nada de muro em volta do núcleo: o drone voa a 1,2–3,2 m, e o enxame anda pela
   grade dele.
9. **Barato.** 60 fps no PC; o Mac é a referência de PC fraco. Até uns 15 mil triângulos por lugar, as peças
   repetidas da área num MultiMesh e poucas luzes de verdade (o resto brilha pelo material).
10. **Deixa lugar** para a história em aberto (§24) e para os projetos do arquivo da Terra, um por tipo.

## 6. Os três caminhos (para a folha 2D)

A folha vai mostrar cada caminho com os seus tipos de lugar, com a sonda ao lado para a escala: o lugar de três
quartos, a planta de cima com o núcleo e a área, a silhueta de noite de longe, e o antes e depois do estudo.

**A. Os seis, crescidos.** Os mesmos seis tipos e as mesmas regras; cada um vira um lugar.

- **a sonda antiga:** o sulco longo da queda, os pedaços espalhados pelo caminho, o paraquedas rasgado preso nas
  pedras;
- **a ossada:** o resto do bicho meio enterrado pela área e o chão escuro onde ele caiu;
- **o cristal:** um veio que sai do chão em linha e racha o terreno por 20 m, com pontas menores pelo caminho;
- **o ninho:** montes e bocas de túnel em volta e o chão revirado;
- **a pedra marcada:** um círculo de monólitos menores, tombados, em volta do grande;
- **a resina:** uma árvore de casca que sangra a resina, que escorre em poças até o chão.

Cada um ganha a sua luz de noite e partes que acendem com o estudo.

- **Dá:** o caminho mais curto. Os projetos e o arquivo da Terra não mudam.
- **Custa:** os lugares seguem sem dizer por que a colônia precisa deles.

**B. As perguntas da colônia.** Os tipos passam a ser o que uma colônia precisa saber, cada um com a cara da
pergunta:

- **água:** uma fonte quente com vapor ou um gêiser;
- **ar:** um respiradouro que sopra gás, com a chaminé de pedra;
- **solo:** um campo de fungos ou um tapete vivo;
- **energia:** um veio de cristal ou uma fissura quente;
- **abrigo:** um arco de rocha ou a boca de uma caverna;
- **perigo:** um ninho ativo ou a ossada de um predador.

O drone deixa uma baliza da sonda cravada no lugar lido. Para a Terra, cada estudo preenche a ficha da colônia.

- **Dá:** a história do jogo em todo lugar e um motivo para explorar ("ainda falta achar água").
- **Custa:** os tipos mudam, e com eles os nomes dos projetos da Terra e os textos. É o caminho com mais trabalho fora
  do 3D.

**C. Os marcos.** Menos tipos e maiores: cada lugar é um marco de 15 a 30 m que se vê do mapa inteiro:

- os restos de uma sonda anterior, com a antena tombada;
- uma ossada colossal;
- uma floresta de cristais;
- uma colmeia em torre;
- um círculo de monólitos;
- um lago de âmbar com um bicho preso.

O drone não circula o marco inteiro: circula o ponto de leitura no pé dele, do tamanho de hoje.

- **Dá:** o mapa ganha geografia, e o jogador se guia pelos marcos e não pela bússola. Rende os prints mais bonitos.
- **Custa:** modelos grandes e caros. Para cada marco valer, vêm menos lugares por planeta (uns 8 no lugar de 15). É
  o caminho mais arriscado para os 60 fps.

**Uma pergunta para a escolha:** a sonda antiga liga com a ideia em aberto da §24 (a sétima sonda, as seis
anteriores caídas). Em qualquer caminho, ela pode virar o fio da história do planeta.

## 7. A folha 2D dos três caminhos

A folha é `tools/rascunhos_lugares.py` → `tools/capturas/lugares/folha_lugares.png`, uma folha só com os três
caminhos. Também sai uma folha por caminho (`folha_lugares_a.png`, `_b`, `_c`), mais fácil de ler no celular. Ela usa
o motor das folhas da sonda (`proposta_sonda.py`) e as peças de `rascunhos_base.py`, com a sonda RECON-02 do jogo em
cada desenho para a escala.

**Cada caminho tem:**

- um lugar em destaque:
  - o estudo de três quartos: o drone na volta dele, os dois leques do escâner riscando as linhas, a sonda de guarda;
  - a planta, com a volta do drone em ciano, a borda da área tracejada e uma régua de 10 m;
  - de noite, chegando de longe;
  - antes do estudo (com o farol azul de hoje) e depois;
- os seis tipos de três quartos, embaixo.

**A. Os seis, crescidos.** O destaque é o cristal.

- **Como mostra:** o veio racha o chão em diagonal por uns 40 m, com lajes levantadas e pontas menores pelo caminho,
  e a área ganha a poeira lilás.
- **No estudo:** a rachadura acende em ciano do núcleo para fora e fica acesa.
- **Os outros cinco:**
  - **a sonda antiga:** o sulco da queda com as bermas, os pedaços e o paraquedas murcho nas pedras; lida, a antena
    volta a transmitir;
  - **a ossada:** o crânio e o peito no núcleo, e a coluna que some no chão sobre a mancha escura; lida, as vértebras
    acendem;
  - **o ninho:** montes menores, bocas de túnel e cascas; de noite, as bocas brilham;
  - **a pedra marcada:** o monólito no meio de um círculo de pedras, três tombadas; lidos, os sinais acendem;
  - **a resina:** a árvore seca que sangra resina em poças, com insetos presos.

**B. As perguntas da colônia.** O destaque é a água.

- **Como mostra:** a fonte quente em terraços, o gêiser com o vapor, os regos e as poças. De noite, a água brilha.
- **No estudo:** depois de lida, a baliza com a bandeira da cor da pergunta. A ficha da colônia está no texto: seis
  perguntas, umas lidas e outras faltando.
- **Os outros cinco:**
  - **ar:** a chaminé que sopra gás, com o chão de enxofre;
  - **solo:** o campo de fungos num tapete vivo;
  - **energia:** a fissura quente com as lajes levantadas;
  - **abrigo:** o arco de rocha e a caverna;
  - **perigo:** o ninho ativo, com ovos acesos e insetos saindo.

**C. Os marcos.** O destaque é a nave da sexta sonda.

- **Como mostra:** o casco de oito lados da nave, caído e meio enterrado, com a antena tombada e as pétalas
  arrancadas. A sonda dela, morta no pé, é o ponto de leitura.
- **De noite:** a luz de emergência e as janelas acesas.
- **No estudo:** depois de lida, a faixa da mente acende e a baliza fica no ponto.
- **Os outros cinco:** a ossada colossal, a floresta de cristais, a colmeia em torre, o círculo de monólitos e o
  lago de âmbar. Os marcos vão de 12 a 26 m. Nos seis, um anel ciano no chão marca o ponto de leitura.

Falta a escolha dele.

## 8. A decisão dele e a proposta dos biomas

**A decisão** (ele, 2026-12-09): "eu gostei de todos". Os três caminhos entram juntos, cada um com um papel:

- **B, as perguntas da colônia:** move a história.
- **A (os achados) e C (os marcos):** dão experiência e diversão.

**O ponto dele:** os planetas têm biomas diferentes. Se os lugares forem os mesmos em todos, muda só o ambiente, e
perde-se grande parte do brilho.

### 8.1 As três famílias num planeta (proposta)

| Família | Quantos | O estudo | O que dá |
|---|---|---|---|
| **As perguntas** (B) | 6, uma por pergunta: água, ar, solo, energia, abrigo, perigo | o de hoje, com o nível pela distância | a resposta na ficha da colônia e a baliza; com as seis, a Terra pede o último estudo |
| **Os achados** (A) | de 6 a 8 | mais curto, com horda menor | experiência; o primeiro de cada tipo abre um projeto da Terra |
| **Os marcos** (C) | 2 | o mais longo, com a horda grande e o marco como arena | muita experiência e um pedaço da história do planeta |

- **A conta fecha:** são de 14 a 16 lugares por planeta, como hoje.
- **A ficha substitui os 8 estudos:** o último estudo deixa de vir depois de 8 estudos quaisquer e passa a vir com a
  ficha completa.
- **O que cada família pede de quem joga:** os achados são bolsões rápidos de luta pelo caminho. As perguntas são o
  objetivo ("ainda falta achar água"). Os marcos são as lutas grandes, que se veem de longe e guiam o caminho.

### 8.2 Os biomas: a pergunta é a mesma, a resposta muda

1. **Cada bioma tem a sua pergunta difícil,** que vira a história daquele planeta. A resposta dela fica longe, no
   nível 4, e tem a cara mais própria do bioma.
2. **As seis respostas têm a cara do bioma.** A água, por exemplo:
   - no deserto, um poço fundo numa fenda;
   - no gelo, o lago congelado com a rachadura;
   - na floresta, a nascente no meio das raízes;
   - no alagado, a fonte limpa no meio da água parada.
3. **Os achados:** três existem em todo planeta (a ossada, o cristal de veio, a pedra marcada), e cada bioma tem mais
   dois que só existem nele. **A ossada muda com o bioma** (ele, 2026-12-09): o mesmo bicho não viveria em todos os
   planetas, então cada bioma tem o seu esqueleto. O achado é o mesmo (os ossos de um bicho grande, com o projeto dos
   pontos fracos), e o bicho é outro. Cada tipo de achado abre um projeto da Terra, então o arquivo só se completa jogando os
   quatro biomas.
4. **Os marcos:** todo planeta tem a nave de quem veio antes, no estado do bioma (enterrada na areia, presa no gelo,
   tomada pelo mato, meio afundada). Cada bioma tem também um marco só dele.

| Bioma | A pergunta difícil | Os dois achados só dele | O marco só dele |
|---|---|---|---|
| Deserto | **água:** o poço fundo numa fenda; de dia não se vê, de noite o vapor sobe | o vidro de raio (os tubos de vidro onde o raio caiu); a carapaça trocada de um bicho grande | a ossada colossal meio coberta de areia |
| Gelo | **energia:** a fissura quente que derrete o gelo em volta | o bicho preso no gelo; a cascata congelada | o lago congelado com o bicho gigante embaixo |
| Floresta | **perigo:** o ninho ativo escondido sob as raízes | a árvore que sangra resina; a flor-armadilha com insetos presos | a colmeia em torre tomada pelo mato |
| Alagado | **solo:** a ilha de rocha firme no meio da lama | a poça de âmbar com insetos; o ovo gigante boiando | o círculo de monólitos meio afundado |

São ideias para a folha 2D; os nomes e as formas mudam com ela.

### 8.3 O que acontece com o que já existe

- **Os projetos da Terra de hoje ficam,** mudando de lugar:
  - os da ossada, do cristal e da pedra continuam nos mesmos achados;
  - o da sonda antiga passa para a nave de quem veio antes;
  - o da resina passa para a árvore da floresta;
  - o do ninho passa para a pergunta do perigo.

  Os achados novos de cada bioma pedem projetos novos.
- **A sonda antiga sai dos achados.** O fio das sondas anteriores fica com os destroços da P5 (sondas como a nossa,
  com a caixa-preta) e com a nave de quem veio antes.
- **O ninho abandonado sai.** Ele se confundia com os ninhos vivos e com a pergunta do perigo.
- **O desempenho:** os marcos são só 2 por planeta, com modelo simples de longe (LOD). Os achados e as respostas
  ficam no tamanho de hoje (§5, até uns 15 mil triângulos).

### 8.4 O próximo passo

A folha 2D dos quatro biomas. Para cada um:

- a pergunta difícil;
- a água na cara do bioma;
- os dois achados só dele;
- o marco só dele;
- a nave de quem veio antes, no estado do bioma.

Tudo com a sonda para a escala e o chão de cada bioma.

## 9. A folha 2D dos quatro biomas

Ele aprovou a proposta da §8 e pediu mais duas coisas (2026-12-09):

- **A ossada muda com o bioma:** está na §8.2.
- **Duas notas para a lista futura** (`PLANO-SONDA` §7, junto com as trocas de corpo da sonda): insetos que só
  existem num bioma, e a cor dos insetos mudando com o bioma.

A folha é `tools/rascunhos_biomas.py` → `tools/capturas/lugares/folha_biomas.png`, mais uma folha por bioma
(`folha_biomas_deserto.png`, `_gelo`, `_floresta`, `_alagado`).

- **De onde vêm as peças:** usa as peças de `rascunhos_lugares.py`. O chão de cada bioma tem as cores do jogo
  (`Mundo`).
- **O que cada bioma mostra:**
  - a pergunta difícil em destaque, de dia (com o drone lendo e a sonda de guarda) e de noite (lida, com a baliza);
  - seis lugares embaixo: uma resposta comum, a ossada, os dois achados, o marco e a nave de quem veio antes.

| Bioma | A pergunta difícil | A resposta comum | A ossada | Os dois achados | O marco | A nave de quem veio antes |
|---|---|---|---|---|---|---|
| Deserto | **água:** o poço numa fenda, entre lajes e mesas; de noite, o vapor sobe e a água brilha no fundo | o abrigo: a caverna na base da mesa | o verme da areia: a cabeça de boca redonda e as costelas em arco saindo da areia | o vidro de raio; a carapaça trocada, aberta pelas costas | a ossada colossal coberta pelas dunas | enterrada na areia até as pernas |
| Gelo | **energia:** a fissura quente; o gelo derretido em poças, o vapor e a borda quebrada em lajes | a água: o lago congelado com o buraco no meio | o bicho de presas: o crânio largo, com o peito preso num bloco de gelo | o inseto dentro do bloco de gelo; a cascata congelada | a sombra de um bicho de 30 m sob o lago; o ponto é a garra que furou o gelo | presa no gelo, com pingentes nas pernas |
| Floresta | **perigo:** o ninho sob as raízes de um toco gigante, com os ovos acesos e os insetos saindo | a água: a nascente entre as raízes | o bicho de galhos: os chifres em galhos, com musgo e uma árvore nova por dentro | a árvore que sangra resina; a flor-armadilha | a colmeia com cipós e uma árvore no alto | tomada pelo mato: cipós no casco e uma árvore em cima |
| Alagado | **solo:** a ilha de rocha firme no meio da lama e da água | a água: a fonte limpa na água parada | o bicho nadador: as lombadas saindo da água e o crânio chato na lama | a poça de âmbar sob a árvore de raízes altas; o ovo gigante boiando | os monólitos meio afundados | meio afundada, com a sonda dela na margem |

- **O gelo transparente:** nesta folha, o bloco e o lago de gelo deixam ver o que está dentro e embaixo. No jogo,
  isso é um material transparente, que custa mais no PC; o lago do marco pode usar uma textura com a sombra pintada
  por baixo.

**Aprovado** (ele, 2026-12-09: "Aprovo assim"). Os quatro biomas vão para o jogo como estão na folha.

## 10. No jogo: o plano

Os modelos saem das mesmas peças das folhas, pelo exportador da sonda (`tools/recon02_glb.py`), como a base
(`tools/base_glb.py`): o jogo e a folha não se separam. As regras vêm antes dos modelos, para jogar logo.

**Os tipos de cada bioma.** São os da folha dos biomas (§9), mais:

- **As quatro outras perguntas:** usam as da folha B (§7), nas cores do bioma.
- **O cristal e a pedra marcada:** são os achados de todo planeta e usam os da folha A (§7).

| Passo | O que entra |
|---|---|
| **L1. As regras** (feito, relatório §191) | O sorteio dá a família e o tipo a cada lugar (abaixo). A ficha da colônia sai dos lugares lidos. O último estudo vem com a ficha completa, no marco do bioma. Os achados e os marcos têm o estudo deles. Ainda com os modelos de hoje. |
| **L2. O exportador** (feito, relatório §192) | `tools/lugares_glb.py`: as peças das folhas viram `assets/lugares/<bioma>/<tipo>.glb`. A cor vai no vértice; o que acende de noite vai num material à parte. As manchas do chão viram a mancha do jogo. O ponto de leitura e o raio do drone viram marcas. |
| **L3. O deserto** (feito, relatório §193) | Os modelos dele, as luzes da noite e o vapor do poço só de noite. |
| **L4. O gelo** (feito, relatório §212) | Os modelos dele e o gelo que deixa ver dentro: o bloco tem material transparente; o lago do marco tem a sombra pintada por baixo (o gelo do chão leva o alfa da folha). As rachaduras finas e o buraco do lago aparecem inteiros (a borda do chão em até metade do raio, nos quatro biomas). |
| **L5. A floresta** (feito, relatório §213) | Os modelos dela, os bulbos e as flores que acendem de noite. A flor, a colmeia e o ninho abaixo de 15 mil triângulos (as esferas pequenas com menos gomos só no jogo). A cor do chão pintado na luz linear, nos quatro biomas: o musgo e a nascente aparecem. |
| **L6. O alagado** (feito, relatório §214) | Os modelos dele. O que afunda corta na água do jogo: a água pintada dos lugares (`chao<k>_agua`) tem as marolas, as gotas da chuva e o reflexo dos lagos. |
| **L7. A ficha e o arquivo** (feito, relatório §215) | A ficha da colônia na pausa (seis ícones; os lidos acesos). O aviso quando uma pergunta é respondida. A baliza no lugar lido. Os projetos novos dos achados de cada bioma (sete). A tela do arquivo refeita pelo caminho C da folha 2D (três páginas por ícone, o card do escolhido; relatório §216–§217), aberta também pela pausa. (A pausa refeita inteira saiu: a tela dos Controles da §211 resolveu.) |
| **L8. Desempenho e fecho** (feito no Mac, relatório §220; os 60 fps no PC ficam para quando os modelos forem refeitos em maior qualidade, decisão dele em 2026-12-10) | Até 15 mil triângulos por lugar; os marcos com um modelo simples de longe. 60 fps no PC. O bot de fotos por bioma. A build no PC, quando ele disser. O acabamento dos lugares (ele, 2026-12-09: "no geral o acabamento dos novos lugares está um pouco fraco"), na passada de arte do fim (P6). |

**As regras da L1:**

- **O sorteio.** As posições são as de hoje. Um segundo passo dá a família aos lugares que ficam (até
  `LONGE_MAX`):
  - **As seis perguntas.** A difícil do bioma vai no lugar mais longe. Das outras cinco, pelo menos duas ficam
    perto (níveis 1 e 2), para a ficha começar cedo.
  - **Os dois marcos:** a nave de quem veio antes e o marco do bioma, nos níveis 3 e 4, longe um do outro.
  - **Os achados:** o resto, passando pelos cinco tipos do bioma (o cristal, a pedra, a ossada do bioma e os dois
    achados só dele).
- **O estudo.**
  - **As perguntas:** como hoje: o nível pela distância, a experiência igual ao nível × 100.
  - **Os achados:** mais curtos (o tempo × 0,7), com a horda de um nível abaixo e a experiência igual ao nível × 80.
  - **Os marcos:** a horda de um nível acima e a experiência × 1,5. O drone circula o ponto de leitura no pé do
    marco, não o marco inteiro.
- **O último estudo.** Vem quando as seis perguntas estão respondidas, no lugar dos 8 estudos de hoje. É no marco
  do bioma, e o feixe da transmissão final sobe dele. Se o marco já foi lido, é na nave de quem veio antes; se as
  duas já foram lidas, no lugar mais longe.
- **Os lugares de dia e de noite:** continuam como hoje (cada lugar sempre, só de dia ou só de noite). A pergunta
  difícil se lê a qualquer hora, menos a água do deserto: o poço só se acha de noite, pelo vapor, e só se lê de
  noite.
- **O save:** a ficha sai dos lugares lidos, que o save já guarda. Os tipos saem da semente do planeta.

## 11. Os lugares em alta (relatório §241–§242)

Depois dos marcos, os achados e as perguntas também foram para a alta: a malha densa, as texturas de foto CC0 e o
`marco_alto.gdshader`. Ele viu a primeira folha (o deserto) e pediu que eu escolhesse sozinho, por serem muitos
modelos ("pode decidir por si mesmo... mande apenas o final ja feito").

- **O deserto:** o poço num sumidouro, o arco de rocha, a boca na areia, a árvore de vidro e a carapaça aberta.
- **Os comuns** (um modelo de cada, a rocha muda pelo bioma): a chaminé de enxofre, os fungos gigantes, a boca de
  magma entre as colunas de basalto, a laje de abrigo, o ninho de barro, o cristal partido e a pedra marcada.
- **O gelo:** a fissura quente, o lago congelado com o buraco, o bicho de presas, o inseto preso no bloco de ver
  através e a cascata congelada.
- **A floresta:** o toco com o ninho sob as raízes, a nascente, o bicho de galhos, a árvore da resina e a
  flor-armadilha.
- **O alagado:** a ilha de rocha, a fonte, o nadador, a árvore do âmbar e o ovo gigante.
- **A nave de quem veio antes** ficou como está (Blender, §234–§235); o chão da queda em volta dela foi para a
  alta no §243.

Cada lugar tem uns 22 mil triângulos e 5 mil de colisão. O glb antigo do lugar guarda só o chão pintado e o vapor,
o gás ou a fumaça; o `<tipo>_alto.glb` vem junto (as medidas têm `alta`). Como refazer: PADRAO-MODELOS §8.

## 12. Os ninhos, os destroços e o chão da nave em alta (relatório §243)

O que mais o jogador encontra no mapa também foi para a alta, sem folhas (ele: "pode seguir pra nave, destrocos e
ninhos"). As formas de antes ficaram; mudou o acabamento.

- **Os ninhos da horda**, duas variações de cada:
  - a toca: a boca funda na cratera, o beiço de carne, os espinhos curvos de quitina por cima, as veias acesas
    descendo para a boca, as cascas de ovo e as placas soltas;
  - a colmeia: as torres de barro com as caneluras sobre o pé largo, as três bocas em capuz com os dentes, os
    respiros acesos nas torres;
  - a planta gigante: o tronco torcido de casca em sulcos, as raízes em arco, as duas tocas entre elas, os sacos de
    ovos com as veias acesas na copa e as folhas caídas.
  A brasa acorda com o ninho e apaga quando ele cai; o caído escurece como carvão. As peles são tingidas pela cor do
  bioma.
- **Os destroços:** a sonda tombada veio raspando de trás. Ficam o sulco queimado, a terra levantada dos dois lados,
  as lajes do chão quebradas, o monte empurrado na frente, as pedras jogadas e os pedaços pelo caminho: as chapas
  tortas, os tubos e uma pata arrancada.
- **A nave:** o rastro (a de lado) ou a cratera (as outras duas) ganharam a borda de terra, as lajes, as pedras, o
  chão queimado e a sucata, na rocha de cada bioma. O enfeite do bioma de antes ficou (a areia contra o casco, os
  pingentes, os cipós, a água).

Como refazer: PADRAO-MODELOS §9.


## 13. O chão e a flora em alta (relatório §244)

O chão e as plantas também foram para a alta, sem folhas (ele: "chao e flora"). O mapa, o relevo e os pontos das
plantas ficaram; mudou o acabamento.

- **O chão:** quatro texturas de foto por bioma (CC0), escolhidas ponto a ponto: o plano, a mancha, o cascalho e a
  rocha nas encostas e na serra. O deserto tem a areia, o barro rachado e as pedrinhas; o gelo, a neve, a neve
  pisada e as pedras; a floresta, o chão da mata, as folhas caídas e as raízes; o alagado, a lama, a lama molhada na
  beira da água e os seixos na margem. O mapa de cor do planeta segue pintando por cima.
- **A flora:** as agulhas de arenito em camadas, o arco, as costelas de osso, os bulbos acesos (o deserto); os
  cristais com o miolo aceso, a agulha de gelo, as pedras de quinas com neve (o gelo); as árvores-tubo com a boca
  acesa e os fios, os fungos gigantes de lamelas acesas, os tufos de bulbos (a floresta); a árvore de raízes em arco
  com as gotas acesas, os juncos, os lírios (o alagado). Os tamanhos e os pontos são os de antes.

Como refazer: PADRAO-MODELOS §10.
