# A base: a fase visual (3ª peça)

A terceira peça da fase visual (`docs/PLANO-SONDA.md` §6). Ela segue o caminho de sempre:

1. o briefing;
2. a folha 2D com três caminhos;
3. a escolha dele;
4. os ajustes na folha até ele aprovar;
5. o 3D no jogo.

A sonda e o drone estão em `docs/VISUAL-SONDA.md`; os menus e o HUD, em `docs/VISUAL-HUD.md`.

## 1. O pedido

- **A base viva** (ele, 2026-12-08). O que ele quer ver:
  - robôs extratores entrando e saindo com os recursos;
  - outras máquinas e drones construindo e consertando;
  - o chão em volta pisoteado e amassado;
  - o lugar da base com mais cara de coisa feita.
- **Tudo só visual** (ele, 2026-12-08): "quando for reconstruir a base, não precisa contar nada, tudo é apenas
  visual". Os extratores, os coletores e o vai e vem não contam metal nem biomassa.
- **"Vamos pra base"** (ele, 2026-12-08), depois dos menus e do HUD.
- **Para depois, mas a forma tem de deixar lugar:**
  - a oficina de trocar o corpo da sonda (`PLANO-SONDA` §7);
  - o vídeo da sonda pousando e da base se montando, no lugar da tela de carga (`PLANO-SONDA` §6);
  - os prédios de personalização.

## 2. O que a base é na história e no jogo

**Na história** (`PLANO-SONDA` §1):

- A Terra mandou naves a vários planetas. Cada nave solta o equipamento de uma base que se constrói e trabalha
  sozinha.
- Robôs operários saem atrás de recursos e voltam.
- Prédios novos aparecem conforme a sonda ganha experiência.
- O jogador não manda em nada disso, e a base nunca é atacada.

**Onde o jogador a encontra:**

1. **No começo:** a sonda sai dela, da vaga a sudeste da porta.
2. **No conserto:** os dois drones de manutenção e o drone de carga saem dela e voltam.
3. **No corpo novo:** com o corpo destruído, o drone escaneador voa até ela, e 20 s depois sai um corpo novo. É a
   hora mais forte da base: a mente volta para casa.
4. **Na bússola:** a casinha. O nível dos lugares sobe com a distância dela.
5. **Depois:** a oficina e o vídeo do pouso.

O jogador passa pouco tempo nela. Ele a vê quase sempre de longe, voltando, e de perto na hora do corpo novo.

## 3. Como está hoje

As fotos são do bot `godot --path . -- --foto-sonda --base`, em `tools/capturas/base/`. Elas mostram a base de
cima, de três quartos, chegando pelo chão, de perto, dos dois lados, de costas, na vista do jogo e de noite.

| Peça | Hoje |
|---|---|
| O módulo | A cápsula de pouso: o corpo redondo e branco, de 7 m de largura e 7 m de alto (10 m com o mastro). Tem quatro pernas, dois tanques, a porta acesa com a rampa listrada, a faixa ciano, a faixa laranja e o farol vermelho no mastro. |
| A garagem e a tremonha | Coladas no módulo, a oeste e a leste. |
| O pouso do drone | Nas costas do módulo. |
| Os coletores | Dois, guardados na garagem. |
| As jazidas | 17 montes de cristal com luz; a mais perto fica a 34 m. |
| As fissuras | 7 rachaduras com brilho laranja. |

A sonda tem 4,5 m de largura, 5 m de comprimento e 4 m de altura. O módulo é quase do tamanho dela.

## 4. O que funciona e o que não

**Funciona:**

- as cores já são as da sonda: o branco quente, o grafite, o laranja e a faixa ciano;
- de perto, a porta acesa e a rampa listrada dizem "entrada";
- o farol vermelho no alto do mastro.

**Não funciona:**

- **Pequena demais.** Com 7 m de largura e quase a altura da sonda, de 30 m (a vista do jogo) ela parece um silo, não
  um lugar.
- **Parada.** Nada anda:
  - os coletores só saem para esvaziar extratores e montes de carcaça com digestor, e os dois saíram com o jogo
    antigo (relatório §162), então eles ficam na garagem para sempre;
  - os drones de manutenção só aparecem no conserto.
- **Sem chão.** O módulo fica num chão liso e limpo, sem marcas, trilhas, placas ou cabos. Não parece que alguém
  trabalha ali.
- **Não se lê de longe:**
  - de dia, ela some no horizonte;
  - de noite, é uma mancha laranja pequena.

  O drone voa para ela quando o corpo cai, mas ela não é o marco do mapa. Quem a acha é a bússola.
- **Não diz o que faz.** Nada mostra onde nasce o corpo novo, de onde saem os drones ou por onde o estudo vai à
  Terra.
- **Não cresce.** A história diz que aparecem prédios com a experiência; hoje ela é a mesma do começo ao fim.
- **O teto.** O cone de cima tem um brilho vermelho de chapa polida, que destoa do resto (foto 04).
- **Restos do jogo antigo:**
  - as jazidas e as fissuras eram recursos de prédios que não existem mais;
  - a garagem e a tremonha só fazem sentido com os coletores andando.

## 5. O que a base nova tem de dizer

1. **Casa, de longe.** Uma silhueta alta e só dela, com uma luz de farol que se veja do outro lado do mapa, de dia e
   de noite. O drone voltando tem um alvo, e o jogador também.
2. **Um lugar, não uma peça.** Várias vezes maior que a sonda, com espaço para ela parar dentro (a vaga hoje, a
   oficina depois).
3. **Viva** (o pedido dele):
   - os extratores indo e voltando das jazidas;
   - os drones voando entre as plataformas;
   - um guindaste ou braço trabalhando;
   - as luzes piscando e o vapor.

   Tudo só visual, sem contar nada.
4. **O chão conta a história:** as trilhas batidas até as jazidas, as marcas das patas, as placas de pouso, os cabos
   e o entulho da obra.
5. **Mostra o que faz:**
   - **o berço onde o corpo novo nasce:** o lugar mais importante, aonde a mente volta;
   - a plataforma dos drones de manutenção;
   - a antena que fala com a Terra.
6. **Cresce com a experiência** em quatro estágios: 0 no pouso, depois 1, 2 e 3. Cada estágio põe peças novas e
   nenhuma regra nova.
7. **Família da sonda:** a RECON-02, com o branco quente, o grafite, o laranja, o ciano da mente e a armadura em
   níveis.
8. **Barata:** 60 fps no PC; o Mac é a referência de PC fraco. As peças repetidas vão num MultiMesh, e há poucas
   luzes de verdade (o resto brilha pelo material).
9. **Deixa lugar** para a oficina de trocar o corpo e para a montagem do vídeo do pouso.

## 6. Os três caminhos

A folha é `tools/rascunhos_base.py` → `tools/capturas/base/folha_base.png`. Os desenhos saem do mesmo motor das
folhas da sonda (`tools/proposta_sonda.py`), com a sonda RECON-02 do jogo ao lado para dar a escala. Para cada
caminho, a folha mostra:

- a base pronta, de três quartos (o estágio 3);
- a planta, de cima, com as trilhas até as jazidas;
- a silhueta de noite, vista de longe;
- o pouso, no estágio 0.

**A. A nave que se abre.** O casco da descida pousa sobre seis pernas, como a sonda, e abre quatro pétalas até o
chão. Cada pétala vira uma plataforma:

- o berço do corpo novo, sob um pórtico;
- o pouso dos drones;
- a vaga da sonda, com a rampa;
- a doca dos extratores, com a tremonha.

A torre sobe com o mastro e o farol. Com a experiência, ganha o guindaste no alto, as aletas dos radiadores e a
segunda antena.

- **Dá:** uma silhueta só, que se lê de longe, e o vídeo do pouso pronto (a nave desce e se abre).
- **Custa:** pouco espaço para o vai e vem.

**B. O acampamento.** Módulos pequenos espalhados, ligados por calçadas e cabos:

- a cúpula da mente no meio, com o anel onde o drone encaixa;
- o hangar onde nasce o corpo, com o pórtico;
- as plataformas sextavadas dos drones;
- o silo dos extratores, com a esteira;
- os painéis e os radiadores;
- a torre de treliça com o farol.

A base cresce com cápsulas que caem da órbita e se desdobram em prédios; no chão ficam as crateras queimadas.

- **Dá:** um lugar de verdade, com muita vida e uma estação para cada coisa.
- **Custa:** mais peças, e a silhueta de longe depende da torre.

**C. A fábrica-mãe.** Uma máquina grande que trabalha:

- o corpo pesado sobre quatro pernas de plataforma;
- o pórtico com o guindaste longo, segurando o corpo novo no berço embaixo dela;
- a chaminé com vapor;
- a esteira que sobe da tremonha até a barriga;
- as baias dos drones no flanco.

Os extratores são primos pequenos da sonda, de seis patas, com o cesto de minério. No pouso, ela vem dobrada e se
levanta; com a experiência, ganha o segundo módulo, o radar e o braço.

- **Dá:** uma identidade forte, "o lugar que faz as sondas".
- **Custa:** o modelo mais pesado de fazer.

## 7. A escolha

2026-12-08. Ele escolheu a **A, a nave que se abre**, e somou uma ideia dele:

- o módulo desce, abre os painéis solares e solta os robôs;
- os robôs começam a extração;
- depois, os robôs constroem os prédios por impressão 3D, e isso leva algum tempo;
- em volta ficam outros prédios e estruturas, que constroem a sonda, os drones e o resto.

Com isso, as pétalas da A viram os painéis solares, e o que ficava nelas (o berço, os drones, a doca) passa para
os prédios impressos em volta. A §8 mostra a obra e os três jeitos de imprimir.

## 8. A obra: a nave que se abre, impressa em volta

A folha é `tools/rascunhos_base2.py` → `tools/capturas/base/folha_obra.png`. Ela usa as peças de
`rascunhos_base.py` e põe a sonda RECON-02 de guarda em cada desenho.

**A obra (igual nos três jeitos de imprimir):**

1. **A nave desce.** Vem fechada, com as pétalas formando o bico; os jatos levantam a poeira.
2. **Pousa, abre e solta.** As pétalas abrem e viram os quatro painéis solares; o mastro sobe com o farol. A rampa
   desce, saem os extratores e os drones, e a sonda fica de guarda.
3. **A extração e as estacas.** Os extratores abrem as trilhas até as jazidas e juntam o minério num monte. Estacas
   acesas e um traço ciano no chão marcam onde vão os prédios.
4. **A impressão.** Primeiro a refinaria (recebe o minério pela tremonha e pela esteira e solta vapor), depois o
   hangar dos drones, depois a fábrica, onde nasce o corpo da sonda (o berço na porta, com o pórtico pequeno).
   Cada prédio sobe camada por camada, com o chão do planeta: uma faixa de cor sim, outra não. As peças brancas e
   laranja (portas, luzes, pousos) entram quando a casca fica pronta.
5. **Pronta, e não para.** Sobra sempre uma impressora trabalhando num prédio extra. É o lugar dos prédios de
   personalização que vêm depois.

**Os três jeitos de imprimir:**

- **A1. O pórtico.** Uma impressora de pórtico anda sobre trilhos e deposita as camadas. Saem galpões de abóbada (a
  fábrica), o hangar baixo com os pousos no teto e a refinaria em degraus. Pronto um prédio, o pórtico anda até o
  próximo.
  - Dá: a máquina de imprimir é a peça mais vista, e a obra se lê de longe.
  - Custa: os prédios ficam retos, com mais cara de galpão que de nave.
- **A2. O braço que gira.** Cada prédio nasce em volta de um mastro com um braço que gira e deposita em espiral.
  Saem cúpulas e silos listrados: a fábrica é a cúpula grande, o hangar é um cilindro baixo com o pouso em cima, a
  refinaria é o silo alto.
  - Dá: formas redondas que combinam com a nave, e a mais simples de animar (o braço gira, a camada sobe).
  - Custa: de longe, as cúpulas se parecem.
- **A3. Os drones que imprimem.** Os drones voam em volta do topo, cada um com o bico. Saem torres de seis lados: a
  fábrica é o salão largo com duas torres, o hangar são três torres com os pousos no alto, a refinaria é a chaminé.
  - Dá: o céu cheio de drones trabalhando (a base viva, que ele pediu) e torres que se veem de longe.
  - Custa: muitos drones na tela ao mesmo tempo, e as torres disputam com o mastro da nave.

**No jogo (para depois da escolha):**

- A camada que sobe pode ser um corte no shader do prédio, com uma linha acesa na altura do bico. É barato e dá o
  "leva tempo" sem modelos a mais.
- O tempo de cada passo (quanto dura a obra, se anda com o relógio ou com a experiência) fica para decidir com ele.

**A escolha:** a A3, os drones que imprimem (2026-12-08). Ela está no jogo na §9.

## 9. A A3 no jogo

**Os modelos.** `tools/base_glb.py` → `assets/base/`, das mesmas peças da folha, pelo exportador da sonda
(`tools/recon02_glb.py`):

| Modelo | O que tem |
|---|---|
| `nave.glb` | o corpo nas seis pernas; as quatro pétalas, com o pivô na dobradiça; a rampa, que é também a porta; o mastro, que recolhe |
| `fabrica.glb` | o salão, as duas torres e o vestíbulo; o berço com o pórtico |
| `hangar.glb` | as três torres com os pousos no alto |
| `refinaria.glb` | a chaminé, a tremonha e a esteira |
| `extra.glb` | a torre que fica sempre em obra |
| `extrator.glb` | o corpo, a carga e as quatro patas |

As cascas são prismas lisos. As camadas vêm do shader `scripts/jogo/impresso.gdshader`: uma faixa sim, outra não,
com o sulco entre elas. Acima do nível do bico não há nada; o corte mostra o oco escuro e a borda acesa da camada
fresca.

**A base.** `scripts/jogo/base_nave.gd` (`BaseNave`) entra no lugar do desenho do módulo.

- O módulo segue, invisível: ainda é o meio da base e o alvo.
- Saíram os coletores (`Num.COLETORES_INICIO` = 0) e o drone construtor.
- Tudo é só visual e sai do tempo, sem estado guardado.
- O relógio é o tempo da sonda no planeta, que o save já guarda. Assim o Continuar volta a obra onde ela estava.

**A obra no tempo.** Os tempos são em segundos de planeta e ficam em `BaseNave`.

| Quando | O quê |
|---|---|
| 1–10 | a nave desce de 90 m com os jatos; a poeira levanta perto do chão; o pouso faz barulho |
| 10,5–16 | as pétalas abrem: da coroa de pé viram os painéis |
| 14–18 | o mastro sobe com o farol |
| 17–20 | a rampa desce |
| 20,5 | saem os extratores, um a cada 3,5 s, e os drones da obra |
| 26 | as estacas acendem em volta de cada prédio por vir |
| 40–160 | a refinaria |
| 170–350 | o hangar |
| 360–600 | a fábrica |
| 610–1150 | a torre extra |

- O chão queimado do pouso aparece no pouso.
- O chão batido em volta e as trilhas dos extratores escurecem até os 240 s.
- Cada prédio pronto toca o som de obra pronta, acende a luz da porta e ganha as peças brancas e laranja. A
  refinaria solta vapor.

**Onde fica cada coisa** (do meio da nave; a rampa para +Z, onde a sonda nasce):

| Prédio | Posição | Porta |
|---|---|---|
| refinaria | (13, −17) | — |
| hangar | (22, 4) | para +Z |
| fábrica | (−18, 4) | para +Z, com o berço em (−18, 15,7) |
| torre extra | (24, −9) | — |

**Os extratores.** São três, um para cada uma das três jazidas mais perto. Saem pela rampa e contornam a nave até a
tremonha. Depois vão e voltam pela trilha (contornando os prédios), mineram 7 s e despejam 3 s. A carga acesa só
aparece na volta.

**Os drones da obra.** São três, com a solda. Rodam em volta do topo da casca em obra, com o feixe até a borda e a
faísca. Sem obra, pousam no hangar pronto, ou esperam em volta do alto da nave.

**O que mudou no jogo:**

- O corpo novo nasce no pé da rampa e, com a fábrica pronta, no berço dela (`Base.vaga_andador`).
- Os drones de manutenção e de carga saem do hangar pronto, ou do alto da nave (`Base.saida_drones`).
- O drone espera o corpo novo em cima da vaga.

**Colisão e caminho:**

- A nave fica sólida depois do pouso; cada prédio, com 25% de obra.
- O chão de todos os prédios fica fechado para o enxame desde o começo (`sim.bloquear`).

**Bot.** `--foto-sonda --base` fotografa a obra em oito instantes (descendo, pousando, abrindo, saindo, estacas,
refinaria, hangar, fábrica). Depois faz as vistas da base pronta: de cima, três quartos, chegando, a nave, a
fábrica, o hangar, a refinaria, as costas, o extrator, a vista do jogo de dia e de noite e três quartos de noite.

**Para depois:**

- os tempos da obra, a ajustar com ele jogando;
- a sonda saindo da nave no pouso (o vídeo);
- a oficina de trocar o corpo na fábrica;
- os prédios de personalização na torre extra;
- um som de obra para a solda dos drones.

## 10. O retorno dele: a base chegou antes, as aranhas de obra

2026-12-08. O retorno dele, jogando a §9:

- O bico da solda dos drones apontava para o lado oposto do feixe.
- Os robôs que andam podiam ser a aranha de defesa voltada para a obra, do tamanho dos extratores.
- A base não devia pousar e começar do zero com o jogo já andando. Ela chegou há tempo: juntou recursos, construiu a
  primeira sonda (nós) e agora faz a manutenção e cresce, pela experiência e pelo tempo do jogador.

**O que mudou** (`scripts/jogo/base_nave.gd`):

- **Quando o jogo começa:**
  - a nave já está pousada e aberta;
  - a refinaria e a fábrica já estão de pé, e a sonda sai do berço da fábrica;
  - o chão já está batido e as trilhas abertas;
  - as aranhas de obra já estão na lida, cada uma num ponto do caminho;
  - as estacas acesas marcam o próximo prédio.
- **A base cresce, um prédio por vez** (`EXPANSAO`):

  | Prédio | Experiência ganha | Tempo no planeta | Impressão |
  |---|---|---|---|
  | hangar | 100 (o primeiro estudo) | 1,5 min | 2,5 min |
  | torre | 600 | 7 min | 5 min |

  Os drones imprimem como antes. O começo de cada obra vai no save (`base_obras`). Um aviso em cima à esquerda diz
  quando a obra começa ("a base cresce") e quando o prédio fica pronto.
- **Os drones:**
  - O modelo não é mais virado: o bico da solda (`DronePadrao.ponta`) fica de frente para o ponto, e o feixe sai
    dele, como nos drones de manutenção.
  - Sem obra, fazem a manutenção: pousam (no hangar pronto, ou no alto da nave), voam a um ponto da parede de um
    prédio de pé ou da nave, soldam de 4 a 7 s e voltam.
  - Enquanto a sonda espera o corpo novo, soldam no berço da fábrica.
- **As aranhas de obra** (`tools/base_glb.py` `extrator`, `tools/destacavel.py` `aranha_a(obra=True)`):
  - São a aranha de guarda da sonda 2,6 vezes maior: o corpo a 1,4 m do chão e 2 m no topo.
  - No lugar da torre levam a caçamba com a carga de cristais; na frente, a broca, que gira minerando.
  - As patas andam pela mesma conta da `AranhaGuarda` (dois tripés).
  - Param antes da boca da tremonha. As pegadas da trilha são as das seis patas.
- **A chegada** (a nave descendo e abrindo) ficou só para o bot e para o vídeo do pouso (`chegada`).

**Bot.** `--foto-sonda --base` fotografa:

1. a chegada em 3 instantes;
2. a base no começo, com o hangar em obra, com a torre em obra e crescida;
3. um drone soldando na manutenção;
4. os drones no berço;
5. as vistas, a aranha de obra e a vista do jogo de dia e de noite.

## 11. Para depois: o berço mais aberto

Ele, em 2026-12-09: "nao gostei do lugar onde a sonda nasce/é criada. Tava pensando em algo mais aberto já que ela é
impressa e montada pelos drones. Vamos voltar a rascunhar isso depois." Fica na lista futura (`docs/PLANO-SONDA.md`
§7). Quando for a vez, uma folha 2D com três caminhos para o berço da sonda, aberto, com os drones da obra
imprimindo e montando a sonda à vista.

Em 2026-12-10 ele tirou o berço da lista (relatório §223) e, no mesmo dia, mudou de ideia e o pôs de volta: "o que
mais incomoda é esse prédio atrás dela que tampa a visão inicial do jogador ao iniciar o jogo. Uma plataforma mais
limpa ou afastada do prédio deve resolver." No primeiro quadro do jogo, a câmera nasce dentro da fábrica, com o teto
e a viga do pórtico na frente e a sonda escondida (`tools/capturas/carga_hoje/inicio_9_pouso.png`).

## 12. A base viva

Ele, em 2026-12-08 (PLANO-SONDA §6, P6): robôs extratores entrando e saindo com os recursos, outras máquinas e
drones construindo e consertando, o chão em volta pisoteado e amassado, o lugar com mais cara de coisa feita; tudo
só visual. Em 2026-12-10 ele pediu para fazer ("faz o 3"), e as escolhas ficaram comigo (relatório §247). O que já
havia: as aranhas de obra indo às jazidas, os drones soldando, as manchas e as pegadas do chão (§10).

**O chão** (`BaseNave._pintar_chao`):
- O pátio em volta da nave e dos prédios e as trilhas das aranhas e do berço trocam a camada do Terrain3D pela
  pisada do bioma, de 1 em 1 m, depois que a base monta (`PISADO`: [pátio, trilha]).

  | Bioma | Pátio | Trilha |
  |---|---|---|
  | deserto | mancha (barro rachado) | cascalho |
  | gelo | cascalho | cascalho |
  | floresta | plano (a terra, sem as folhas) | plano |
  | alagado | cascalho | mancha (lama) |

- A cor do chão escurece e perde um pouco da cor (até 16% no pátio e 36% na trilha). A rocha das encostas fica.
- As manchas e as pegadas de antes (`_chao`) continuam por cima.

**As coisas** (`tools/base_vida.py` → `assets/base/vida.glb`, no kit, com os materiais da base):
- Caixa branca e caixa longa laranja, tambor, tanque deitado, bobina de cabo, pilha de lingotes, estante de peças,
  poste de luz, baliza de trilha e o monte de minério; ~4,5 mil polígonos no todo.
- Ficam por prédio (`COISAS`): o monte atrás da tremonha, os lingotes e os tambores na refinaria, as caixas
  empilhadas e o tanque no hangar, as estantes, as bobinas e as caixas na fábrica, tanques e caixas ao pé da nave,
  sete postes na passarela.
- Uma `MultiMesh` por tipo; as maiores têm caixa de colisão (a sonda esbarra).
- **As balizas** marcam as trilhas a cada 6,5 m, alternando os lados; a luz azul acende em fila, da jazida para a
  tremonha, o caminho do minério (`baliza.gdshader`).
- **Os postes** acendem de noite: uma luz de recorte para baixo cada um, sem sombra.

**O vai e vem** (`BaseNave._vai_e_vem`):
- **Dois drones de carga** (o drone padrão 2,2 vezes, com a caixa nos cabos): pegam uma caixa na pilha de lingotes da
  refinaria, sobem acima das pétalas da nave, levam às caixas do hangar (sem ele, às da fábrica) e às da fábrica,
  soltam e voltam vazios. Cada um num ciclo de oito trechos, no relógio próprio.
- **A broca:** a aranha minerando levanta poeira da cor do chão e solta faíscas.
- **O despejo:** quando a aranha despeja, sobe a poeira da boca da tremonha e a pancada soa.
- **A esteira:** os cristais sobem da tremonha ao alto da refinaria.
- **O som:** o ronco de máquina na refinaria (ouve-se até 32 m).

**Bot:**
- `--foto-sonda --base` ganhou as vistas da base viva: o monte e a esteira, o drone de carga voando e entregando, a
  broca minerando e, de noite, a passarela e uma trilha. A noite agora é noite (o bot pedia `_hora(23.0)`, que dava o
  sol nascendo) e o dia é de manhã (era o nascer do sol).
- `--vida` faz só essas vistas; `--sem-vida` monta a base como era antes (para o antes e agora, em
  `tools/capturas/base_viva/`).
- `--custo-base` mede o quadro (a mediana de 90) em quatro vistas, de dia e de noite, com e sem o que a base viva
  acrescentou. No Mac, no deserto: 10,4 ms com e 10,3 sem (de noite, +0,4 ms, as luzes dos postes), +47 chamadas,
  +20 mil triângulos.
- `--filme-base` (com `--fixed-fps 30`) grava quatro trechos de 5 s em `tools/capturas/base_filme/`: o drone de
  carga, a tremonha, a broca e a noite.

## 13. O revestimento: a casca impressa é a primeira fase (2026-12-10; ele escolheu o B em 2026-12-11)

**A pergunta dele.** "Se os drones são capazes de imprimir uma sonda bem acabada como a que usamos no jogo, por que os
prédios e construções teriam esse acabamento rústico que estão hoje?"

**A resposta.** A casca impressa com o chão do planeta é só a primeira fase da obra: é barata e sai em volume. Depois
os drones **vestem** cada prédio com o metal refinado da refinaria, na língua da sonda: as chapas brancas com a pele
(relatório §248), as faixas laranja e as luzes ciano. A casca continua à mostra no rodapé, onde o prédio nasce do chão.

**No tempo do jogo:**
- A fábrica e a refinaria já começam vestidas (a base chegou antes, §10).
- O hangar e a torre nascem rústicos e se vestem depois, pelo tempo e pela experiência, como já crescem hoje.
- Vestir é de baixo para cima, com os drones soldando as placas na linha da obra, como na impressão.

**Os três jeitos de vestir** (a folha `tools/rascunhos_revestimento.py`, no Blender, com o hangar e a fábrica de
verdade, `tools/base_blender.py`):

- **A. As chapas em níveis (a armadura da sonda).** Fileiras de chapas brancas entre as costelas impressas, com
  folga nas juntas, uma faixa laranja embaixo e uma coroa grafite com luz no alto. As costelas ficam à mostra: o
  prédio lê como impresso por dentro e blindado por fora, como o corpo A da sonda.
- **B. O esqueleto por fora.** Colunas de metal nas quinas, anéis em volta a cada 2 m e travas em X em algumas faces,
  com chapas só na coroa. A casca fica à mostra entre as vigas: lê como obra industrial reforçada, e é a mais barata
  de vestir aos poucos.
- **C. A carenagem lisa (o casco da nave).** Uma casca de metal contínua por cima de tudo, de quinas arredondadas,
  com frisos, uma faixa de luz e as portas em moldura. A casca impressa só aparece no rodapé: o prédio fica com a
  cara da nave-mãe.

A folha mostra, para cada jeito, o hangar vestindo (os drones soldando na linha da obra), o hangar vestido e a
fábrica vestida, com a casca de hoje em cima para comparar.

## 14. O esqueleto por fora no jogo (2026-12-11, relatório §250)

Ele escolheu o B. Cada casca impressa ganha o seu esqueleto: colunas grafite nas quinas (com a ponta laranja e a luz
ciano), anéis de metal a cada 2 m, travas em X nas faces alternadas e a coroa de chapas brancas com a faixa laranja e
a luz. O telhado do salão da fábrica vai todo de chapas. Entre as vigas, a casca impressa continua à mostra.

**A geometria.** `tools/revestimento.py` (o `Prisma`, a `Caixa` e o `esqueleto`) é o mesmo código da folha. O
`tools/base_blender.py` põe o esqueleto de cada casca `Casca_<nome>` num nó `Veste_<nome>` do modelo:

| Prédio | Os nós | Livre |
|---|---|---|
| A fábrica | `Veste_Salao` (o salão e o telhado), `Veste_Torre1`, `Veste_Torre2`, `Veste_Vestibulo` (só os lados e o tampo) | a frente do salão, onde o túnel entra |
| O hangar | `Veste_1`, `Veste_2`, `Veste_3` | a baia de serviço da torre principal |
| A refinaria | `Veste_Chamine` (as duas partes da chaminé) | o ciclone, os radiadores e a esteira |
| A torre | `Veste_Torre` (no lugar do andaime das peças) | — |

Nas faces livres não há travas, e os anéis e a coroa só vão acima da altura dada.

**No jogo** (`scripts/jogo/base_nave.gd`):
- `VESTE` é quanto leva vestir depois da impressão: 120 s no hangar e 150 s na torre. A fábrica e a refinaria já
  começam vestidas.
- `vestido(nome)` dá a parte soldada. O esqueleto sobe casca por casca, na ordem das cascas, cortado na linha da
  obra pelo `sobe` da chapa da máquina (o mesmo do corpo novo no berço), com a beira quente da solda.
- O prédio já serve quando a casca fica pronta: a veste é só visual, e o save não muda (sai do começo da obra).
- Os drones da base rodam na linha do esqueleto (`VESTE_FORA`, 0,6 m fora da casca). Na manutenção de um prédio
  vestido, soldam o esqueleto.
- As peças do esqueleto vestem a pele da sonda (a foto da chapa pintada, §248), sem as quinas gastas (os prédios não
  têm o UV delas).
- O corpo sólido de cada casca cresce até as colunas.

**Bot.**
- `--foto-sonda --base --veste` fotografa o hangar recém-impresso, vestindo (com um drone soldando de perto) e
  vestido, a torre vestindo e a base crescida (o hangar, a torre, a fábrica, a refinaria e de três quartos).
- `--custo-base --veste` mede a base crescida com e sem o esqueleto.
