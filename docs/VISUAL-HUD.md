# A fase visual: os menus e o HUD

A 2ª peça da fase visual (a 1ª foi a sonda e os drones, `docs/VISUAL-SONDA.md`). O pedido dele (2026-12-08): "vamos
começar, tira foto de todos, separadamente e vamos analisar como melhorar".

## 1. As fotos

`bash tools/fotos_telas.sh` tira todas e junta em `tools/capturas/telas/`, com a folha de contato em
`tools/capturas/telas_folha.png` (`tools/folha_telas.py`):

- **`menu_01` a `menu_08`:** a órbita, o jogo novo, as quatro abas dos ajustes e o arquivo da Terra, vazio e cheio.
  Saem dos bots `--foto-orbita`, `--foto-ajustes` e `--foto-arquivo`.
- **`descida_01` a `descida_08`:** a descida, que é a tela de carga, e o pouso.
- **`jogo_01` a `jogo_13`:** as telas de dentro do jogo, pelo bot `--foto-sonda --telas`:
  - o HUD na calma (a sonda crua e com tudo), perto de um lugar, na luta, com a mordida, no fim do estudo, no
    conserto e de noite;
  - o menu do conserto e das melhorias;
  - a pausa;
  - o corpo destruído;
  - a tela do fim, na derrota e na vitória.
- **`hud_01` a `hud_10`:** cada parte do HUD recortada, no tamanho real:
  - a experiência, a bússola, o estudo, o drone, os cartões, as notícias e a mira;
  - o quadro da sonda, as ordens da cruz e os botões.

## 2. O que está pior, em toda tela

1. **Não tem cara de jogo pronto.** Tudo usa a letra padrão da Godot. Os menus são listas de texto, sem moldura e sem
   ícone. Nada da sonda aparece na tela: nem o branco com laranja e grafite, nem as chapas chanfradas, nem a faixa
   ciano da mente.
2. **Texto demais, e repetido.** A mesma coisa aparece duas a quatro vezes:
   - **Perto de um lugar** (`jogo_03`), quatro vezes: a notícia "chegue perto e solte o drone", a linha embaixo da
     bússola, o "△ solta o drone · 45 s de estudo" no meio e o rodapé "solta o drone perto de um lugar".
   - **Corpo destruído** (`jogo_11`) aparece duas vezes, em laranja e em vermelho.
   - **As notícias** repetem a mesma linha ("os drones de apoio voltam" duas vezes, `jogo_07`).
3. **Texto solto no mundo.** As notícias, o nome do lugar, os avisos do meio e as ordens da cruz não têm fundo. No
   gelo e na areia eles somem:
   - o verde de "uma poça de resina" no branco (`jogo_08`);
   - o laranja do lugar na pedra (`descida_08`).
4. **Cor sem regra.** Sete cores mudam de sentido de uma tela para outra:
   - o laranja é título de notícia, alerta, munição acabando e lugar de nível 3;
   - o verde é lugar de nível 1, peça instalada e carcaça para ler;
   - o amarelo é a experiência, o ouro é a Terra, e o ciano é o drone e o estudo.
5. **Partes que se encavalam ou saem da tela:**
   - **Na pausa** (`jogo_10`):
     - o HUD inteiro continua aceso atrás;
     - "Sair do jogo" bate no quadro da sonda;
     - a lista dos botões sai pela direita ("teclado e mous").
   - **No menu do conserto** (`jogo_04`), a notícia do lugar aparece por baixo dele, à esquerda.
   - **Nos ajustes** (`menu_03` a `menu_06`), os números da direita ficam em cima da nave.
   - **Na sensibilidade da câmera,** "100%" aparece com a barra em 40% (a barra vai de 30% a 200%).
6. **A luta não tem hierarquia.** No meio da horda, a vida da sonda, a vida do drone, de onde vem a onda e o estudo
   disputam o olho com o que não importa ali: a experiência, a hora do dia e os estudos feitos.
7. **As ordens da cruz ficam em cima da sonda** (`hud_09`), no meio de baixo da tela, no corpo dela. Elas se misturam
   com as pernas e as armas.

## 3. Tela por tela

- **A órbita** (`menu_01`, `menu_02`) é a melhor tela hoje: o título tem força, e a nave e o planeta fazem o fundo. Falta:
  - o menu ter uma moldura do jogo;
  - o rodapé mostrar o botão do controle, e não só o do teclado.
  
  No canto de baixo à direita há uma silhueta pequena de nave que parece sobra.
- **Os ajustes** (`menu_03` a `menu_06`): as barras são linhas sem marcador, e a tela é vazia à esquerda e cheia de
  números em cima da nave à direita.
- **O arquivo da Terra** (`menu_07`, `menu_08`) é uma parede de texto:
  - as espécies não têm figura;
  - as linhas de "Desconhecida" ocupam o mesmo espaço das lidas;
  - os projetos, os lugares e os planetas se misturam na coluna da direita.
- **A descida** (`descida_*`) é bonita e não precisa de HUD. Só não diz que um botão pula, depois que tudo carregou.
- **O HUD na calma** (`jogo_01`, `jogo_02`) está limpo o bastante.
- **A bússola** (`hud_02`):
  - é uma caixa cinza com marcas pequenas;
  - a distância cai em cima das marcas ("197 m56", `jogo_07`);
  - não dá para ler o tamanho de uma horda de longe.
- **O quadro da sonda** (`hud_08`) é a parte mais bem resolvida (o botão, a arma e o estado), mas:
  - é todo texto;
  - com as sete armas, vira uma tabela;
  - os botões de baixo saem do quadro.
- **O estudo** (`hud_03`) e **o drone** (`hud_04`) são duas barras finas de estilos diferentes.
- **Os cartões** (`hud_05`) são bons: o fundo, a faixa da cor e o título grande. São o caminho para o resto.
- **O menu do conserto e das melhorias** (`jogo_04`) é uma lista de 25 linhas:
  - a explicação vem centrada embaixo do nome, desalinhada;
  - o custo não aparece no item;
  - "instalada" se repete;
  - os projetos fechados mal se leem.
- **A pausa** (`jogo_10`) tem os problemas do item 5 do §2, e a lista dos botões é um texto comprido.
- **O corpo destruído** (`jogo_11`) aparece duas vezes, e a câmera fica perdida no chão.
- **A tela do fim** (`jogo_12`, `jogo_13`) está bem organizada. Mas:
  - é o momento do nome do jogo (o relatório final) e parece uma lista de números;
  - a vitória e a derrota têm a mesma cara;
  - a notícia do jogo ainda aparece atrás.

## 4. Como melhorar (a proposta, para discutir)

**Uma língua só para a tela, tirada da sonda:**

- **A letra:** uma letra com caráter para os títulos e os números (técnica, um pouco estreita, com números de largura
  fixa para não pularem), e uma letra limpa para os textos.
- **As molduras:** painéis com os cantos chanfrados como as chapas da sonda, fundo grafite translúcido e um filete
  da cor do assunto. Os cartões de hoje já são quase isso.
- **As cores, cada uma com um sentido só:**

  | Cor | Sentido |
  |---|---|
  | branco | informação |
  | laranja | ação e botão (o laranja da sonda) |
  | ciano | a mente e o drone |
  | vermelho | perigo e dano |
  | ouro | a Terra (projetos, último estudo) |

  O verde sai, ou fica só para "pronto".
- **Ícones no lugar de palavras:** as armas, as ordens, os lugares e as espécies.

**Cada informação num lugar só:**

| Canto | O que fica |
|---|---|
| Em cima à esquerda | a missão (o estudo, o último estudo, a hora) |
| No alto, no meio | a bússola |
| Em cima à direita | o drone |
| Embaixo à esquerda | a sonda e as armas |
| Embaixo à direita | as ordens da cruz, fora da sonda |
| No meio | só o que pede ação agora, num cartão com o botão |

- As notícias viram cartões curtos com ícone, sem repetir o que já está na tela.

**O HUD que muda com a hora:**

- **Na calma:** a experiência, os estudos e a hora.
- **Na luta:** somem e dão lugar à vida, à munição e à onda.

**Os menus com a mesma moldura:**

- **As melhorias** viram cartões com ícone, custo e estado.
- **O arquivo da Terra** ganha abas (espécies com a figura do inseto, lugares, projetos e planetas).
- **A pausa** esconde o HUD e mostra os botões numa figura do controle.

**A tela do fim como o relatório do título:** um documento transmitido à Terra, com o carimbo "PLANETA ESTUDADO" ou
"SINAL PERDIDO", os números da partida e o que foi mandado. É onde o nome do jogo aparece.

**O próximo passo:** três caminhos em 2D, a mesma tela da luta e o mesmo menu das melhorias desenhados em cada um.
Depois da escolha, o jogo:

- **A. Telemetria:** o instrumento da sonda. Fica técnico, com chapas chanfradas, réguas, números de largura fixa e
  pouco brilho.
- **B. Relatório:** o arquivo da missão. Usa o papel escuro, as etiquetas, os carimbos e o texto datilografado nos
  menus, com o HUD bem discreto.
- **C. A mente:** o que o drone vê. É um holograma ciano, com linhas finas, cantos curvos e brilho, como o feixe do
  estudo.

Os erros do item 5 do §2 se consertam junto, no refazer de cada tela.

## 5. Os três caminhos em 2D

O pedido dele (2026-12-08): "Faça os 3". `python3 tools/rascunhos_hud.py` desenha em HTML e fotografa no Chrome:

- **As telas:** em cada caminho, a mesma luta, o mesmo menu do conserto e das melhorias e o mesmo fim.
- **Onde ficam:** em `tools/capturas/rascunhos_hud/`:
  - `a_luta.png` a `c_fim.png`, as nove telas;
  - `caminho_a.png`, `caminho_b.png` e `caminho_c.png`, as três telas de cada caminho em tamanho real;
  - `folha.png`, as nove juntas.
- **Os fundos:** são fotos do jogo sem o HUD. O bot `--foto-sonda --telas` grava `telas/fundo_calma.png` e
  `telas/fundo_luta.png`, a luta no mesmo quadro de `jogo_05_hud_luta`.
- **Os botões:** são as imagens do jogo (`assets/ui/botoes/`). Os ícones das armas, das ordens e das melhorias foram
  desenhados à mão no próprio script.
- **Os dados:** as melhorias, os custos, os textos e os botões são os do jogo. A luta e o fim usam uma partida
  inventada:
  - a onda 3 de 4, com 142 vivos;
  - a sonda com 840 de 1200;
  - 280 de experiência;
  - o fim com 9 estudos, 3 espécies lidas e 2 projetos.
- **O que vale para os três** (a proposta do §4):
  - cada informação num canto só;
  - as ordens da cruz fora da sonda;
  - o cartão do meio só para o aviso da onda;
  - a experiência, a hora e os estudos fora da luta;
  - as espécies da horda, com as não lidas marcadas;
  - as melhorias como itens com ícone, custo e estado, e a escolhida em detalhe;
  - o fim como o relatório transmitido à Terra.

**Os três caminhos:**

| Caminho | A cara | A luta | O menu | O fim |
|---|---|---|---|---|
| **A. Telemetria** | Chapas grafite chanfradas, filete da cor do assunto, réguas com marcas, números de largura fixa, quase sem brilho | Painéis nos quatro cantos, vida em segmentos, armas em grade com medidor, ordens em cruz | Quatro colunas (armas, corpo e drone, conserto e projetos), a ficha da escolhida com o botão laranja | Quadros de números, a partida minuto a minuto (estudos e corpos perdidos), o que foi à Terra em três colunas |
| **B. Relatório** | Papel escuro, fitas de etiqueta, etiqueta de papel, carimbos, máquina de escrever | O mais discreto: sem painel, texto com halo, barras de █, a bússola só uma linha | Uma pasta com abas (L1/R1), a lista datilografada à esquerda, a ficha da peça com o desenho técnico à direita, o carimbo "aprovar o pedido", a ordem de conserto grampeada | A folha do relatório com a foto do planeta presa no clipe e o carimbo "PLANETA ESTUDADO" (ou "SINAL PERDIDO") |
| **C. A mente** | Holograma ciano, traço fino, cantos redondos, brilho, linhas de varredura | A bússola em arco; o estudo num anel em volta do lugar, no mundo; a vida da sonda num arco com as armas em nós; a horda em arcos vermelhos em volta da mira | O mundo aparece; os itens em pílulas dos dois lados, com linhas até a parte da sonda; o conserto num anel em cima dela | O planeta em arame com os lugares estudados e a base, e a linha da transmissão até a Terra |

**As letras:** o rascunho usa as do Mac. No jogo seriam letras livres (OFL), que esperam o OK dele para baixar. (Feito:
ele deu o OK e escolheu o Exo 2 depois da folha com o jogo fotografado em cada letra; relatório §324 e §324.1,
`scripts/letras.gd`.)

| Caminho | No rascunho | No jogo |
|---|---|---|
| A | DIN Condensed, DIN Alternate e Avenir Next Condensed | Barlow Condensed e Barlow |
| B | American Typewriter, Courier New e Futura | Courier Prime e Oswald |
| C | Avenir Next | Exo 2 |

**O que falta:** a escolha dele. Pode ser um caminho, ou partes de cada um. Depois, o jogo, tela por tela, junto com
os erros do item 5 do §2.

## 6. A 2ª rodada: mais limpa

**O retorno dele à 1ª rodada** (2026-12-08):

> até achei interessante a ideia de apontar na sonda onde cada peça entra, mas eu queria um hud mais limpo, menos
> texto e mais visual. os botoes de controles nao precisam ficar na tela, depois vamos criar uma forma de apresentar os
> controles pro jogador.

**As regras desta rodada:**

- Nenhum botão do controle na tela, nem no HUD, nem nos menus. Os controles vão ser apresentados de outro jeito,
  depois.
- Nenhum rótulo que um ícone ou um medidor resolva:
  - as armas e as ordens não têm nome;
  - a horda é o ícone da espécie com a conta, e a não lida aparece tracejada;
  - a experiência é uma faísca com o número;
  - o fim mostra ícones com os números.
- O menu das melhorias aponta na sonda onde cada peça entra. Os projetos da Terra não são peças: ficam numa fileira
  embaixo, sem linha.

**Como fazer as imagens:**

- **O fundo do menu:** `godot --path . -- --foto-sonda --oficina --bioma=deserto` fotografa a sonda inteira, com todas
  as peças, de três quartos pela frente e longe da base. Grava `tools/capturas/telas/fundo_oficina.png` e
  `oficina.json`, com onde cada peça cai na foto (`Camera3D.unproject_position` das juntas: `Arma_E`,
  `Foguetes_D`, `Canhao`, `Morteiros`, `Bico`, `Tambor`, `Aranha`, `Apoio_D`, `Doca_Mente`, `Coxa_*`...).
  `tools/fotos_telas.sh` roda esse bot também.
- **Os rascunhos:** `python3 tools/rascunhos_hud2.py` usa os dados, os ícones e o Chrome da 1ª rodada. Grava em
  `tools/capturas/rascunhos_hud/r2/`:
  - as nove telas;
  - `caminho_a.png` a `caminho_c.png`;
  - `folha.png`.

**Os três caminhos:**

| Caminho | A luta | O menu | O fim |
|---|---|---|---|
| **A. Chapas** | Placas grafite chanfradas nos cantos: a bússola com ícones, o estudo em segmentos com as quatro ondas, o drone, a horda, a vida em segmentos, seis quadros de arma (ícone e medidor) e a cruz das ordens. A onda que chega é uma seta vermelha em volta da mira. | Quadros de ícone dos dois lados, com linhas em cotovelo até a peça na sonda. A escolhida fica em laranja e abre a ficha (nome, uma linha, custo, "pedir"). | Uma placa com cinco números e ícones, a partida minuto a minuto e o que foi à Terra em figuras com o nome. |
| **B. Anéis** | O holograma da mente: a bússola em arco, o anel do estudo em volta do lugar (no mundo) e o anel do drone no próprio drone. A vida da sonda é um arco com as armas em nós, as ordens são quatro nós em losango e a horda são arcos em volta da mira. | Nós redondos dos dois lados, com curvas de luz até a peça. | O planeta em arame com os lugares (ícone do tipo) e a base, e a linha da transmissão até a Terra. |
| **C. Mínimo** | Quase nada fixo: uma linha de bússola, o anel do estudo e o do drone no mundo. A mira carrega as armas: o calor à esquerda, os foguetes à direita, o morteiro em cima, o canhão embaixo e o tanque do lança-chamas. A vida da sonda é uma linha embaixo, com as quatro ordens dos lados. | Sem lista: cada peça é um ponto na própria sonda. A instalada é um ✓ pequeno; a que dá para pedir, um ícone laranja. Várias no mesmo lugar (as três do drone) abrem em leque. A escolhida abre a ficha ao lado. | O título grande, uma linha de números com ícones, as figuras do que foi à Terra e dois botões. |

**O que falta:** a escolha dele, de um caminho ou de partes de cada um. As letras do jogo continuam esperando o OK
para baixar (§5).

## 7. A escolha: o C, com os ajustes dele

**O pedido dele** (2026-12-08):

> gostei do C, principalmente o minimalismo dos medidores em volta da mira, mas tem informação demais concentrada ali,
> talvez deixar apenas o medidor de calor da metralhadora e o carregamento do canhao seja melhor, os outros contadores
> talvez no canto inferior direito, e os contadores de tempo/energia dos destacaveis ao lado esquerdo com mini icones
> estilo o que fez na opcao A. a vida da sonda e do drone poderiam ficar no canto superior direito.
>
> o menu de manutenção esta legal na opcao c, mas da um card destacado mostrando detalhes e repesentacao de cada upgrade

`python3 tools/rascunhos_hud3.py` grava em `tools/capturas/rascunhos_hud/r3/`:

- `luta.png`;
- `menu_lanca_chamas.png`;
- `menu_escaner_rapido.png`;
- `folha.png`.

**A luta:**

| Onde | O que fica |
|---|---|
| Na mira | Só o calor da metralhadora, num arco à direita, e a recarga do canhão, num arco à esquerda. Os dois enchem de baixo para cima. |
| Em cima, no meio | A linha da bússola, com os pontos e a horda em vermelho. Ao lado, a marca das espécies não lidas. |
| Em cima à direita | A vida da sonda (branca, com o pedaço vermelho do dano novo) e a do drone (ciano), em linhas finas com o ícone. |
| No mundo | O anel do estudo em volta do lugar e as quatro ondas. O anel do drone no mundo saiu: a vida dele está em cima. |
| Embaixo à esquerda | Os destacáveis e o pulso, em mini quadros como os do A (ícone e medidor): o tempo do apoio, a energia da aranha, as minas e a recarga do pulso. O que está em campo tem borda ciano. |
| Embaixo à direita | A munição de todas as armas, nos mesmos mini quadros: as balas das metralhadoras (1312), os obuses do canhão (30), os foguetes e o morteiro (os pontos carregados e a reserva no canto), o tanque do lança-chamas e a recarga da pancada. |

**O menu:** é o do C (as peças marcadas na própria sonda) com um card destacado da escolhida, à direita e ligado ao
ponto. O card mostra:

- a peça de perto, numa foto;
- o tipo, o ícone e o nome;
- a linha do que ela faz;
- os números com medidor (no lança-chamas: o alcance, a abertura, o tanque e a reserva);
- o custo, o que sobra e "pedir".

Quando a escolhida está no leque do drone, o leque abre em volta do ponto.

**As fotos das peças:** o bot `--oficina` grava também `telas/peca_<nome>.png`, cada peça de perto e vista de fora da
sonda. No jogo, o card pode usar uma câmera ao vivo, como essas fotos (um SubViewport olhando a junta da peça).

**O que falta:** o OK dele para levar ao jogo (veio: §8).

**O 2º retorno dele:** pediu o calor à direita e o canhão à esquerda da mira, e perguntou onde estava a munição das
metralhadoras e do canhão. Ela não estava em lugar nenhum; agora fica nos dois primeiros mini quadros de baixo à
direita. O anel ciano acima da sonda é o estudo enchendo em volta do lugar, com as quatro ondas nos pontos embaixo.

## 8. No jogo

2026-12-08. Ele aprovou: "ta bom, pode implementar e vou testar depois." O C com os ajustes (§7) está no jogo.

**Os arquivos:**

| Arquivo | O que faz |
|---|---|
| `scripts/jogo/icones.gd` (`Icones`) | Os ícones dos rascunhos (os mesmos SVG de 24 × 24 de `tools/rascunhos_hud.py` e `rascunhos_hud2.py`, mais sol, lua, parar, caixa e seta). Rasterizados na hora no tamanho da tela (`Image.load_svg_from_string`), guardados e pintados na cor pedida, com sombra. |
| `scripts/jogo/hud_jogo.gd` | A bússola fina, os dois arcos da mira, as vidas embaixo à esquerda e os quadrinhos embaixo à direita (os destacáveis em cima das armas, §10). O quadro antigo da sonda (com os botões) saiu. |
| `scripts/jogo/tela_sonda.gd` (`TelaSonda`) | O canto de cima à direita (a experiência, o dia e a noite, o último estudo, a chave do conserto; §10) e o que fica no mundo (o anel do estudo e as ondas, a leitura, a carcaça e a caixa-preta por ler). |
| `scripts/jogo/menu_oficina.gd` (`MenuOficina`) | O menu do conserto e das melhorias: a câmera da oficina, os pontos na sonda, o card com a câmera da peça, os projetos embaixo e as setas. |

**A luta:**

| Onde | No jogo |
|---|---|
| A mira | Só o ponto. À direita, o arco do calor (laranja; fervendo, pisca vermelho). À esquerda, o da recarga do canhão (só com o canhão; sem obuses, a trilha fica vermelha). |
| A bússola | A linha de 180°, sem letras nem distâncias. Traço laranja no norte. Hordas em traço vermelho da largura do bando, últimos da horda em pontos vermelhos. Lugares em losango ciano (vazado se fechado agora), último estudo em losango de ouro, base com a casinha. Ninhos, destroços, coletores e corpo caído em pontos. Ao lado direito, na luta: o inseto tracejado e quantas espécies desconhecidas vieram. |
| Em cima à direita | A vida da sonda e a do drone, sempre. O dano recente fica vermelho meio segundo. Abaixo de 30%, pisca. Sem corpo, o ícone riscado. |
| Embaixo à direita | Um quadrinho por arma instalada, com o número em cima: as metralhadoras (as balas), o canhão (os obuses), os foguetes e o morteiro (marquinhas carregadas, a reserva em cima), o lança-chamas (o tanque, os segundos da reserva) e a pancada. Sem munição: ícone e número vermelhos. Morteiro mirando e lança-chamas queimando acendem a borda. |
| Embaixo à esquerda | O apoio (a energia), a aranha (a vida), as minas (as marquinhas) e o pulso (a recarga), só os instalados. Em campo: borda e ícone ciano. Caído: vermelho. Sem balas: rosado. |
| No mundo | O anel do estudo cerca a marca do farol do lugar e enche de cima, no sentido do relógio. Embaixo dele, um ponto por onda prevista (vermelhos os que já vieram). A sonda longe do drone: o anel pisca. Perto de um lugar: os pontos do nível e o anel vazio pulsando quando dá para soltar o drone. A horda vindo atrás: o anel vermelho enche até os 80 m em que ela desiste. A carcaça e a caixa-preta por ler ganham o ícone delas num anel pulsando; lendo, o anel enche. |
| Em cima à esquerda | A faísca e a experiência; o sol ou a lua e o tempo até virar; a Terra de ouro (o último estudo pedido; com o ✓, o planeta estudado). Embaixo, a chave do conserto: vindo (seta e barra da viagem), parado esperando (chave e "parar" piscando), instalando (a peça e a barra), consertando, repondo (a caixa), esperando a calma (o relógio) e o convite (a chave pulsando, com a vida ou a caixa). |
| Sem corpo | O ícone do corpo riscado no meio e, com o drone na base, o anel do corpo novo enchendo. |

**O menu:**

- A câmera vai em meio segundo para a frente e o lado da sonda, a mesma do bot `--oficina`. Com um morro no caminho, ela
  vai para o outro lado; com os dois tapados, chega mais perto. Ao fechar, volta a câmera do jogo.
- **O giro** (o 3º retorno dele: "quando selecionado um upgrade que fica do outro lado da sonda ou nas costas, a camera
  gira?"):
  - a câmera roda em volta da sonda, pelo caminho mais curto, quando a escolhida está a mais de 80° da vista;
  - ela para de três quartos para a peça, 35° antes de ficar de frente para ela;
  - a escolha ao lado da vista de agora não mexe na câmera, nem as do meio (o encaixe do drone), o conserto e os
    projetos;
  - os pontos atrás do corpo ficam apagados;
  - a câmera do card olha a peça do lado da câmera grande, então a peça das costas aparece por trás.
  As peças em volta da sonda (0° na frente, positivo para a direita dela):

  | Peça | Ângulo |
  |---|---|
  | Lança-chamas, canhão | 0° |
  | Corrida | 29° |
  | Apoio | 49° |
  | Foguetes, pernas | 90° |
  | Aranha | 129° |
  | Morteiro | 180° |
  | Minas | −134° |
  | Segunda metralhadora | −68° |
  | Drone e blindagem | no meio |
- Cada melhoria é um ponto na peça dela, com os mesmos estados de §7. As três do drone ficam em leque no encaixe.
- As setas andam para o ponto mais perto do lado apertado: os da sonda, a chave do conserto em cima e os projetos
  embaixo.
- A escolhida que ainda não está na sonda aparece nela enquanto está escolhida (a prova).
- **O card:** a foto é uma segunda câmera ao vivo (um SubViewport no mesmo mundo, olhando a peça de fora), então mostra a
  peça na prova. Os projetos da Terra, sem peça, mostram o ícone grande em ouro. O nome diminui até caber. Os números
  vêm das constantes do jogo (`MenuOficina._ficha`).
- **O pedido:** "pedir" laranja; apagado sem experiência; a seta ciano a caminho; o ✓ instalada; e, nos projetos
  fechados, o cadeado e o ícone do lugar cujo primeiro estudo o abre.
- O conserto tem card também: a sonda inteira, a vida do corpo, a munição, as minas e a aranha caída.

**O que saiu da tela:**

- todo `{botão}`: a cruz das ordens, a linha de baixo, o "solta o drone", o "lê a carcaça", o "pede conserto" e o
  rodapé do menu;
- as frases do estudo, da leitura, do conserto e da horda vindo atrás, que viraram os anéis e os ícones;
- a barra do drone com o texto;
- o "EXPERIÊNCIA", o "estudados · corpo".

**As fotos:**

- `godot --path . -- --foto-sonda --telas` refaz as telas `jogo_NN`.
- `godot --path . -- --foto-sonda --menu --bioma=deserto` grava `telas/oficina_<id>.png`. É a partida inventada dos
  rascunhos, e as fotos passam por:
  - o conserto, o lança-chamas e o escâner rápido;
  - o morteiro e a segunda metralhadora (a câmera gira para as costas e para o outro lado);
  - o canhão e a aranha;
  - o tripé, a solda e as pernas.

  O bot escreve o ângulo de cada peça e o da câmera em cada foto. As setas andam, e no fim ele confere que a câmera do
  jogo voltou.

**O que ficou:** os quatro pontos foram feitos na §9.

## 9. Os avisos em cima à esquerda e a tela do fim

2026-12-08. Mostrei os quatro pontos que tinham ficado. Ele pediu: "vamos fazer agora. como lado esquerdo superior está
vazio, acho que cabe concentrar lá as notificações e alertas".

**Os avisos** (`HudJogo.avisos`):

- **Onde:** eram três lugares, agora é uma pilha só, em cima à esquerda, embaixo da experiência, do dia e da noite e do
  conserto (a partir de y 166). Os três eram:
  - as notícias da esquerda, no meio da altura;
  - o aviso grande no meio do alto (`HudTeste.avisar`);
  - os cartões da direita.
- **A pilha:**
  - o mais novo fica em cima;
  - cada aviso entra deslizando da esquerda e apaga no fim;
  - os outros descem devagar para o lugar deles.
- **A notícia** (`noticia(titulo, sub, icone, cor)`):
  - o ícone, o título numa linha da cor e a linha de baixo, numa faixa escura leve;
  - fica 6 s;
  - a mesma notícia de novo só renova a que está lá (o "morteiro recarregando" apertado várias vezes).
- **O alerta** (`alerta(icone, titulo, sub, cor, linhas, segundos)`):
  - é o que era aviso grande ou cartão;
  - a faixa mais escura com o filete da cor, o ícone num anel que pulsa ao entrar, o título em maiúsculas, o `sub` mais
    claro e as linhas;
  - fica 8 s; o diário da caixa-preta fica 14 s e o último estudo pedido, 12 s.
- **Até 5 na tela.** Passando disso, sai a notícia mais velha; os alertas ficam.
- **Com o menu aberto,** os avisos esperam escondidos. Na tela do fim, somem.
- **Os que eram dois viraram um só:**
  - estudo transmitido;
  - espécie catalogada;
  - caixa-preta;
  - o último estudo pedido.
- **A quebra:** as linhas quebram em 470 px.
- **As cores:**

  | Cor | Avisos |
  |---|---|
  | Ciano | O drone e o estudo |
  | Verde | A espécie lida e a peça instalada |
  | Ouro | A Terra |
  | Ferrugem | A caixa-preta |
  | Vermelho | Perigo |
  | Rosado | Munição no fim, o drone que voltou sem o estudo |

**O texto que saiu ou encurtou:**

- **Saiu:**
  - o cartão "NA HORDA · N ESPÉCIES DESCONHECIDAS": o número já fica ao lado da bússola;
  - as notícias "falta experiência" e "projeto fechado" no menu: o card mostra o que falta e o cadeado;
  - o "chegue perto e solte o drone": o anel do farol diz.
- **Encurtou:** as frases de explicar o controle, como "fora da luta, peça a reposição à base no menu do drone", que
  virou "a base repõe no conserto".
- **Os ícones:** cada aviso ganhou o seu (o drone, a chave, o inseto, a Terra, a lua, a peça...).

**A tela do fim** (`HudJogo._fim`):

- **Em cima:** o título, o planeta em laranja e o motivo numa linha.
- **O resumo:** cinco ícones com o número grande e o nome pequeno embaixo: o tempo, os estudos, a experiência, os
  insetos mortos e os corpos perdidos.
- **O que foi à Terra:** o ícone da Terra e as fichas:
  - as espécies lidas, em verde, com o inseto;
  - os projetos abertos, em ouro, com o ícone de cada um.

  Sem nada novo, essa parte some.
- **As escolhas:** duas cartas, "próximo planeta" (a seta) e "ficar aqui" (a sonda; só na vitória).
  - A escolhida tem a borda laranja e o brilho do card do menu.
  - As setas e o mouse escolhem; o confirmar e o clique vão (`Jogo.fim_sel`, `Jogo._fim_entrada`).
  - O △ ainda fica direto, como antes.
  - Com o ✕ de antes, o próximo planeta segue igual (a carta escolhida ao abrir).
- **Os textos de menos peso** (os nomes do resumo, a carta apagada, as linhas do card do menu) usam o cinza opaco
  `HudJogo.APAGADO` em vez de transparência, por causa da G1 (80% de opacidade).

**A aranha no card:** a câmera do card fica no mesmo lugar e fecha o campo de 34° para 15° só na aranha
(`MenuOficina.FOV_ARANHA`). A aranha dobrada na baia enche a foto em vez de ficar pequena entre as patas.

**As fotos:**

- O bot `--foto-sonda --telas` ganhou três telas:
  - `jogo_09_hud_avisos`: os avisos empilhados;
  - `jogo_14_fim_vitoria`, com as fichas;
  - `jogo_15_fim_vitoria_ficar`: a outra carta escolhida.
- Os recortes `hud_NN` seguem o HUD novo: a experiência, a bússola, as vidas, os avisos, a mira, os destacáveis e as
  armas.

**O que ficou:** falta ele jogar. O build no PC fica para quando ele avisar que o PC está ligado.


## 10. Os cantos trocados (o teste dele)

2026-12-09. O pedido dele, para testar:

- os quadrinhos dos itens (os destacáveis) saem de baixo à esquerda e vão para cima das armas;
- as linhas da vida saem de cima à direita e vão para baixo à esquerda;
- a experiência e o dia vão para cima à direita;
- em cima à esquerda ficam só os avisos.

**Como ficou:**

| Canto | O que tem |
|---|---|
| Em cima à esquerda | Só os avisos. Eles começam no alto (`AVISOS_Y` 34, era 166, embaixo da coluna da experiência). |
| Em cima à direita | A coluna que era da esquerda (`TelaSonda._canto`): a experiência, o dia ou a noite, o último estudo e a chave do conserto. O ícone fica na beira da tela e o número (ou a barra) à esquerda dele. O último estudo e o conserto foram junto, para a esquerda ficar só com os avisos. |
| Embaixo à esquerda | As duas linhas da vida (a sonda em cima, o drone embaixo), com o ícone na frente. |
| Embaixo à direita | As armas na linha de baixo e os destacáveis numa linha em cima delas, os dois alinhados pela direita. Entre as duas linhas fica o vão do número das armas (`ITENS_VAO`). |

**O que ficou:** é um teste: falta ele ver as fotos e jogar. O jeito de antes está no commit b4ef874.

**O retorno dele (relatório §210):** gostou dos cantos.

- **Experiência:** saiu do HUD; só o menu das melhorias mostra.
- **Quadrinhos:** sem números, uma barra só cada. Metralhadoras e canhão mostram o total; foguetes e morteiros, a
  reserva; o lança-chamas, o tanque e a reserva juntos.
- **Pancada:** saiu dos quadrinhos.
- **A mira virou um anel em quatro pedaços:** o calor à direita, o canhão à esquerda, os foguetes carregados embaixo e
  os morteiros carregados em cima, um gomo por tiro.
- **A pancada pronta de novo:** um anel abre e some em volta da mira.
  Desde a §225–§226 do relatório, é a descarga: o anel ficou azul, e um raio azul cheio fica no ombro do ícone da
  sonda, embaixo à esquerda, enquanto ela está pronta (carregando, só o contorno apagado).
